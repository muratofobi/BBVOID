extends RefCounted

const HEADER = 94
const XS = [133, 299, 156, 305, 134, 295, 135, 284, 129, 296]
const CYAN = Color("00f6fa")
const DIM = Color("505054")
const MOVE_TIME = 0.85
var phase = ""
var cleared = 0
var timer = 0.0
var clock = 0.0
var camera = 0.0
var max_camera = 0.0
var step = 138.0
var base = 778.0
var count = 0
var active = 1
var drag_id = -1
var down = Vector2.ZERO
var start_scroll = 0.0
var dragged = false
var stars = []

func load_art(g):
	count = g.Board.STAGES.size()
	var keys = ["tick","path_arrow","chest_open","chest_closed","chest_opening"]
	for hero in g.HEROES:
		if hero in ["cat","hollow","sylva","void_walker","ando","knellkeeper"]: continue
		for suffix in ["_idle","_move","_shadow"]: keys.append(hero+suffix)
	for i in mini(count,20): keys.append("island_%02d"%(i+1))
	for k in keys: g.images[k]=load("res://art/"+k+".png")
	var random = RandomNumberGenerator.new()
	random.seed=420
	for i in 110:
		stars.append(Vector2(random.randi_range(8,436),random.randi_range(0,2000)))

func focus(n):
	return clampf((n-2.7)*step,0,max_camera)

func resize(g):
	step = clampf((g.height-HEADER)/5.65,125,165)
	base = g.height-108
	max_camera = maxf(0,(count-1)*step-base+HEADER+116)
	camera = focus(active)
	drag_id=-1

func enter(g,level):
	cleared = level
	active = g.cfg.unlocked
	phase = ""
	timer = 0.0
	resize(g)
	if level:
		camera=focus(level)
		phase="chest" if (g.REWARDS.has(level) or g.BALL_REWARDS.has(level) or level==g.COLOR_STAGE) else "path"

func advance(g):
	timer=0.0
	if cleared==count:
		phase=""
	elif cleared%g.PART_SIZE==0:
		phase="resolve"
		g.sound("resolve")
	else:
		phase="path"
	g.layout()

func skip(g):
	if phase=="chest":
		phase="choice"
		g.sound("reward")
	elif phase=="choice":
		advance(g)
	else:
		phase=""
		camera=focus(active)
	timer=0.0
	g.layout()

func tick(g,dt):
	clock+=dt
	var old=timer
	timer+=dt
	match phase:
		"chest":
			if old<0.24 and timer>=0.24: g.sound("chest")
			if timer>=1.22: skip(g)
		"resolve":
			if timer>=0.6:
				phase="path"
				timer=0
		"path":
			if timer>=0.42:
				phase="travel"
				timer=0
				g.sound("walk")
		"travel":
			camera=lerpf(focus(cleared),focus(active),smoothstep(0,MOVE_TIME,timer))
			if old<0.44 and timer>=0.44: g.sound("walk")
			if timer>=MOVE_TIME:
				g.sound("unlock")
				phase=""
				timer=0
				g.layout()

func scroll(delta):
	if phase=="": camera=clampf(camera+delta,0,max_camera)

func point(n):
	return Vector2(XS[(n-1)%XS.size()],round(base+camera-step*(n-1)))

func input(g,e,id,p):
	if phase=="choice": return false
	var motion=e is InputEventMouseMotion or e is InputEventScreenDrag
	if phase!="":
		if not motion and e.pressed: skip(g)
		return true
	if drag_id<0:
		if p.y<HEADER: return false
		if not motion and e.pressed:
			drag_id=id
			down=p
			start_scroll=camera
			dragged=false
		return true
	if drag_id!=id: return true
	if p.distance_to(down)>8: dragged=true
	if dragged: camera=clampf(start_scroll+p.y-down.y,0,max_camera)
	if not motion and not e.pressed:
		drag_id=-1
		if dragged or p.y<HEADER or (e is InputEventScreenTouch and e.canceled): return true
		for n in range(1,active+1):
			var area=Rect2(point(n)-Vector2(49,42),Vector2(98,88))
			if area.has_point(p) and area.has_point(down):
				g.sound("tap")
				g.begin(n)
				break
	return true

func hero_pos(n):
	return point(n)+Vector2(-61 if point(n).x<222 else 61,34)

func character(g,id,feet,h,moving=false):
	if g.HEROES[id] in ["cat","hollow","sylva","void_walker","ando","knellkeeper"]:
		var icon=g.HEROES[id]
		if moving and icon in ["void_walker","ando","knellkeeper"]: icon+="_side"
		var size=g.images[icon].get_size()
		var w=round(h*size.x/size.y)
		g.sprite(icon,Rect2(round(feet.x-w/2.0),feet.y-h,w,h))
		return
	var key=g.HEROES[id]+("_move" if moving else "_idle")
	var tex=g.images[key]
	var frame=int(clock/(0.11 if moving else 0.24))%4
	var size=tex.get_size()/Vector2(4,1)
	var width=round(h*size.x/size.y)
	var box=Rect2((feet-Vector2(width/2.0,h)).round(),Vector2(width,h))
	g.draw_texture_rect_region(tex,box,Rect2(Vector2(frame*size.x,0),size))

func route(n,t):
	var a=point(n)
	var b=point(n+1)
	var side=sign(b.x-a.x)
	var from=a+Vector2(47*side,-8)
	var to=b+Vector2(-49*side,86)
	if n%5==0 and n!=45: from+=Vector2((42 if n%10==0 else 32)*side,-5)
	return from.bezier_interpolate(from+Vector2(29*side,0),to+Vector2(-12*side,22),to,t)

func path(g,n,alpha):
	var progress=0.0
	if n==cleared:
		if phase=="path": progress=timer/0.42
		elif phase=="travel": progress=1
	for i in 4:
		var t=i*0.226
		var p=route(n,t)
		var q=route(n,t+0.115)
		var color=CYAN if progress>t else Color(1,1,1,alpha)
		for j in 6:
			g.draw_rect(Rect2(p.lerp(q,j/5.0).round(),Vector2(3,3)),color)
	var end=route(n,1)
	g.draw_set_transform(end,(end-route(n,0.87)).angle())
	g.sprite("path_arrow",Rect2(-10,-8,19,16),CYAN if progress>0.94 else Color(1,1,1,alpha))
	g.draw_set_transform(Vector2.ZERO)

func color_prize(g,center,size):
	var key=g.cfg.reward45
	var box=Rect2(center-Vector2.ONE*size/2,Vector2.ONE*size)
	if key=="coin":
		g.sprite("coin",box)
	else:
		var skin=key.get_slice(":",0)
		var tint=int(key.get_slice(":",1))
		g.sprite("ball" if skin=="plain" else skin,box,g.shop.PALETTE[tint])

func chest(g,n,c):
	var small=g.BALL_REWARDS.has(n) or n==g.COLOR_STAGE
	var loc=c+Vector2(62 if c.x<222 else -62,20 if small else 13)
	var opening=n==cleared and phase=="chest"
	var claimed=n in g.cfg.claimed and not opening
	var box=Rect2(loc-Vector2(21,20),Vector2(42,40))
	if small:
		box=Rect2(loc-Vector2(14,13),Vector2(28,26))
		if opening and timer<0.24: box.position.x+=round(sin(timer*86)*2)
		var frame=clampi(int((timer-0.24)/0.09),0,3) if opening else (3 if claimed else 0)
		g.draw_texture_rect_region(g.images.ball_chest,box,Rect2(frame*17,0,17,16),DIM if n>active else Color.WHITE)
	if opening:
		if not small:
			if timer<0.24: box.position.x+=round(sin(timer*86)*3)
			var frame=clampi(int((timer-0.24)/0.09),0,3)
			g.draw_texture_rect_region(g.images.chest_opening,box,Rect2(frame*23,0,23,22))
		if timer>0.49:
			var u=clampf((timer-0.49)/0.68,0,1)
			for j in 12:
				var v=Vector2.from_angle(-PI*(j+1)/13.0)
				var p=loc+v*(15+u*(45+j%4*10))+Vector2(0,u*u*24)
				g.draw_rect(Rect2(p.round(),Vector2(4,4)),Color(CYAN,1-u))
			var rise=loc-Vector2(0,43*smoothstep(0,1,u))
			if n==g.COLOR_STAGE: color_prize(g,rise,20)
			elif small: g.sprite(g.BALL_REWARDS[n],Rect2(rise-Vector2(10,10),Vector2(20,20)))
			else: character(g,g.REWARDS[n],rise,round(64*smoothstep(0,0.55,u)))
	elif small: return
	elif claimed:
		g.sprite("chest_open",box)
	else:
		g.sprite("chest_closed",box,DIM if n>active else Color.WHITE)
		if n==active:
			var flash=Color(1,1,1,pow(maxf(0,sin(clock*3)),4))
			g.draw_rect(Rect2(loc+Vector2(12,-15),Vector2(10,2)),flash)
			g.draw_rect(Rect2(loc+Vector2(16,-19),Vector2(2,10)),flash)

func island(g,n,fade):
	var c=point(n)
	if c.y<HEADER-113 or c.y>g.height+80: return
	var name="island_%02d"%((n-1)%20+1)
	var size=g.images[name].get_size()
	var box=Rect2(c+Vector2(-size.x,27),size*2)
	var tint=Color(1,1,1,fade)
	if fade<1:
		# Slice the rock and number box in the same local space. The lock stays intact.
		for y in range(0,int(size.y),2):
			var dx=shift(n,y+30,fade)
			if dx==INF: continue
			g.draw_texture_rect_region(g.images[name],Rect2(box.position+Vector2(dx,y*2),Vector2(size.x*2,4)),Rect2(0,y,size.x,2),tint)
		for y in range(0,66,3):
			var dx=shift(n,y,fade)
			if dx==INF:continue
			var start=c+Vector2(dx-33,y-33)
			if y<4 or y>=62: g.draw_rect(Rect2(start,Vector2(66,3)),tint)
			else:
				for x in [0,62]: g.draw_rect(Rect2(start+Vector2(x,0),Vector2(4,3)),tint)
			if y>=18 and y<46:
				for i in 2:
					var index=int(("%02d"%n)[i])
					g.draw_texture_rect_region(g.images.digits,Rect2(start+Vector2(13+i*21,0),Vector2(19,3)),Rect2(index*10,(y-18)*13.0/28,9,1.4),tint)
		g.draw_rect(Rect2(c+Vector2(14,-46),Vector2(29,31)),Color.BLACK)
		g.sprite("lock",Rect2(c+Vector2(18,-43),Vector2(22,25)),Color("c4c4c4"))
		if g.REWARDS.has(n) or g.BALL_REWARDS.has(n) or n==g.COLOR_STAGE: chest(g,n,c)
		return
	g.sprite(name,box)
	if n>g.PART_SIZE:
		for j in 4:
			var pos=c+Vector2((1 if j%2 else -1)*(75+4*j),52+round(5*sin(clock*1.4+j+n))+j*5)
			g.draw_rect(Rect2(pos,Vector2(6,4)),tint)
	var done=n in g.cfg.completed
	var lit=n==active and not done and phase==""
	var ink=CYAN if lit else (Color.WHITE if done else DIM)
	ink.a=fade
	var rect=Rect2(c-Vector2(33,33),Vector2(66,66))
	if lit:
		var pulse=0.75+0.25*sin(clock*2.4)
		for j in range(1,10):
			g.border(rect.grow(j),1,Color(CYAN,0.27*pulse*(1.0-j/10.0)))
	g.draw_rect(rect,Color.BLACK)
	g.border(rect,4,ink)
	g.digits("%02d"%n,c,28,19,2,ink)
	if done:
		g.draw_rect(Rect2(c+Vector2(16,-40),Vector2(26,21)),Color.BLACK)
		g.sprite("tick",Rect2(c+Vector2(19,-38),Vector2(21,17)))
	elif not lit:
		g.draw_rect(Rect2(c+Vector2(18,-42),Vector2(22,26)),Color.BLACK)
		g.sprite("lock",Rect2(c+Vector2(21,-39),Vector2(17,20)),ink)
	if g.REWARDS.has(n) or g.BALL_REWARDS.has(n) or n==g.COLOR_STAGE: chest(g,n,c)

func shift(n,y,fade):
	var noise=sin(n*14.1+y*91.7+floor(clock*8.0)*12.6)
	if noise < -0.5 and fade<0.7: return INF
	return round(noise*30.0*(1-fade))

func visibility(g,n):
	var chapter=ceili(n/float(g.PART_SIZE))
	if chapter not in g.cfg.parts: return 0.32
	if cleared>0 and cleared%g.PART_SIZE==0 and n>cleared and n<=cleared+g.PART_SIZE:
		if phase in ["choice","chest"]: return 0.32
		if phase=="resolve": return lerpf(0.32,1.0,smoothstep(0.0,0.60,timer))
	return 1.0

func paint(g):
	for s in stars:
		var loc=Vector2(s.x,fposmod(s.y+round(camera*0.35),2000))
		if loc.y<g.height: g.draw_rect(Rect2(loc,Vector2(2,2)),Color.WHITE)
	for n in range(1,count):
		if point(n).y>=HEADER and point(n+1).y<g.height: path(g,n,visibility(g,n+1))
	for n in range(1,count+1):
		island(g,n,visibility(g,n))
	var feet=hero_pos(active if phase=="" else cleared)
	if phase=="travel":
		var t=smoothstep(0,MOVE_TIME,timer)
		var goal=hero_pos(active)
		var a=route(cleared,0)+Vector2(0,-12)
		var b=route(cleared,1)+Vector2(0,-10)
		feet=feet.bezier_interpolate(a+Vector2(0,-92),b+Vector2(0,-80),goal,t)
	character(g,g.cfg.hero,feet,72,phase=="travel")
	# Paint behind the safe area too. Only the controls stay inset.
	var viewport: Rect2 = g.get_viewport_rect()
	var top_left: Vector2 = g.to_local(viewport.position).floor()
	var right: float = ceilf(g.to_local(viewport.end).x)
	g.draw_rect(Rect2(top_left,Vector2(right,HEADER)-top_left),Color.BLACK)
	g.letters("STORY MODE",Vector2(222,49),31,272)
	g.draw_rect(Rect2(16,HEADER-4,412,3),Color.WHITE)
	if phase=="choice":
		var mid=round(g.height*0.5)
		g.draw_rect(Rect2(-1000,-1000,2444,g.height+2000),Color(0,0,0,0.8))
		var box=Rect2(24,mid-289,396,578)
		g.draw_rect(box,Color.BLACK)
		g.border(box,5,Color.WHITE)
		if cleared==g.COLOR_STAGE:
			var key=g.cfg.reward45
			var coins=key=="coin"
			g.letters("REWARD" if coins else "NEW BALL COLOR",Vector2(222,mid-222),26,350)
			color_prize(g,Vector2(222,mid-99),118)
			if coins:
				g.letters("+%d "%g.shop.COLOR_COST+g.t("COINS"),Vector2(222,mid+8),25,340)
				g.letters("ALL COLORS OWNED",Vector2(222,mid+53),18,336)
			else:
				var skin=key.get_slice(":",0)
				var tint=int(key.get_slice(":",1))
				g.letters("NORMAL BALL" if skin=="plain" else g.Skills.NAMES[skin],Vector2(222,mid+6),21,340)
				g.letters(g.shop.NAMES[tint],Vector2(222,mid+51),22,320,g.shop.PALETTE[tint])
			return
		var small=g.BALL_REWARDS.has(cleared)
		g.letters("NEW BALL" if small else "NEW CHARACTER",Vector2(222,mid-232),27,348)
		g.letters("UNLOCKED!",Vector2(222,mid-192),29,320)
		if small:
			g.sprite(g.BALL_REWARDS[cleared],Rect2(159,mid-106,126,126))
		else:
			var id=g.REWARDS[cleared]
			character(g,id,Vector2(222,mid+28),194)
			g.letters(g.shop.TITLES[id],Vector2(222,mid+56),27,300)
