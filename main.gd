extends Node2D

const Skills = preload("res://ball_skills.gd")
const Local = preload("res://locale.gd")
const COLOR_STAGE = 45
const Board = preload("res://board.gd")
const FONT = "ABCDEFGHIJKLMNOPQRSTUVWXYZ!0123456789-+:%"
const NEON = Color("00f6fa")
const PINK = Color("ff25d6")
const WHITE = Color.WHITE
const STEP = 1.0/120.0
const Map = preload("res://void_map.gd")
const HEROES = ["void_walker","moth","courier","diver","knight","hollow","cat","sylva","robot","ando","knellkeeper"]
const HERO_BACKS = preload("res://art/hero_backs.png")
# Visible left edge and width in each 160 px cell, in HEROES order.
const BACK_BOUNDS = [Vector2i(44,71),Vector2i(26,101),Vector2i(28,95),Vector2i(12,133),
	Vector2i(7,144),Vector2i(19,116),Vector2i(12,136),Vector2i(27,95),Vector2i(29,100),Vector2i(0,101),Vector2i(0,56)]
const BALL_REWARDS = {5:"A1",15:"B2",25:"A3",35:"B4"}
var skins = ["plain"] + BALL_REWARDS.values()
var ranks = preload("res://game_center.gd").new()
var commerce = preload("res://commerce.gd").new()
var shop = preload("res://shop.gd").new()
var settled = true
var earned = 0
var pending_clear = 0
const REWARDS = {10:1,20:2,30:3,40:4,50:9}
var reviving=false
var credited=0
var ad_message=""
var last_shot_ad=false
const PART_SIZE = 5
const TEXT = {
	"endless":"ENDLESS MODE","levels":"STORY MODE","retry":"PLAY AGAIN",
	"home":"MAIN MENU","win":"CLEARED","loss":"GAME OVER","map":"STORY MODE",
	"sfx":"SOUND","buzz":"VIBRATION","gear":"SETTINGS"
}
var restore_after_login = false
var cfg = {opening_seen=false,ad_day="",ads_watched=0,games_since_ad=0,paid=[],version=8,language="en",reward45="",skill_levels={},coin=0,remains=0,daily="",colors=[],ball_color=6,
	story_balls=1,ball="plain",balls=["plain"],pending_scores={},pending_periods={},unlocked=1,completed=[],parts=[1],claimed=[],heroes=[0],
	hero=0,best_v2=0,sfx=6,music=4,buzz=true,sfx_off=false,music_off=false}
var save_data = ConfigFile.new()
var world = Map.new()
var settings_from = "home"
var hint = ""
var hint_time = 0.0
var save_path = "user://progress.cfg"
var board = Board.new()
var images = {}
var sounds = {}
var music = AudioStreamPlayer.new()
var screen = "home"
var controls = []
var pressed = ""
var action = ""
var wait = 0.0
var pointer = -1
var start_at = Vector2.ZERO
var aiming = false
var aim_dir = Vector2.ZERO
const SPEEDS = [1, 2, 4]
var speed = 1
var height = 888.0
var bottom = 840.0
var accumulator = 0.0
var started_audio = false
var opening = null

func _ready():
	read_save()
	for key in ["back","gear","pause","flag","play","letters","digits","triangle","orb","ball","block","plus_one","moth","courier","robot","void_walker","void_walker_side","lock"]:
		images[key]=load("res://art/"+key+".png")
	for key in ["ando_side","knellkeeper_side","ando","ando_shadow","knellkeeper","diver","knight","ball_chest","logo","story_text","sylva","cat","hollow","coin","remains","starter","void_bundle","colors","gift"]:
		images[key]=load("res://art/"+key+".png")
	for pattern in BALL_REWARDS.values():
		images[pattern]=load("res://art/ball_"+pattern+".png")
	world.load_art(self)
	ranks.start(self)
	commerce.start(self)
	for key in ["unlock","walk","chest","reward","resolve","music","fire","hit","tap","bonus","break","win","loss"]:
		var player = music if key=="music" else AudioStreamPlayer.new()
		add_child(player)
		player.stream = load("res://sound/"+key+".wav")
		player.max_polyphony = 4
		sounds[key] = player
	music.finished.connect(func(): if started_audio: music.play())
	volume()
	board.sound.connect(sound)
	get_viewport().size_changed.connect(resize)
	resize()
	show_screen("home")

func read_save():
	var file = ConfigFile.new()
	if file.load(save_path)!=OK:
		if save_path!="user://progress.cfg": return
		# The desktop data directory used the old project name.
		var old = OS.get_user_data_dir().get_base_dir().path_join("Brick Breaker/progress.cfg")
		if file.load(old)!=OK: return
	save_data = file
	for k in cfg:
		cfg[k]=file.get_value("local",k,cfg[k])
	if file.get_value("local","version",1)<2:
		# v0.1 capped 'unlocked' at 5 even on victory.
		if cfg.hero not in cfg.heroes: cfg.heroes.append(cfg.hero)
		var cleared=5 if cfg.unlocked>=5 else cfg.unlocked-1
		for level in range(1,cleared+1): complete(level)
	if cfg.version<3 or file.get_value("local","version",1)<3:
		# A v0.2 save could have completed level 10 with no level 11 yet.
		for level in cfg.completed:
			grant(level)
			cfg.unlocked=maxi(cfg.unlocked,mini(level+1,Board.STAGES.size()))
		for part in range(1,ceili(cfg.unlocked/float(PART_SIZE))+1):
			if part not in cfg.parts: cfg.parts.append(part)
		cfg.version=3
		if file.has_section_key("local","lang"): file.erase_section_key("local","lang")
	var seed_balls = not file.has_section_key("local","story_balls")
	if seed_balls:
		var unique = {}
		for level in cfg.completed:
			unique[level] = true
		cfg.story_balls = 1 + unique.size()
	if cfg.ball not in skins or cfg.ball not in cfg.balls: cfg.ball="plain"
	if not shop.available(cfg,cfg.ball,cfg.ball_color): cfg.ball_color=6
	if seed_balls or file.get_value("local","version",1)<6:
		cfg.balls=cfg.balls.filter(func(id):return id in skins)
		cfg.colors=cfg.colors.filter(func(key):return key.get_slice(":",0) in skins)
		cfg.claimed=[]
		for level in cfg.completed:
			grant(level)
			cfg.unlocked=maxi(cfg.unlocked,mini(level+1,Board.STAGES.size()))
		for part in range(1,ceili(cfg.unlocked/float(PART_SIZE))+1):
			if part not in cfg.parts: cfg.parts.append(part)
	var changed=seed_balls or file.get_value("local","version",1)<8
	if cfg.language not in ["en","tr"]:
		cfg.language="en"
		changed=true
	if COLOR_STAGE in cfg.completed and cfg.reward45=="":
		grant_color()
		changed=true
	if 40 in cfg.completed and cfg.unlocked<=40:
		cfg.unlocked=41
		if 9 not in cfg.parts: cfg.parts.append(9)
		changed=true
	if not cfg.skill_levels is Dictionary:
		cfg.skill_levels={}
		changed=true
	for id in skins:
		var lv=Skills.level(cfg,id)
		if cfg.skill_levels.has(id) and (not cfg.skill_levels[id] is int or cfg.skill_levels[id]!=lv):
			cfg.skill_levels[id]=lv
			changed=true
	if changed:
		cfg.version=maxi(8,cfg.version)
		save()

func save():
	for k in cfg:
		save_data.set_value("local",k,cfg[k])
	# Commit the inventory, reward receipt and progress in a single replacement.
	var path=ProjectSettings.globalize_path(save_path)
	var temp=path+".tmp"
	var ok=save_data.save(temp)==OK and DirAccess.rename_absolute(temp,path)==OK
	if not ok: push_error("Unable to save progress")
	return ok

func complete(level):
	if level in cfg.completed: return
	cfg.completed.append(level)
	cfg.unlocked=max(cfg.unlocked,min(level+1,Board.STAGES.size()))
	var part=ceili(cfg.unlocked/float(PART_SIZE))
	if part not in cfg.parts: cfg.parts.append(part)
	if level==COLOR_STAGE: grant_color()
	else: grant(level)

func grant_color():
	if cfg.reward45!="": return
	var pool=[]
	for id in skins:
		if id not in cfg.balls: continue
		for color in 6:
			if not shop.available(cfg,id,color): pool.append(id+":"+str(color))
	if pool.is_empty():
		cfg.reward45="coin"
		cfg.coin+=shop.COLOR_COST
	else:
		# Godot randomizes the global RNG on startup. Sample individual pairs.
		cfg.reward45=pool.pick_random()
		cfg.colors.append(cfg.reward45)
	if COLOR_STAGE not in cfg.claimed: cfg.claimed.append(COLOR_STAGE)

func grant(level):
	if not (REWARDS.has(level) or BALL_REWARDS.has(level)): return
	if level not in cfg.claimed: cfg.claimed.append(level)
	if BALL_REWARDS.has(level):
		var pattern=BALL_REWARDS[level]
		if pattern not in cfg.balls: cfg.balls.append(pattern)
	if REWARDS.has(level):
		var hero=REWARDS[level]
		if hero not in cfg.heroes: cfg.heroes.append(hero)

func volume():
	for k in sounds:
		var key = "music" if k=="music" else "sfx"
		sounds[k].volume_db = -80 if cfg[key+"_off"] or cfg[key]==0 else linear_to_db(cfg[key]/10.0)

func sound(key):
	if not cfg.sfx_off:
		sounds[key].play()
	if cfg.buzz and key in ["win","loss","bonus"] and OS.has_feature("mobile") and not OS.has_feature("web"):
		Input.vibrate_handheld(35)

func resize():
	var area = get_viewport_rect()
	if OS.has_feature("mobile") and not OS.has_feature("web"):
		var safe = Rect2(DisplayServer.get_display_safe_area())
		if safe.has_area(): area = area.intersection(safe)
	fit_area(area)

func fit_area(area):
	var factor = min(area.size.x/444.0,area.size.y/795.0)
	if factor<=0: return
	scale = Vector2.ONE*factor
	position = area.position+Vector2((area.size.x-444*factor)*0.5,0)
	height = round(area.size.y/factor)
	var target = height-45
	# Keep an active board fixed across orientation and browser toolbar changes.
	if screen in ["game","pause"] or (screen in ["settings","language"] and settings_from=="pause"):
		target=bottom
		height=bottom+45
		factor = min(area.size.x/444.0,area.size.y/height)
		scale = Vector2.ONE*factor
		position=area.get_center()-Vector2(222,height*0.5)*factor
	bottom=target
	if screen=="levels": world.resize(self)
	layout()
	queue_redraw()

func t(source):
	return Local.text(cfg.language,source)

func label(k):
	return t(TEXT.get(k,k.to_upper()))

func add(key,x,y,w,h,caption="",size=36,enabled=true):
	var box = Rect2(round(x),round(y),w,h)
	var hit = box.grow_individual(max(0,(48-w)*0.5),max(0,(48-h)*0.5),max(0,(48-w)*0.5),max(0,(48-h)*0.5))
	controls.append({key=key,rect=box,hit=hit,text=label(key if caption=="" else caption),size=size,enabled=enabled})

func row(key,y,caption="",size=36):
	add(key,31,y-54,382,109,caption,size)

func story_locked(id):
	return id in REWARDS.values() and id not in cfg.heroes

func character_order():
	var owned=[]
	var locked_shop=[]
	for id in HEROES.size():
		if id in cfg.heroes:
			owned.append(id)
		elif not story_locked(id):
			locked_shop.append(id)
	var locked_story=REWARDS.values().filter(story_locked)
	return owned + locked_story + locked_shop

func layout():
	controls.clear()
	var mid = round(height*0.5)
	if screen in ["modes","skin","settings","language","character","ball"]:
		add("back",37,36,68,54)
	match screen:
		"shop","detail","color","skill": shop.layout(self)
		"home":
			add("gear",373,16,52,51)
			add("shop",107,mid-195,232,71,"",37)
			add("play",31,mid-72,381,140,"",80)
			add("skin",107,mid+120,232,71,"",37)
		"modes":
			row("endless",mid-71,"",42)
			row("levels",mid+69,"",42)
		"skin":
			row("character",mid-71,"",44)
			row("ball",mid+69,"",44)
		"levels":
			if world.phase=="choice":
				if world.cleared!=COLOR_STAGE or cfg.reward45!="coin":
					add("equip",60,mid+98,324,66,"",26)
				add("continue",60,mid+180,324,66,"",26)
			elif world.phase=="":
				add("back",24,28,52,42)
				add("replay_intro",368,28,52,42)
		"character","ball":
			var hero_page=screen=="character"
			var w=137 if hero_page else 96
			var h=mini(174,floori((height-180)/4.0)) if hero_page else 96
			var gap=7 if hero_page else 23
			var ids=character_order() if hero_page else range(skins.size())
			for i in ids.size():
				var per_row=mini(3,ids.size()-3*int(i/3.0))
				var x=222+(i%3-(per_row-1)/2.0)*(w+gap)-w*0.5
				var y=mid+39-2*(h+12)+int(i/3.0)*(h+12) if hero_page else mid-(h+12 if i<3 else -12)
				add(("hero" if hero_page else "skinball")+str(ids[i]),x,y,w,h)
		"rankings":
			add("back",24,35,48,38)
			add("global",20,104,197,50,"",20)
			add("friends",227,104,197,50,"",20)
			add("alltime",20,162,144,48,"ALL TIME",16)
			add("monthly",172,162,122,48,"",16)
			add("weekly",302,162,122,48,"",16)
		"language":
			add("en",106,mid-49,98,98,"EN",36)
			add("tr",240,mid-49,98,98,"TR",36)
		"settings":
			add("language",363,42,42,42)
			for i in 2:
				var key = ["sfx","music"][i]
				var y = mid-140+104*i
				add(key+"-",31,y,64,72,"-",28)
				var amount=str(cfg[key]*10)
				var percent="%"+amount if cfg.language=="tr" else amount+"%"
				add(key,105,y,234,72,label(key)+" "+(label("off") if cfg[key+"_off"] or cfg[key]==0 else percent),23)
				add(key+"+",349,y,64,72,"+",28)
			add("buzz",31,mid+68,382,72,label("buzz")+" "+label("on" if cfg.buzz else "off"),26)
			if ranks.plugin:
				var caption="GAME CENTER SIGN IN" if ranks.player=="" else "GAME CENTER CONNECTED"
				add("gamecenter",31,mid+172,382,64,caption,18,ranks.player=="")
				add("restore",31,mid+252,382,60,"RESTORING" if commerce.busy else "RESTORE PURCHASES",17,not commerce.busy)
		"game":
			for i in SPEEDS.size():
				add(str(SPEEDS[i])+"x",231+51*i,11,43,34)
			add("pause",396,14,27,27)
		"pause":
			row("resume",mid-135)
			row("settings",mid)
			row("home",mid+135)
		"result":
			if board.result=="loss":
				if not board.revive_used:
					add("revive",31,mid-65,382,66,"LOADING" if reviving else "WATCH AD TO CONTINUE",19,not reviving)
				add("map" if board.stage else "leaderboard",31,mid+23,184,66,"MAP" if board.stage else "LEADERBOARD",14)
				add("retry",229,mid+23,184,66,label("retry"),14)
				add("home",31,mid+111,382,76,label("home"),27)
			elif board.stage: row("map",mid-45)
			else:
				add("leaderboard",31,mid-66,382,72,"LEADER BOARD",24)
			if board.result!="loss":
				row("retry",mid+90)
				row("home",mid+225)

func reset_input():
	if screen=="shop": shop.cancel_drag()
	aiming=false
	aim_dir=Vector2.ZERO
	pointer=-1
	pressed=""
	action=""
	wait=0

func show_screen(page):
	reset_input()
	screen=page
	if page not in ["settings","language"]: restore_after_login=false
	hint_time=0
	if page=="home" or page=="game": resize()
	else: layout()
	queue_redraw()

func enter_story():
	if cfg.opening_seen:
		open_map()
		return
	play_opening()

func play_opening():
	if opening: return
	reset_input()
	music.stream_paused=true
	opening=preload("res://cinematics/opening/opening.gd").new()
	add_child(opening)
	opening.closed.connect(_opening_closed)
	opening.start(cfg.language, -80.0 if cfg.sfx_off or cfg.sfx==0 else linear_to_db(cfg.sfx / 10.0))

func _opening_closed(watched):
	opening=null
	if watched and not cfg.opening_seen:
		cfg.opening_seen=true
		save()
	# A replay leaves the player's map scroll position intact.
	if screen!="levels": open_map()
	music.stream_paused=false

func open_map(cleared=0):
	world.enter(self,cleared)
	show_screen("levels")

func begin(level):
	if level<0 or level>cfg.unlocked or level>Board.STAGES.size(): return
	if level==0:
		ranks.start_run()
	if commerce.native: commerce.native.store_command("preloadInterstitial")
	credited=0
	ad_message=""
	last_shot_ad=false
	speed=1
	settled=false
	pending_clear=0
	board.start(level,bottom,cfg.story_balls,cfg.ball,Skills.level(cfg,cfg.ball))
	accumulator=0.0
	show_screen("game")

func revive_result(success):
	if not reviving: return
	reviving=false
	if not success:
		ad_message="AD INCOMPLETE OR UNAVAILABLE"
		layout()
		queue_redraw()
		return
	ad_message=""
	last_shot_ad=false
	settled=false
	board.revive()
	show_screen("game")
	if board.result=="win": finish()

func activate(k):
	if reviving: return
	if screen=="result" and k in ["retry","map","home"]:
		cfg.games_since_ad=(cfg.games_since_ad+1)%2
		if cfg.games_since_ad==0 and commerce.native and not last_shot_ad:
			commerce.native.store_command("interstitial")
	if screen in ["shop","detail","color","skill"]:
		shop.activate(self,k)
		return
	match k:
		"play": show_screen("modes")
		"language": show_screen("language")
		"en","tr":
			if screen!="language": return
			cfg.language=k
		"back": show_screen({"language":"settings","rankings":"result","levels":"modes","ball":"skin","character":"skin","settings":settings_from}.get(screen,"home"))
		"gear","settings":
			settings_from=screen
			show_screen("settings")
		"levels": enter_story()
		"replay_intro":
			if screen=="levels" and world.phase=="": play_opening()
		"map":
			open_map(pending_clear)
			pending_clear=0
		"equip","continue":
			if world.phase!="choice": return
			if k=="equip":
				if world.cleared==COLOR_STAGE:
					if cfg.reward45!="coin":
						cfg.ball=cfg.reward45.get_slice(":",0)
						cfg.ball_color=int(cfg.reward45.get_slice(":",1))
				elif BALL_REWARDS.has(world.cleared):
					cfg.ball=BALL_REWARDS[world.cleared]
					cfg.ball_color=6
				else: cfg.hero=REWARDS[world.cleared]
			world.advance(self)
		"endless": begin(0)
		"1x","2x","4x": speed=int(k.left(1))
		"pause": show_screen("pause")
		"resume": show_screen("game")
		"revive":
			if screen!="result" or board.result!="loss" or board.revive_used: return
			reviving=true
			ad_message=""
			if commerce.native:
				commerce.watch(revive_result.bind(true),revive_result.bind(false))
			else: revive_result(false)
		"retry": begin(board.stage)
		"shop": shop.open(self)
		"leaderboard":
			if board.stage!=0: return
			show_screen("rankings")
			ranks.period="alltime"
			ranks.refresh("global")
		"global","friends":
			if board.stage!=0: return
			show_screen("rankings")
			ranks.refresh(k)
		"alltime","monthly","weekly":
			if screen!="rankings" or board.stage!=0: return
			ranks.period=k
			ranks.refresh(ranks.scope)
		"gamecenter":
			restore_after_login=true
			ranks.plugin.authenticate()
		"restore":
			restore_after_login=false
			commerce.request(self,"restore")
		"buzz": cfg.buzz=not cfg.buzz
		"sfx","music": cfg[k+"_off"]=not cfg[k+"_off"]
		_:
			if k.begins_with("skinball"):
				var skin=skins[int(k.right(1))]
				shop.open_color(self,skin)
			elif k.begins_with("hero"):
				shop.profile(self,k.trim_prefix("hero").to_int())
			elif k.ends_with("+") or k.ends_with("-"):
				var key=k.left(-1)
				var amount = cfg[key]+(1 if k.ends_with("+") else -1)
				cfg[key]=clampi(amount,0,10)
				if amount>0: cfg[key+"_off"]=false
			else: show_screen(k)
	volume()
	save()
	layout()
	queue_redraw()

func finish():
	if settled or screen!="game" or board.result=="": return
	settled=true
	var won=board.stage>0 and board.result=="win"
	earned=(board.stage*5 if won else 0) if board.stage else int(board.score/50)
	cfg.coin+=earned-credited
	credited=earned
	var first_clear=won and board.stage not in cfg.completed
	if first_clear:
		cfg.story_balls = board.count
		complete(board.stage)
	if not board.stage:
		cfg.best_v2=max(cfg.best_v2,board.score)
		ranks.record(self,board.score)
	save()
	sound(board.result)
	pending_clear=board.stage if first_clear else 0
	show_screen("result")


func _notification(what):
	if not is_node_ready(): return
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if screen=="game": show_screen("pause")
		else: reset_input()
		world.drag_id=-1
		music.stream_paused=true
		if opening: opening.player.paused=true
		save()
		queue_redraw()
	elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		if opening: opening.player.paused=false
		else: music.stream_paused=false

func _input(e):
	if opening:
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
			opening.finish()
		return
	if reviving: return
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		if screen=="levels" and world.phase!="":
			world.skip(self)
			return
		if screen=="game": show_screen("pause")
		elif screen=="pause": show_screen("game")
		elif screen not in ["home","result"]: activate("back")
		return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var delta=85 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -85
			if screen=="levels": world.scroll(delta)
			elif screen=="rankings": ranks.scroll(self,-delta*e.factor)
			elif screen=="detail": shop.scroll_text(self,-delta*e.factor)
		return
	if not (e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventScreenTouch or e is InputEventScreenDrag): return
	if e.device==InputEvent.DEVICE_ID_EMULATION: return
	var id = e.index if (e is InputEventScreenTouch or e is InputEventScreenDrag) else 1000
	var p = to_local(e.position)
	if screen=="levels" and pointer==-1 and action=="" and world.input(self,e,id,p): return
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if id==pointer and screen=="rankings" and ranks.in_list(self,start_at.y):
			ranks.drag(self,p)
		elif id==pointer and screen=="detail" and shop.in_text(self,start_at):
			shop.scroll_text(self,start_at.y-p.y)
			start_at=p
		elif screen=="shop" and id==pointer and shop.drag(self,p):
			pressed=""
			queue_redraw()
		elif id==pointer and aiming:
			aim_dir=board.aim(p-start_at)
			queue_redraw()
	elif e.pressed:
		if pointer!=-1 or action!="": return
		if not started_audio:
			started_audio=true
			music.play()
		pointer=id
		start_at=p
		if screen=="rankings": ranks.start_offset=ranks.offset
		if screen=="shop": shop.start_drag(self,p)
		for item in controls:
			if item.enabled and item.hit.has_point(p):
				if screen=="shop" and shop.sliding(item.key): return
				pressed=item.key
				sound("tap")
				queue_redraw()
				return
		if screen=="game" and p.y>64 and not board.firing:
			aiming=true
	elif id==pointer:
		pointer=-1
		if e is InputEventScreenTouch and e.canceled:
			reset_input()
		elif screen=="shop" and shop.end_drag(self,p):
			pressed=""
		elif pressed!="":
			for item in controls:
				if item.key==pressed and item.hit.has_point(p):
					action=pressed
					wait=0.09
			pressed=""
		elif aiming:
			board.fire(board.aim(p-start_at))
			aiming=false
			aim_dir=Vector2.ZERO
		queue_redraw()

func _process(dt):
	var previous_player=ranks.player
	ranks.tick(self,dt)
	if screen=="settings" and previous_player!=ranks.player:
		if restore_after_login and ranks.player!="":
			restore_after_login=false
			commerce.request(self,"restore")
		layout()
		queue_redraw()
	commerce.tick(self)
	if screen in ["shop","detail"]: shop.tick(self,dt)
	if action!="":
		wait-=dt
		if wait<=0:
			var key=action
			action=""
			activate(key)
	if screen=="levels":
		world.tick(self,dt)
		queue_redraw()
		return
	if hint_time>0:
		hint_time-=dt
		queue_redraw()
	if screen!="game": return
	board.visuals(dt)
	accumulator+=min(dt,0.1)*speed
	while accumulator>=STEP:
		accumulator-=STEP
		if not board.firing: break
		board.step(STEP,speed)
		if not board.firing:
			accumulator=0
			if not board.stage and board.score>cfg.best_v2:
				cfg.best_v2=board.score
				save()
			last_shot_ad = board.stage==0 and (board.turn-1)%30==0
			if last_shot_ad and commerce.native:
				commerce.native.store_command("interstitial")
			elif board.stage==0 and (board.turn-1)%30==25 and commerce.native:
				commerce.native.store_command("preloadInterstitial")
			if board.result!="": finish()
			break
	if not board.firing: accumulator=0
	queue_redraw()
func sprite(key,box,col=WHITE):
	draw_texture_rect(images[key],box,false,col)

func letters(txt,center,h,maxw,col=WHITE):
	var translated=t(txt)
	if cfg.language=="tr" and translated!=txt:
		h=minf(h,ceil(maxw*1.48/translated.length()))
	pixel_letters(translated,center,h,maxw,col)

func pixel_letters(txt,center,h,maxw,col=WHITE):
	var advance = minf(h*0.95,maxw/(txt.length()-0.18))
	var start = center.x-advance*(txt.length()-0.18)*0.5
	for i in txt.length():
		var idx = FONT.find(Local.BASE.get(txt[i],txt[i]))
		if txt[i] in Local.BASE:
			Local.mark(self,txt[i],round(start+i*advance),center.y,round(advance*0.82),h,col)
		if txt[i]=="/":
			var pos=Vector2(round(start+i*advance),round(center.y+h*0.4))
			draw_line(pos,pos+Vector2(round(0.66*advance),-round(0.8*h)),col,maxf(1,round(h*0.11)))
		if txt[i]=="Ó":
			idx=FONT.find("O")
			var accent=Vector2(round(start+(i+0.4)*advance),round(center.y-h*0.61))
			draw_line(accent,accent+Vector2(round(advance*0.23),-ceil(h*0.14)),col,maxf(1,round(h*0.1)))
		if txt[i] in [".",","]:
			var side=ceil(h*0.18)
			draw_rect(Rect2(round(start+(i+0.4)*advance-side*0.5),round(center.y+0.5*h-side),side,side),col)
		if txt[i]==",":
			var tail=ceil(h*0.11)
			draw_rect(Rect2(round(start+(i+0.4)*advance-tail),round(center.y+0.5*h),tail,tail),col)
		if txt[i]=="?":
			for j in 7:
				for u in 5:
					if [14,17,1,6,4,0,4][j] & (16>>u):
						draw_rect(Rect2(round(start+i*advance+u*h/7),round(center.y+(j-3.5)*h/7),ceil(h/7),ceil(h/7)),col)
		if idx<0: continue
		var source = Rect2((idx%16)*14,floor(idx/16.0)*19,11,19)
		var dest = Rect2(round(start+i*advance),round(center.y-h*0.7),round(advance*0.82),round(h*19.0/15))
		draw_texture_rect_region(images.letters,dest,source,col)
		if h>=35 and col.a==1:
			dest.position.x+=max(1,round(advance/15.0))
			draw_texture_rect_region(images.letters,dest,source,col)

func digits(v,center,h,w,gap,col=WHITE):
	var txt=str(v)
	var start=center.x-(txt.length()*(w+gap)-gap)*0.5
	for i in txt.length():
		var target=Rect2(round(start+i*(w+gap)),round(center.y-h*0.5),w,h)
		draw_texture_rect_region(images.digits,target,Rect2(int(txt[i])*10,0,9,13),col)

func border(r,k,col):
	draw_rect(Rect2(r.position,Vector2(r.size.x,k)),col)
	draw_rect(Rect2(r.position+Vector2(0,r.size.y-k),Vector2(r.size.x,k)),col)
	draw_rect(Rect2(r.position+Vector2(0,k),Vector2(k,r.size.y-2*k)),col)
	draw_rect(Rect2(r.end-Vector2(k,r.size.y-k),Vector2(k,r.size.y-2*k)),col)

func button_art(item,offset,col):
	var r = Rect2(item.rect.position+offset,item.rect.size)
	var c = r.get_center()
	if screen in ["shop","detail","color","skill"]:
		shop.button(self,item,r,col)
		return
	if screen=="result" and board.result=="loss" and item.key in ["leaderboard","retry"]:
		border(r,5,col)
		var icon=Vector2(r.position.x+24,c.y)
		if item.key=="leaderboard":
			draw_polyline(PackedVector2Array([icon+Vector2(-8,-10),icon+Vector2(-7,0),icon+Vector2(0,5),icon+Vector2(7,0),icon+Vector2(8,-10)]),col,2)
			draw_line(icon+Vector2(-8,-6),icon+Vector2(-12,-6),col,2)
			draw_line(icon+Vector2(8,-6),icon+Vector2(12,-6),col,2)
			draw_line(icon+Vector2(0,5),icon+Vector2(0,10),col,2)
			draw_line(icon+Vector2(-6,10),icon+Vector2(6,10),col,2)
		else:
			draw_arc(icon,9,-PI*0.7,PI*0.9,16,col,2)
			draw_line(icon+Vector2(-7,-6),icon+Vector2(-7,-12),col,2)
			draw_line(icon+Vector2(-7,-6),icon+Vector2(-1,-6),col,2)
		letters(item.text,Vector2(c.x+13,c.y),item.size,r.size.x-57,col)
		return
	match item.key:
		"1x","2x","4x":
			if item.key==str(speed)+"x": col=NEON
			border(r,2,col)
			multiplier(int(item.key.left(1)),c,16,col)
		"language":
			var grid=["00000111111100000","00011001010011000","00100010001000100","01000100000100010","01000100000100010","11111111111111111","10001000000010001","10001000000010001","11111111111111111"]
			for y in 17:
				var line=grid[mini(y,16-y)]
				for x in 17:
					if line[x]=="1": draw_rect(Rect2(c+Vector2(x*2-17,y*2-17),Vector2(2,2)),col)
		"en","tr":
			if item.key==cfg.language: col=Color(NEON,col.a)
			elif col.a==1: col=WHITE
			border(r,5,col)
			letters(item.text,c,item.size,76,col)
		"gear":sprite("gear",r,col)
		"back","pause":sprite(item.key,r,col)
		"replay_intro":
			# Filmstrip with a pixel play icon inside the larger touch target.
			border(Rect2(c-Vector2(21,16),Vector2(42,32)),3,col)
			for side in [-1,1]:
				draw_rect(Rect2(c+Vector2(side*12-1,-13),Vector2(2,26)),col)
				for y in [-8,0,8]:
					draw_rect(Rect2(c+Vector2(side*15-3,y-1),Vector2(6,2)),col)
			for i in 7:
				draw_rect(Rect2(c+Vector2(i*2-6,i-7),Vector2(2,14-2*i)),col)
		"play":
			border(r,8,col)
			if cfg.language=="en": sprite("play",Rect2(c-Vector2(143,40),Vector2(295,80)),col)
			else: letters("PLAY",c,80,295,col)
		_:
			if item.key.begins_with("skinball"):
				var skin=skins[int(item.key.right(1))]
				var available=skin in cfg.balls
				var ink=NEON if skin==cfg.ball else (col if available else Color("484848"))
				border(r,5,ink)
				if available:
					letters(t("LV")+" "+str(Skills.level(cfg,skin)),Vector2(c.x,r.end.y-17),12,72,ink)
					c.y-=9
				sprite("ball" if skin=="plain" else skin,Rect2(c-Vector2(21,21),Vector2(42,42)),shop.PALETTE[cfg.ball_color] if skin==cfg.ball else (col if available else ink))
				if not available: sprite("lock",Rect2(r.end-Vector2(25,28),Vector2(18,21)))
				return
			if screen=="rankings":
				if item.key==ranks.scope or item.key==ranks.period: col=NEON
				shop.frame(self,r,col,3,false)
				letters(item.text,c,item.size,r.size.x-28,col)
				return
			if item.key.begins_with("hero"):
				var i = int(item.key.trim_prefix("hero"))
				c.y-=12
				var caption=Vector2(c.x,r.end.y-16)
				if story_locked(i):
					letters("???",caption,13,120,col)
					sprite("lock",Rect2(c-Vector2(15,17),Vector2(30,34)),WHITE)
					return
				var icon=HEROES[i]
				var size=images[icon].get_size()
				size=(size*minf(114.0/size.x,(r.size.y-44.0)/size.y)).round()
				letters(shop.TITLES[i],caption,13,120,NEON if cfg.hero==i else col)
				var dest=Rect2((c-size*0.5).round(),size)
				if i in cfg.heroes:
					if i==cfg.hero: border(r,4,NEON if col.a==1 else col)
					sprite(icon,dest,col)
				else:
					sprite(icon,dest,Color("363636"))
					sprite("lock",Rect2(c-Vector2(15,17),Vector2(30,34)),WHITE)
			else:
				border(r,7 if r.size.x>300 or item.key in ["skin","shop"] else 5,col)
				if cfg.language=="tr" and item.key=="revive" and not reviving:
					letters("TO CONTINUE",c-Vector2(0,13),17,332,col)
					letters("WATCH AD",c+Vector2(0,13),17,332,col)
				else:
					var size=item.size
					if cfg.language=="tr":
						size=minf(size,ceil((r.size.x-42)*1.42/maxi(1,item.text.length())))
						if item.key in ["shop","skin"]: size=minf(size,32)
					letters(item.text,c,size,r.size.x-42,col)

func block_art(b,offset,col):
	var center:Vector2 = b.pos+offset
	var box = Rect2((center-Vector2(26.5,26.5)).round(),Vector2(53,53))
	if b.kind=="plus_one":
		sprite(b.kind,Rect2((center-Vector2(13,7.5)).round(),Vector2(26,15)),col)
		return
	var small = b.kind=="triangle"
	if small:
		box=Rect2(box.position,Vector2(-53 if b.corner in [1,2] else 53,-53 if b.corner in [2,3] else 53))
		center+=Board.CORNERS[b.corner]*0.395
	sprite(b.kind,box,col)
	var n = str(max(0,b.hp)).length()
	var w = min(11.0,17.0/n) if small else min(18.0,35.0/n)
	digits(max(0,b.hp),center,16 if small else 26,round(w),1,col)

func glow(item,col,button=false):
	for radius in ([12,9,6,4,2] if button else [7,5,3,2]):
		var light = Color(col,0.026 if radius>5 else 0.058)
		for i in 12:
			var offset=(Vector2.RIGHT.rotated(i*TAU/12)*radius).round()
			if button: button_art(item,offset,light)
			else: block_art(item,offset,light)

func multiplier(value,center,h,col):
	var w = round(h*0.67)
	var suffix = w+3
	digits(value,center-Vector2(suffix*0.5,0),h,w,2,col)
	letters("X",center+Vector2(str(value).length()*(w+2)*0.5,2),w,w,col)

func launcher_rect(x, width_px):
	var gap = ceil(board.radius) + 4
	var right = round(x) + gap
	var left = right if right + width_px <= Board.RIGHT else round(x) - gap - width_px
	return Rect2(left, height - HERO_BACKS.get_height(), width_px, HERO_BACKS.get_height())

func draw_launcher():
	var id = clampi(int(cfg.hero), 0, HEROES.size()-1)
	var bounds = BACK_BOUNDS[id]
	var x = board.returned if board.firing and board.returned >= 0 else board.origin
	var box = launcher_rect(x, bounds.y)
	# Leave room below the ball for the count even against a wall.
	var remaining = board.pending if board.firing else board.count
	var half = (str(remaining).length()*12+11)*0.5
	var side = -1 if box.position.x < x else 1
	var cx = clampf(x-side*(half+4),Board.LEFT+half,Board.RIGHT-half)
	if side>0:
		box.position.x=maxf(box.position.x,cx+half+3)
	else:
		box.position.x=minf(box.position.x,cx-half-3-box.size.x)
	# Keep the baseline out of transparent parts of the launcher sprite.
	var left_end=maxf(Board.LEFT,box.position.x-3)
	var right_start=minf(Board.RIGHT,box.end.x+3)
	draw_rect(Rect2(Board.LEFT,bottom,left_end-Board.LEFT,5),WHITE)
	draw_rect(Rect2(right_start,bottom,Board.RIGHT-right_start,5),WHITE)
	multiplier(remaining,Vector2(cx,bottom+18),15,WHITE)
	var src = Rect2(id * 160 + bounds.x, 0, box.size.x, box.size.y)
	if box.position.x < x:
		draw_set_transform(Vector2(box.end.x, box.position.y), 0, Vector2(-1, 1))
		draw_texture_rect_region(HERO_BACKS, Rect2(Vector2.ZERO, box.size), src)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(HERO_BACKS, box, src)

func gameplay():
	if board.stage:
		sprite("flag",Rect2(21,14,23,28))
		digits("%02d"%board.stage,Vector2(78,27),27,18,6)
	else:
		var score = "%06d" % board.score
		digits(score,Vector2(92,27),27,min(18,floor(132.0/score.length())-4),6)
	draw_rect(Rect2(9,59,426,5),WHITE)
	draw_launcher()
	var neon = PINK if ((not board.stage and board.turn>=12) or board.stage>=4) else NEON
	for b in board.blocks:
		if b.flash>0: glow(b,neon)
	for b in board.blocks:
		block_art(b,Vector2.ZERO,neon if b.flash>0 else WHITE)
	for s in board.sparks:
		for i in 4:
			var delta=Vector2(9,8).rotated(i*PI/2.0)*(1.5-s.time/Board.FLASH*0.6)
			draw_rect(Rect2((s.pos+delta).round(),Vector2(3,3)),neon)
	if aiming and aim_dir!=Vector2.ZERO:
		var i=0
		var points=board.guide(aim_dir)
		for point in points:
			var size = 6 if i==0 or i==points.size()-1 else 5
			draw_rect(Rect2((point-Vector2.ONE*size*0.5).round(),Vector2.ONE*size),WHITE)
			i+=1
	var skin="ball" if cfg.ball=="plain" else cfg.ball
	var diameter=round(2*board.radius)
	var size_px=Vector2.ONE*diameter
	for ball in board.balls:
		sprite(skin,Rect2((ball.pos-size_px/2).round(),size_px),shop.PALETTE[cfg.ball_color])
	if not board.firing or board.pending or board.returned>=0:
		var x = board.returned if board.firing and board.returned>=0 else board.origin
		sprite(skin,Rect2(round(x-diameter/2),bottom-diameter,diameter,diameter),shop.PALETTE[cfg.ball_color])

func _draw():
	if screen=="home":
		var y=round(height*0.5)-299
		sprite("logo",Rect2(41,y-58,362,116))
	elif screen in ["shop","detail","color","skill"]: shop.paint(self)
	elif screen=="language":
		letters("LANGUAGE",Vector2(222,height*0.5-124),28,360)
	elif screen=="settings" and commerce.restore_status!="":
		letters(commerce.restore_status,Vector2(222,round(height*0.5)+340),15,380,NEON)
	elif screen=="game": gameplay()
	elif screen=="levels": world.paint(self)
	elif screen=="rankings": ranks.paint(self)
	elif screen in ["character","ball"] and hint_time>0:
		letters(hint,Vector2(222,height*0.5+(303 if screen=="character" else 158)),21,395)
	elif screen=="result":
		var mid=round(height*0.5)
		letters(label(board.result),Vector2(222,mid-340 if not board.stage else mid-295),40,400)
		if not board.stage:
			digits("%06d"%board.score,Vector2(222,mid-274),48,32,6)
			letters(label("best")+" "+str(cfg.best_v2),Vector2(222,mid-106),19,385)
		if board.result=="loss" and ad_message!="":
			letters(ad_message,Vector2(222,mid-90),14,380,NEON)
		if not board.stage or board.result=="win":
			sprite("coin",Rect2(197,mid-226,50,50))
			digits(earned,Vector2(222,mid-145),32,22,4)
	for item in controls:
		var active=item.key==pressed or item.key==action
		if active: glow(item,NEON,true)
		button_art(item,Vector2.ZERO,NEON if active else WHITE)
