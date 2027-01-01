#import <UIKit/UIKit.h>
#import <GameKit/GameKit.h>
#include "core/config/engine.h"
#include "core/object/class_db.h"

// GameKit completions may arrive off the game thread. Only transfer JSON on poll.
extern "C" void bbvoid_store_command(const char *, void (*)(const char *));
static NSMutableArray<NSString *> *storeEvents;
static void store_reply(const char *raw) {
    NSString *json = [NSString stringWithUTF8String:raw];
    @synchronized (storeEvents) { if (json) [storeEvents addObject:json]; }
}
static NSMutableArray<NSString *> *events;
static NSString *current_player() {
    GKLocalPlayer *p = GKLocalPlayer.localPlayer;
    return p.isAuthenticated ? (p.gamePlayerID ?: @"") : @"";
}
static NSString *native_text(const String &s) {
    return [NSString stringWithUTF8String:s.utf8().get_data()];
}
static void enqueue(NSDictionary *payload) {
    NSData *bytes = [NSJSONSerialization dataWithJSONObject:payload options:0 error:nil];
    if (!bytes) return;
    NSString *json = [[NSString alloc] initWithData:bytes encoding:NSUTF8StringEncoding];
    @synchronized (events) { [events addObject:json]; }
}
static NSDictionary *entry_data(GKLeaderboardEntry *entry) API_AVAILABLE(ios(14.0)) {
    if (!entry) return @{};
    return @{@"rank":@(entry.rank).stringValue, @"score":@(entry.score).stringValue, @"alias":entry.player.alias ?: @""};
}

class BBVoidGameKit : public Object {
    GDCLASS(BBVoidGameKit, Object);
protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("store_command","action"), &BBVoidGameKit::store_command);
        ClassDB::bind_method(D_METHOD("store_poll"), &BBVoidGameKit::store_poll);
        ClassDB::bind_method(D_METHOD("authenticate"), &BBVoidGameKit::authenticate);
        ClassDB::bind_method(D_METHOD("player_id"), &BBVoidGameKit::player_id);
        ClassDB::bind_method(D_METHOD("poll"), &BBVoidGameKit::poll);
        ClassDB::bind_method(D_METHOD("submit","board","owner","score","earned_at"), &BBVoidGameKit::submit);
        ClassDB::bind_method(D_METHOD("fetch","board","owner","friends","request"), &BBVoidGameKit::fetch);
    }
public:
    void store_command(String action) { bbvoid_store_command(action.utf8().get_data(), store_reply); }
    String store_poll() {
        @synchronized (storeEvents) {
            if (!storeEvents.count) return String();
            NSString *item = storeEvents.firstObject;
            [storeEvents removeObjectAtIndex:0];
            return String::utf8(item.UTF8String);
        }
    }
    String player_id() const { return String::utf8(current_player().UTF8String); }
    String poll() {
        @synchronized (events) {
            if (!events.count) return String();
            NSString *item = events.firstObject;
            [events removeObjectAtIndex:0];
            return String::utf8(item.UTF8String);
        }
    }
    void authenticate() {
        dispatch_async(dispatch_get_main_queue(), ^{
            GKLocalPlayer.localPlayer.authenticateHandler = ^(UIViewController *vc, NSError *error) {
                if (!vc) return;
                dispatch_async(dispatch_get_main_queue(), ^{
                    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
                        if (![scene isKindOfClass:UIWindowScene.class] ||
                            scene.activationState != UISceneActivationStateForegroundActive) continue;
                        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
                            if (!window.isKeyWindow) continue;
                            UIViewController *root = window.rootViewController;
                            while (root.presentedViewController) root = root.presentedViewController;
                            [root presentViewController:vc animated:YES completion:nil];
                            return;
                        }
                    }
                });
            };
        });
    }
    void submit(String board, String owner, int64_t score, int64_t earned_at) {
        NSString *key=native_text(board), *uid=native_text(owner);
        dispatch_async(dispatch_get_main_queue(), ^{
            GKLocalPlayer *player=GKLocalPlayer.localPlayer;
            if (!uid.length || ![current_player() isEqualToString:uid]) return;
            void (^finish)(BOOL, BOOL) = ^(BOOL ok, BOOL expired) {
                enqueue(@{@"owner":uid, @"board":key, @"score":@(score), @"at":@(earned_at),
                          @"ok":@(ok), @"expired":@(expired)});
            };
            void (^done)(NSError *) = ^(NSError *err) { finish(err==nil, NO); };
            if (earned_at==0) {
                [GKLeaderboard submitScore:(NSInteger)score context:0 player:player leaderboardIDs:@[key]
                    completionHandler:done];
                return;
            }
            // Bind a retry to the occurrence the run actually finished in.
            [GKLeaderboard loadLeaderboardsWithIDs:@[key] completionHandler:^(NSArray<GKLeaderboard *> *boards, NSError *err) {
                GKLeaderboard *active=boards.firstObject;
                if (err || !active.startDate || ![current_player() isEqualToString:uid]) {
                    finish(NO, NO);
                    return;
                }
                NSTimeInterval start=active.startDate.timeIntervalSince1970;
                if (earned_at<start) {
                    finish(NO, YES);
                    return;
                }
                if (earned_at>=start+active.duration || NSDate.date.timeIntervalSince1970>=start+active.duration) {
                    finish(NO, NO);
                    return;
                }
                [active submitScore:(NSInteger)score context:0 player:player completionHandler:done];
            }];
        });
    }
    void fetch(String board, String owner, bool friends, int64_t request) {
        NSString *uid=native_text(owner), *key=native_text(board);
        if (!uid.length || ![uid isEqualToString:current_player()]) return;
        NSString *tab = friends ? @"friends" : @"global";
        void (^fail)(NSError *) = ^(NSError *error) {
            if (![uid isEqualToString:current_player()]) return;
            BOOL network = [error.domain isEqualToString:NSURLErrorDomain] ||
                ([error.domain isEqualToString:GKErrorDomain] && error.code == GKErrorCommunicationsFailure);
            enqueue(@{@"owner":uid, @"request":@(request), @"scope":tab, @"ok":@NO, @"network":@(network)});
        };
        [GKLeaderboard loadLeaderboardsWithIDs:@[key] completionHandler:^(NSArray<GKLeaderboard *> *boards,NSError *err) {
            if (err || !boards.count || ![uid isEqualToString:current_player()]) {
                fail(err);
                return;
            }
            GKLeaderboardPlayerScope scope = friends ? GKLeaderboardPlayerScopeFriendsOnly : GKLeaderboardPlayerScopeGlobal;
            [boards.firstObject loadEntriesForPlayerScope:scope timeScope:GKLeaderboardTimeScopeAllTime
                range:NSMakeRange(1,100) completionHandler:^(GKLeaderboardEntry *mine,NSArray<GKLeaderboardEntry *> *entries,NSInteger total,NSError *error) {
                    if (error || ![uid isEqualToString:current_player()]) { fail(error); return; }
                    NSMutableArray *rows = [NSMutableArray array];
                    for (GKLeaderboardEntry *entry in entries) [rows addObject:entry_data(entry)];
                    enqueue(@{@"owner":uid, @"request":@(request), @"scope":tab, @"ok":@YES, @"rows":rows, @"mine":(mine && [uid isEqualToString:mine.player.gamePlayerID]) ? entry_data(mine) : @{}});
                }];
        }];
    }
};

static BBVoidGameKit *bridge=nullptr;
void bbvoid_gamekit_init() {
    storeEvents = [NSMutableArray array];
    events = [NSMutableArray array];
    bridge = memnew(BBVoidGameKit);
    Engine::get_singleton()->add_singleton(Engine::Singleton("BBVoidGameKit",bridge));
}
void bbvoid_gamekit_deinit() {
    GKLocalPlayer.localPlayer.authenticateHandler=nil;
    Engine::get_singleton()->remove_singleton("BBVoidGameKit");
    memdelete(bridge);
    bridge=nullptr;
    storeEvents=nil;
    events=nil;
}
