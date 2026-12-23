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
		for suffix in ["_idle","_move","_shadow"]: keys.append(hero+suffix)
	for i in count: keys.append("island_%02d"%(i+1))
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
		phase="chest" if g.REWARDS.has(level) else "path"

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
	if n%5==0: from+=Vector2(42*side,-5)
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

func chest(g,n,c):
	var loc=c+Vector2(65 if c.x<222 else -65,13)
	var opening=n==cleared and phase=="chest"
	var claimed=n in g.cfg.claimed and not opening
	var box=Rect2(loc-Vector2(21,20),Vector2(42,40))
	if opening:
		if timer<0.24: box.position.x+=round(sin(timer*86)*3)
		var frame=clampi(int((timer-0.24)/0.09),0,3)
		g.draw_texture_rect_region(g.images.chest_opening,box,Rect2(frame*23,0,23,22))
		if timer>0.49:
			var u=clampf((timer-0.49)/0.68,0,1)
			for j in 12:
				var v=Vector2.from_angle(-PI*(j+1)/13.0)
				var p=loc+v*(15+u*(45+j%4*10))+Vector2(0,u*u*24)
				g.draw_rect(Rect2(p.round(),Vector2(4,4)),Color(CYAN,1-u))
			character(g,g.REWARDS[n],loc-Vector2(0,43*smoothstep(0,1,u)),round(64*smoothstep(0,0.55,u)))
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
	var name="island_%02d"%n
	var size=g.images[name].get_size()
	var box=Rect2(c+Vector2(-size.x,27),size*2)
	var tint=Color(1,1,1,fade)
	var glitch=fade<1 and fmod(clock+n*0.73,2.35)<0.18
	if glitch:
		for j in 8:
			var offset=round(sin(int(clock*24)+j*2)*9)
			var pos=Vector2(0,size.y*j/8.0)
			var strip=Vector2(size.x,size.y/8.0)
			g.draw_texture_rect_region(g.images[name],Rect2(box.position+pos*2+Vector2(offset,0),strip*2),Rect2(pos,strip),tint)
	else: g.sprite(name,box,tint)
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
	if g.REWARDS.has(n): chest(g,n,c)

func paint(g):
	for s in stars:
		var loc=Vector2(s.x,fposmod(s.y+round(camera*0.35),2000))
		if loc.y<g.height: g.draw_rect(Rect2(loc,Vector2(2,2)),Color.WHITE)
	var fade=0.29 if 2 not in g.cfg.parts else 1.0
	if cleared==g.PART_SIZE and active>cleared:
		if phase in ["choice","chest"]: fade=0.29
		elif phase=="resolve": fade=lerpf(0.29,1,smoothstep(0,0.60,timer))
	for n in range(1,count):
		if point(n).y>=HEADER and point(n+1).y<g.height: path(g,n,fade if n>=g.PART_SIZE else 1.0)
	for n in range(1,count+1):
		island(g,n,fade if n>g.PART_SIZE else 1.0)
	var feet=hero_pos(active if phase=="" else cleared)
	if phase=="travel":
		var t=smoothstep(0,MOVE_TIME,timer)
		var goal=hero_pos(active)
		var a=route(cleared,0)+Vector2(0,-12)
		var b=route(cleared,1)+Vector2(0,-10)
		feet=feet.bezier_interpolate(a+Vector2(0,-92),b+Vector2(0,-80),goal,t)
	character(g,g.cfg.hero,feet,72,phase=="travel")
	g.draw_rect(Rect2(0,0,444,HEADER),Color.BLACK)
	g.letters("LEVELS",Vector2(222,49),39,223)
	g.draw_rect(Rect2(16,HEADER-4,412,3),Color.WHITE)
	if phase=="choice":
		var mid=round(g.height*0.5)
		g.draw_rect(Rect2(-1000,-1000,2444,g.height+2000),Color(0,0,0,0.8))
		var box=Rect2(24,mid-289,396,578)
		g.draw_rect(box,Color.BLACK)
		g.border(box,5,Color.WHITE)
		g.letters("NEW CHARACTER",Vector2(222,mid-232),27,348)
		g.letters("UNLOCKED!",Vector2(222,mid-192),29,320)
		var id=g.REWARDS[cleared]
		character(g,id,Vector2(222,mid+28),194)
		g.letters(g.HEROES[id].to_upper(),Vector2(222,mid+56),27,300)
