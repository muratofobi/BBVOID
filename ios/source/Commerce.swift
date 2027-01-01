import UIKit
import StoreKit
import GoogleMobileAds
import UserMessagingPlatform

public typealias StoreReply = @convention(c) (UnsafePointer<CChar>) -> Void

@_cdecl("bbvoid_store_command")
public func command(_ input: UnsafePointer<CChar>, _ reply: @escaping StoreReply) {
    let action = String(cString: input)
    Task { @MainActor in
        let store = Commerce.shared
        store.reply = reply
        switch action {
        case "ad": store.showAd()
        case "preloadInterstitial": store.preloadInterstitial(); return
        case "interstitial": store.showInterstitial(); return
        case "privacy": await store.privacy()
        case "start": store.consent()
        default: break
        }
        if #available(iOS 15.0, *) {
            await Purchases.shared.handle(action)
        } else if action == "catalog" || action == "restore" {
            store.emit("unsupported")
        }
    }
}

@MainActor
final class Commerce: NSObject, FullScreenContentDelegate {
    static let shared = Commerce()
    #if DEBUG || targetEnvironment(simulator)
    private static let interstitialID = "ca-app-pub-3940256099942544/4411468910"
    private static let rewardedID = "ca-app-pub-3940256099942544/1712485313"
    #else
    private static let interstitialID = "ca-app-pub-3559284909002201/7512678292"
    private static let rewardedID = "ca-app-pub-3559284909002201/9017331653"
    #endif
    private var loadRevision = 0
    var reply: StoreReply?
    private var ad: RewardedAd?
    private var interstitial: InterstitialAd?
    private var loadedAt = Date.distantPast
    private var loadingInterstitial = false
    private var showingInterstitial: InterstitialAd?
    private var requestingConsent = false
    private var consentRevision = 0
    private var earned = false
    private var loading = false
    private var started = false
    private var presenter: UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first { $0.activationState == .foregroundActive }?.windows.first { $0.isKeyWindow }?.rootViewController
    }
    func emit(_ event: String, _ fields: [String: String] = [:]) {
        var data = fields
        data["event"] = event
        guard let bytes = try? JSONSerialization.data(withJSONObject: data),
              let json = String(data: bytes, encoding: .utf8), let callback = reply else { return }
        json.withCString { callback($0) }
    }
    private func logFailure(_ operation: String, _ error: Error) {
        let failure = error as NSError
        NSLog("BBVOID AdMob %@: %@ (%ld)", operation, failure.domain, failure.code)
    }
    func consent() {
        guard !requestingConsent else { return }
        requestingConsent = true
        ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters()) { error in
            Task { @MainActor in
                defer { self.requestingConsent = false }
                if let error {
                    self.logFailure("consent update", error)
                } else {
                    do { try await ConsentForm.loadAndPresentIfRequired(from: self.presenter) }
                    catch { self.logFailure("consent form", error) }
                }
                self.configure()
            }
        }
    }
    func privacy() async {
        guard ad == nil else { return }
        do { try await ConsentForm.presentPrivacyOptionsForm(from: presenter) }
        catch { emit("privacyFailed") }
        consentRevision += 1
        interstitial = nil
        configure()
    }
    private func configure() {
        emit("privacy", ["required": ConsentInformation.shared.privacyOptionsRequirementStatus == .required ? "1" : "0"])
        guard ConsentInformation.shared.canRequestAds else { return }
        if !started {
            started = true
            MobileAds.shared.start(completionHandler: nil)
        }
        preloadInterstitial()
    }
    func preloadInterstitial() {
        guard started, ConsentInformation.shared.canRequestAds,
              !loadingInterstitial, showingInterstitial == nil else { return }
        if interstitial != nil && Date().timeIntervalSince(loadedAt) < 3600 { return }
        interstitial = nil
        loadingInterstitial = true
        let revision = consentRevision
        Task {
            defer { loadingInterstitial = false }
            do {
                let loaded = try await InterstitialAd.load(with: Self.interstitialID, request: Request())
                guard revision == consentRevision, ConsentInformation.shared.canRequestAds else { return }
                interstitial = loaded
                loadedAt = Date()
            } catch {
                logFailure("interstitial load", error)
            }
        }
    }
    func showInterstitial() {
        // Never wait for an ad or present it later during gameplay.
        guard let loaded = interstitial, Date().timeIntervalSince(loadedAt) < 3600,
              !loading, ad == nil, showingInterstitial == nil, ConsentInformation.shared.canRequestAds,
              let vc = presenter, vc.presentedViewController == nil else { return }
        interstitial = nil
        showingInterstitial = loaded
        loaded.fullScreenContentDelegate = self
        loaded.present(from: vc)
    }
    func showAd() {
        guard !loading, ad == nil, showingInterstitial == nil else { emit("noAd"); return }
        guard started, ConsentInformation.shared.canRequestAds else {
            emit("noAd")
            consent()
            return
        }
        loading = true
        loadRevision += 1
        let request = loadRevision
        let consent = consentRevision
        // Only expire the loading phase. A late completion cannot present an old ad.
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in
            guard let self, self.loading, self.loadRevision == request else { return }
            self.loadRevision += 1
            self.loading = false
            self.emit("noAd")
        }
        Task {
            defer { if loadRevision == request { loading = false } }
            do {
                let loaded = try await RewardedAd.load(with: Self.rewardedID, request: Request())
                guard loadRevision == request else { return }
                guard let vc = presenter, vc.presentedViewController == nil, consent == consentRevision,
                      ConsentInformation.shared.canRequestAds else { emit("noAd"); return }
                ad = loaded
                earned = false
                loaded.fullScreenContentDelegate = self
                loaded.present(from: vc) { [weak self, weak loaded] in
                    guard let self, let loaded, self.ad === loaded else { return }
                    self.earned = true
                }
            } catch {
                logFailure("rewarded load", error)
                if loadRevision == request { emit("noAd") }
            }
        }
    }
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        if showingInterstitial === (ad as AnyObject) { showingInterstitial = nil; preloadInterstitial(); return }
        guard self.ad === (ad as AnyObject) else { return }
        self.ad = nil
        emit(earned ? "reward" : "noAd")
    }
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        logFailure("present", error)
        if showingInterstitial === (ad as AnyObject) { showingInterstitial = nil; preloadInterstitial(); return }
        guard self.ad === (ad as AnyObject) else { return }
        self.ad = nil
        emit("noAd")
    }
}

@available(iOS 15.0, *)
@MainActor
final class Purchases {
    static let shared = Purchases()
    private let ids = ["starter", "void"].map { "com.mcosoft.bbvoid." + $0 }
    private var products = [String: Product]()
    private var waiting = [String: StoreKit.Transaction]()
    private var listener: Task<Void, Never>?
    private var busy = false
    private var store: Commerce { Commerce.shared }

    private func deliver(_ result: VerificationResult<StoreKit.Transaction>, restore: Bool) {
        guard case .verified(let tx) = result, ids.contains(tx.productID),
              tx.productType == .nonConsumable, tx.revocationDate == nil else { return }
        let key = String(tx.id)
        if !restore { waiting[key] = tx }
        store.emit(restore ? "owned" : "grant", ["id": tx.productID, "transaction": key])
    }
    private func syncEntitlements() async {
        for await item in StoreKit.Transaction.unfinished { deliver(item, restore: false) }
        for await item in StoreKit.Transaction.currentEntitlements { deliver(item, restore: true) }
    }
    func handle(_ action: String) async {
        if action == "start" {
            guard listener == nil else { return }
            listener = Task {
                for await update in StoreKit.Transaction.updates { deliver(update, restore: false) }
            }
            await syncEntitlements()
        } else if action == "catalog" {
            do {
                let list = try await Product.products(for: ids)
                products = Dictionary(uniqueKeysWithValues: list.filter { $0.type == .nonConsumable }.map { ($0.id, $0) })
                store.emit("prices", products.mapValues { $0.displayPrice })
            } catch { store.emit("prices") }
        } else if action.hasPrefix("finish:") {
            if let tx = waiting.removeValue(forKey: String(action.dropFirst(7))) { await tx.finish() }
        } else if action == "restore" || ids.contains(action) {
            guard !busy else { return }
            busy = true
            defer { busy = false }
            do {
                if action == "restore" {
                    try await AppStore.sync()
                    await syncEntitlements()
                    store.emit("restored")
                    return
                }
                guard let product = products[action] else { store.emit("failed"); return }
                switch try await product.purchase() {
                case .success(let result):
                    guard case .verified(let tx) = result, tx.productID == action,
                          tx.revocationDate == nil else { store.emit("failed"); return }
                    deliver(result, restore: false)
                    store.emit("done")
                case .pending: store.emit("pending")
                case .userCancelled: store.emit("cancelled")
                @unknown default: store.emit("failed")
                }
            } catch { store.emit("failed") }
        }
    }
}
