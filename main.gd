extends Node2D

const Board = preload("res://board.gd")
const FONT = "ABCDEFGHIJKLMNOPQRSTUVWXYZÇĞİÖŞÜ0123456789-+:%"
const NEON = Color("00f6fa")
const PINK = Color("ff25d6")
const WHITE = Color.WHITE
const STEP = 1.0/120.0
const TEXT = {
	"play":["PLAY","OYNA"],"skin":["SKIN","SKİN"],"endless":["ENDLESS MODE","SONSUZ MOD"],
	"levels":["LEVEL MODE","LEVEL MODU"],"character":["CHARACTER","KARAKTER"],
	"ball":["BALL","TOP"],"resume":["RESUME","DEVAM"],"retry":["PLAY AGAIN","TEKRAR OYNA"],
	"home":["MAIN MENU","ANA MENÜ"],"next":["NEXT LEVEL","SONRAKİ BÖLÜM"],
	"win":["CLEARED","BAŞARILI"],"loss":["GAME OVER","OYUN BİTTİ"],"best":["BEST","REKOR"],
	"sfx":["SOUND","SES"],"music":["MUSIC","MÜZİK"],"buzz":["VIBRATION","TİTREŞİM"],
	"lang":["ENGLISH","TÜRKÇE"],"on":["ON","AÇIK"],"off":["OFF","KAPALI"]
}
var cfg = {lang=0,unlocked=1,hero=0,best=0,sfx=6,music=4,buzz=true,sfx_off=false,music_off=false}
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
var hold = -1.0
var height = 888.0
var bottom = 840.0
var accumulator = 0.0
var started_audio = false

func _ready():
	read_save()
	for key in ["back","gear","pause","flag","play","letters","digits","triangle","orb","ball","block","plus_one","moth","courier","robot","lock"]:
		images[key]=load("res://art/"+key+".png")
	for key in ["music","fire","hit","tap","bonus","break","win","loss"]:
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
	if file.load(save_path)==OK:
		for k in cfg:
			cfg[k]=file.get_value("local",k,cfg[k])

func save():
	var file = ConfigFile.new()
	for k in cfg:
		file.set_value("local",k,cfg[k])
	file.save(save_path)

func volume():
	for k in sounds:
		var key = "music" if k=="music" else "sfx"
		sounds[k].volume_db = -80 if cfg[key+"_off"] else linear_to_db(cfg[key]/10.0)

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
	var factor = min(area.size.x/444.0,area.size.y/795.0)
	if factor<=0: return
	scale = Vector2.ONE*factor
	position = area.position+Vector2((area.size.x-444*factor)*0.5,0)
	height = round(area.size.y/factor)
	var target = height-45
	# Keep an active board fixed across orientation and browser toolbar changes.
	if screen in ["game","pause"]:
		target=bottom
		height=bottom+45
		factor = min(area.size.x/444.0,area.size.y/height)
		scale = Vector2.ONE*factor
		position=area.get_center()-Vector2(222,height*0.5)*factor
	bottom=target
	layout()
	queue_redraw()

func label(k):
	return TEXT[k][cfg.lang] if TEXT.has(k) else k

func add(key,x,y,w,h,caption="",size=36,enabled=true):
	var box = Rect2(round(x),round(y),w,h)
	var hit = box.grow_individual(max(0,(48-w)*0.5),max(0,(48-h)*0.5),max(0,(48-w)*0.5),max(0,(48-h)*0.5))
	controls.append({key=key,rect=box,hit=hit,text=label(key if caption=="" else caption),size=size,enabled=enabled})

func row(key,y,caption="",size=36):
	add(key,31,y-54,382,109,caption,size)

func layout():
	controls.clear()
	var mid = round(height*0.5)
	if screen in ["modes","skin","settings","character","ball","levels"]:
		add("back",37,36,68,54)
	match screen:
		"home":
			add("settings",344,33,66,65)
			add("play",31,mid-96,381,140,"",80)
			add("skin",107,mid+96,232,71,"",37)
		"modes":
			row("endless",mid-71,"",42)
			row("levels",mid+69,"",42)
		"skin":
			row("character",mid-71,"",44)
			row("ball",mid+69,"",44)
		"levels":
			for i in 5:
				var x = 54+(i%3)*119 if i<3 else 113+(i-3)*119
				add("level"+str(i+1),x,mid-112+(0 if i<3 else 120),98,98,str(i+1),36,i<cfg.unlocked)
		"character":
			for i in 3:
				add("hero"+str(i),10+143*i,mid-115,137,230)
		"ball":
			add("white",174,mid-48,96,96)
		"settings":
			for i in 2:
				var key = ["sfx","music"][i]
				var y = mid-202+104*i
				add(key+"-",31,y,64,72,"-",28)
				add(key,105,y,234,72,label(key)+" "+(label("off") if cfg[key+"_off"] else str(cfg[key]*10)+"%"),23)
				add(key+"+",349,y,64,72,"+",28)
			add("buzz",31,mid+6,382,72,label("buzz")+" "+label("on" if cfg.buzz else "off"),26)
			add("lang",31,mid+110,382,72,"",30)
		"game":add("pause",396,14,27,27)
		"pause":
			row("resume",mid-70)
			row("home",mid+70)
		"result":
			if board.result=="win" and board.stage<5:
				row("next",mid-30)
			row("retry",mid+105)
			row("home",mid+240)

func reset_input():
	aiming=false
	aim_dir=Vector2.ZERO
	pointer=-1
	hold=-1
	pressed=""
	action=""
	wait=0

func show_screen(page):
	reset_input()
	screen=page
	if page=="home" or page=="game": resize()
	else: layout()
	queue_redraw()

func begin(level):
	board.start(level,bottom)
	accumulator=0.0
	show_screen("game")

func activate(k):
	match k:
		"play": show_screen("modes")
		"back": show_screen({"levels":"modes","ball":"skin","character":"skin"}.get(screen,"home"))
		"endless": begin(0)
		"pause": show_screen("pause")
		"resume": show_screen("game")
		"next": begin(board.stage+1)
		"retry": begin(board.stage)
		"white": pass
		"lang": cfg.lang=1-cfg.lang
		"buzz": cfg.buzz=not cfg.buzz
		"sfx","music": cfg[k+"_off"]=not cfg[k+"_off"]
		_:
			if k.begins_with("level") and k!="levels":
				begin(k.right(1).to_int())
			elif k.begins_with("hero"): cfg.hero=k.right(1).to_int()
			elif k.ends_with("+") or k.ends_with("-"):
				var key=k.left(-1)
				var amount = cfg[key]+(1 if k.ends_with("+") else -1)
				cfg[key]=clampi(amount,1,10)
				cfg[key+"_off"]=amount<=0
			else: show_screen(k)
	volume()
	save()
	layout()
	queue_redraw()

func finish():
	if board.result=="win":
		cfg.unlocked=max(cfg.unlocked,min(board.stage+1,5))
	if not board.stage: cfg.best=max(cfg.best,board.score)
	sound(board.result)
	save()
	show_screen("result")

func _notification(what):
	if not is_node_ready(): return
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if screen=="game": show_screen("pause")
		else: reset_input()
		music.stream_paused=true
		save()
		queue_redraw()
	elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		music.stream_paused=false

func _input(e):
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		if screen=="game": show_screen("pause")
		elif screen=="pause": show_screen("game")
		elif screen not in ["home","result"]: activate("back")
		return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT: return
	if not (e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventScreenTouch or e is InputEventScreenDrag): return
	if e.device==InputEvent.DEVICE_ID_EMULATION: return
	var id = e.index if (e is InputEventScreenTouch or e is InputEventScreenDrag) else 1000
	var p = to_local(e.position)
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if id==pointer and aiming:
			aim_dir=board.aim(p-start_at)
			queue_redraw()
	elif e.pressed:
		if pointer!=-1 or action!="": return
		if not started_audio:
			started_audio=true
			music.play()
		pointer=id
		start_at=p
		for item in controls:
			if item.enabled and item.hit.has_point(p):
				pressed=item.key
				sound("tap")
				queue_redraw()
				return
		if screen=="game" and p.y>64:
			if board.firing: hold=0.0
			else: aiming=true
	elif id==pointer:
		pointer=-1
		hold=-1
		if e is InputEventScreenTouch and e.canceled:
			reset_input()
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
	if action!="":
		wait-=dt
		if wait<=0:
			var key=action
			action=""
			activate(key)
	if screen!="game": return
	board.visuals(dt)
	if hold>=0: hold+=dt
	accumulator+=min(dt,0.1)*(2 if hold>1.0 else 1)
	while accumulator>=STEP:
		accumulator-=STEP
		if not board.firing: break
		board.step(STEP)
		if not board.firing:
			hold=-1
			accumulator=0
			if not board.stage and board.score>cfg.best:
				cfg.best=board.score
				save()
			if board.result!="": finish()
			break
	if not board.firing: accumulator=0
	queue_redraw()
func sprite(key,box,col=WHITE):
	draw_texture_rect(images[key],box,false,col)

func letters(txt,center,h,maxw,col=WHITE):
	var advance = minf(h*0.95,maxw/(txt.length()-0.18))
	var start = center.x-advance*(txt.length()-0.18)*0.5
	for i in txt.length():
		var idx = FONT.find(txt[i])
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
	match item.key:
		"settings":sprite("gear",r,col)
		"back","pause":sprite(item.key,r,col)
		"play":
			border(r,8,col)
			if cfg.lang==0: sprite("play",Rect2(c-Vector2(143,40),Vector2(295,80)),col)
			else: letters(item.text,c,80,298,col)
		"white":
			border(r,5,col)
			sprite("ball",Rect2(c-Vector2(7,7),Vector2(14,14)),col)
		_:
			if item.key.begins_with("hero"):
				var i = int(item.key.right(1))
				if i==cfg.hero: border(r,4,col)
				var icon = ["robot","moth","courier"][i]
				var size=images[icon].get_size()
				sprite(icon,Rect2((c-size*0.5).round(),size),col)
			elif item.key.begins_with("level") and item.key!="levels":
				border(r,5,col)
				if item.enabled: digits(item.text,c,36,24,1,col)
				else:
					sprite("lock",Rect2(c-Vector2(15,17),Vector2(30,34)),col)
			else:
				border(r,7 if r.size.x>300 or item.key=="skin" else 5,col)
				letters(item.text,c,item.size,r.size.x-42,col)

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

func gameplay():
	sprite("flag",Rect2(21,14,23,28))
	digits(("%02d" % (board.stage if board.stage else board.turn)),Vector2(78,27),27,18,6)
	var score = "%06d" % board.score
	digits(score,Vector2(222,27),27,min(18,floor(132.0/score.length())-4),6)
	draw_rect(Rect2(9,59,426,5),WHITE)
	draw_rect(Rect2(13,bottom,418,5),WHITE)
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
		for point in board.guide(aim_dir):
			var size = 6 if i in [0,9] else 5
			draw_rect(Rect2((point-Vector2.ONE*size*0.5).round(),Vector2.ONE*size),WHITE)
			i+=1
	for ball in board.balls:
		sprite("ball",Rect2((ball.pos-Vector2(7,7)).round(),Vector2(14,14)))
	if not board.firing or board.pending or board.returned>=0:
		var x = board.returned if board.firing and board.returned>=0 else board.origin
		sprite("ball",Rect2(round(x)-7,bottom-14,14,14))

func _draw():
	if screen=="game": gameplay()
	elif screen=="result":
		var mid=round(height*0.5)
		letters(label(board.result),Vector2(222,mid-258),40,400)
		digits("%06d"%board.score,Vector2(222,mid-179),34,24,6)
		if not board.stage: letters(label("best")+" "+str(cfg.best),Vector2(222,mid-112),23,385)
	for item in controls:
		var active=item.key==pressed or item.key==action
		if active: glow(item,NEON,true)
		button_art(item,Vector2.ZERO,NEON if active else WHITE)
