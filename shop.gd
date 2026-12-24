extends RefCounted

const WHITE = Color.WHITE
const PALETTE = [Color("0b88fc"),Color("fff600"),Color("fc1691"),Color("aa50fa"),Color("00fb32"),Color("fc8100"),WHITE]
const NAMES = ["BLUE","YELLOW","PINK","PURPLE","GREEN","ORANGE","WHITE"]
const COLOR_COST = 500
const BUNDLE_COST = 120
const DAILY_COIN = 50
const DAILY_REMAINS = 2
const AD_REMAINS = 3
const PACKS = [
	{title="STARTER BUNDLE",art="starter",body=["5000 COINS AND HOLLOW","THE WHITE CLOAKED TRAVELER"]},
	{title="VOID BUNDLE",art="void_bundle",body=["100 REMAINS COINS","AND MAGIC CAT"]},
	{title="COLOR BUNDLE",art="colors",cost=BUNDLE_COST,currency="remains",body=["UNLOCK EVERY COLOR FOR","ALL BALLS YOU OWN NOW","EXCLUDES FUTURE BALLS"]}
]
const CHARACTERS = [
	{title="HOLLOW",art="hollow",hero=5,cost=1600,currency="coin",body=["A QUIET TRAVELER IN A","TORN WHITE CLOAK","TINY PIECES OF THE VOID","TRAIL BEHIND EACH STEP"]},
	{title="MAGIC CAT",art="cat",hero=6,cost=2000,currency="coin",body=["A MAGICIAN WITH A CARD","UP ONE SLEEVE AND A","TRICK IN EVERY PAW"]}
]
const SIZES = [Vector2(126,126),Vector2(144,210),Vector2(92,92)]
const STRIDES = [132,158,98]
const TOPS = [139,298,545]
const VISIBLE = [3,2,4]
var rows = [PACKS,CHARACTERS,[]]
var pages = [0,0,0]
var product = {}
var pattern = "plain"
var preview = 6
var dialog = ""
var message = ""
var drag_row = -1
var moved = false
var offset = 0
var flash = 0.0
var corner = 0
var today = ""
var ad_id = 0
var active_ad = 0
var rewarded_provider: Callable

func open(g):
	if rows[2].is_empty():
		for skin in g.skins:
			for i in 6:
				rows[2].append({title=NAMES[i]+" BALL",art="ball" if skin=="plain" else skin,
					skin=skin,tint=i,cost=COLOR_COST,currency="coin",
					body=["UNLOCK "+NAMES[i]+" FOR","THIS BALL PATTERN ONLY"]})
	dialog=""
	today=Time.get_date_string_from_system(false)
	g.show_screen("shop")

func open_color(g,skin):
	pattern=skin
	preview=g.cfg.ball_color if skin==g.cfg.ball else 6
	dialog=""
	g.show_screen("color")

func available(cfg,skin,i):
	return skin in cfg.balls and (i==6 or (i>=0 and i<6 and skin+":"+str(i) in cfg.colors))

func missing(cfg):
	var result=[]
	for skin in cfg.balls:
		for i in 6:
			if not available(cfg,skin,i): result.append(skin+":"+str(i))
	return result

func status(cfg,p):
	if not p.has("cost"): return "COMING SOON"
	if p.has("hero"): return "OWNED" if p.hero in cfg.heroes else ""
	if p.has("skin"):
		if p.skin not in cfg.balls: return "LOCKED"
		return "OWNED" if available(cfg,p.skin,p.tint) else ""
	return "OWNED" if missing(cfg).is_empty() else ""

func popup(g,title,body):
	dialog=title
	message=body
	g.reset_input()
	g.layout()
	g.queue_redraw()

func buy(g,confirmed=false):
	var p=product
	if g.screen!="detail" or dialog!=("ARE YOU SURE?" if confirmed else ""): return
	if status(g.cfg,p)!="":
		if confirmed: popup(g,"","")
		return
	var balance=g.cfg[p.currency]
	var amount=str(p.cost)+(" COINS" if p.currency=="coin" else " REMAINS COINS")
	if p.cost>balance:
		popup(g,"NOT ENOUGH FUNDS","YOU NEED "+amount)
		return
	if not confirmed and 10*p.cost>=7*balance:
		popup(g,"ARE YOU SURE?","SPEND "+amount+"?")
		return
	g.cfg[p.currency]-=p.cost
	if p.has("hero"): g.cfg.heroes.append(p.hero)
	elif p.has("skin"): g.cfg.colors.append(p.skin+":"+str(p.tint))
	else: g.cfg.colors.append_array(missing(g.cfg))
	g.save()
	popup(g,"PURCHASED","AVAILABLE IN SKIN")

func daily(g):
	today=Time.get_date_string_from_system(false)
	if today<=g.cfg.daily: return
	g.cfg.daily=today
	g.cfg.coin+=DAILY_COIN
	g.cfg.remains+=DAILY_REMAINS
	g.save()
	popup(g,"CLAIMED","+%d COINS  +%d REMAINS COINS"%[DAILY_COIN,DAILY_REMAINS])

# The provider receives one callback for its verified reward event and one
# for dismissal without reward, failure or unavailability.
func watch(g,debug_provider=Callable()):
	if active_ad or g.screen!="shop" or dialog!="": return
	var provider=rewarded_provider
	if OS.is_debug_build() and debug_provider.is_valid(): provider=debug_provider
	if not provider.is_valid():
		popup(g,"AD UNAVAILABLE","TRY AGAIN LATER")
		return
	ad_id+=1
	active_ad=ad_id
	provider.call(ad_event.bind(g,ad_id,true),ad_event.bind(g,ad_id,false))

func ad_event(g,id,reward):
	if not active_ad or id!=active_ad: return
	active_ad=0
	if reward:
		g.cfg.remains+=AD_REMAINS
		g.save()
		if g.screen=="shop": popup(g,"CLAIMED","+%d REMAINS COINS"%AD_REMAINS)
	elif g.screen=="shop": popup(g,"AD UNAVAILABLE","NO REWARD GRANTED")

func activate(g,k):
	if dialog!="":
		if k=="confirm" and dialog=="ARE YOU SURE?": buy(g,true)
		elif k in ["back","ok","cancel"]: popup(g,"","")
		return
	if k=="back":
		if g.screen=="detail": today=Time.get_date_string_from_system(false)
		g.show_screen({"color":"ball","detail":"shop","shop":"home"}[g.screen])
	elif k=="buy": buy(g)
	elif k=="daily": daily(g)
	elif k=="ad": watch(g)
	elif k=="apply" and available(g.cfg,pattern,preview):
		g.cfg.ball=pattern
		g.cfg.ball_color=preview
		g.save()
		g.show_screen("ball")
	elif k.begins_with("shade"):
		var i=int(k.right(1))
		if available(g.cfg,pattern,i):
			preview=i
			g.hint_time=0
		else:
			g.hint="BUY THIS COLOR IN SHOP"
			g.hint_time=2.0
	elif k.begins_with("card"):
		product=entry(int(k[4]),int(k[5]))
		g.show_screen("detail")
	elif k.begins_with("arrow"):
		turn(g,int(k[5]),1 if k.ends_with("R") else -1)
	g.layout()
	g.queue_redraw()

func top(g,n):
	return TOPS[n]+round((g.height-795)*(n+1)/4.0)

func page_count(n):
	# Full rows rotate a single card. Longer rows advance a page at a time.
	return rows[n].size() if n<2 else ceili(rows[n].size()/4.0)

func count(n):
	return VISIBLE[n] if n<2 else mini(4,rows[n].size()-pages[n]*4)

func entry(n,i):
	var index=(pages[n]+i)%rows[n].size() if n<2 else pages[n]*4+i
	return rows[n][index]

func turn(g,n,step):
	pages[n]=posmod(pages[n]+step,page_count(n))
	g.layout()
	g.queue_redraw()

func start_drag(g,p):
	drag_row=-1
	moved=false
	offset=0
	if dialog!="": return
	for n in 3:
		if p.y>=top(g,n) and p.y<=top(g,n)+SIZES[n].y: drag_row=n

func drag(g,p):
	if drag_row<0: return false
	if p.distance_to(g.start_at)>10: moved=true
	if moved: offset=clampi(roundi((p.x-g.start_at.x)*0.5),-24,24)
	return moved

func end_drag(g,p):
	if not drag(g,p): return false
	var d=p-g.start_at
	if abs(d.x)>26 and abs(d.x)>abs(d.y): turn(g,drag_row,-signi(int(d.x)))
	drag_row=-1
	return true

func tick(g,dt):
	var prev=flash
	flash+=dt
	if flash>=4.6:
		flash=0
		corner=(corner+5)%9
		var day=Time.get_date_string_from_system(false)
		if day!=today:
			today=day
			g.layout()
	if flash<0.1 or prev<0.1: g.queue_redraw()

func layout(g):
	var mid=round(g.height/2)
	if dialog!="":
		if dialog=="ARE YOU SURE?":
			g.add("cancel",46,mid+17,167,56,"CANCEL",21)
			g.add("confirm",231,mid+17,167,56,"BUY",21)
		else: g.add("ok",132,mid+17,180,56,"OK",22)
		return
	match g.screen:
		"shop":
			g.add("back",12,82,147,42)
			for n in 3:
				var size=SIZES[n]
				for i in count(n):
					var x=222+(i-(count(n)-1)*0.5)*STRIDES[n]
					g.add("card%d%d"%[n,i],x-size.x/2,top(g,n),size.x,size.y)
				for side in ["L","R"]:
					g.add("arrow"+str(n)+side,0 if side=="L" else 420,top(g,n)+size.y/2-26,24,52)
					g.controls.back().hit=g.controls.back().rect
			g.add("daily",12,g.height-115,204,68,"",20,today>g.cfg.daily)
			g.add("ad",228,g.height-115,204,68)
		"detail":
			g.add("back",375,25,42,42)
			g.add("buy",34,g.height-111,376,78,"",30,status(g.cfg,product)=="")
		"color":
			g.add("back",13,33,123,41)
			for i in 7:
				var x=222+(i-1.5)*106 if i<4 else 222+(i-5)*114
				g.add("shade"+str(i),x-48,mid-30+(117 if i>3 else 0),96,96)
			g.add("apply",40,g.height-104,364,69,"EQUIP",38,available(g.cfg,pattern,preview))

func frame(g,r,col=WHITE,k=3,ornate=true):
	# Square stepped corners with a single inset pixel rivet.
	for sx in [1,-1]:
		var x=r.position.x if sx==1 else r.end.x-k
		g.draw_rect(Rect2(x,r.position.y+2*k,k,r.size.y-4*k),col)
		var y=r.position.y if sx==1 else r.end.y-k
		g.draw_rect(Rect2(r.position.x+2*k,y,r.size.x-4*k,k),col)
		for sy in [1,-1]:
			y=r.position.y if sy==1 else r.end.y-k
			g.draw_rect(Rect2(x+k*sx,y+k*sy,k,k),col)
			g.draw_rect(Rect2(x+k*sx,y+2*k*sy,k,k),col)
			g.draw_rect(Rect2(x+2*k*sx,y+k*sy,k,k),col)
			if ornate:
				g.draw_rect(Rect2(x+3*k*sx,y+3*k*sy,k,k),col)

func triangle(g,c,dir,col):
	for i in 11:
		g.draw_rect(Rect2(c.x+dir*(i-5),c.y-10+i,1,21-2*i),col)

func art(g,key,c,w,h,color=WHITE):
	var s=g.images[key].get_size()
	s=(s*minf(w/s.x,h/s.y)).round()
	g.sprite(key,Rect2((c-s/2).round(),s),color)

func balance(g,key,y):
	var value=str(g.cfg[key])
	var w=minf(11,floor(222.0/value.length())-2)
	var width=(w+2)*value.length()-2
	g.digits(value,Vector2(431-width/2.0,y),18,w,2)
	g.sprite(key,Rect2(431-width-28,y-11,22,22))

func price(g,p,r,col,large=false):
	var c=r.get_center()
	var label=status(g.cfg,p)
	if label!="":
		g.letters(label,c,24 if large else 12,r.size.x-12,Color("a7a7a7") if label=="COMING SOON" else col)
		return
	var h=31 if large else (13 if r.size.x<120 else 16)
	var size=round(h*1.35)
	var gap=round(h*0.36)
	var w=round(h*0.7)
	var length=str(p.cost).length()
	var width=length*(w+2)-2
	var x=round(c.x-(size+gap+width)*0.5)
	if large:
		x+=54
		g.letters("BUY",Vector2(x-65,c.y),h,102,col)
	g.sprite(p.currency,Rect2(x,c.y-floor(size/2),size,size))
	g.digits(p.cost,Vector2(x+size+gap+width/2,c.y),h,w,2,col)

func button(g,item,r,col):
	var k=item.key
	var card=k.begins_with("card")
	if card and g.pointer!=-1 and drag_row==int(k[4]): r.position.x+=offset
	var c=r.get_center()
	if k.begins_with("arrow"):
		if col.a==1 and g.pointer!=-1 and drag_row==int(k[5]):
			g.draw_rect(Rect2(r.position.x,top(g,drag_row),24,SIZES[drag_row].y),Color.BLACK)
		triangle(g,c,1 if k.ends_with("R") else -1,col)
		return
	frame(g,r,col,3,not card or r.size.x>100)
	if col.a<1.0: return
	if card:
		var n=int(k[4])
		var i=int(k[5])
		var p=entry(n,i)
		var y=r.position.y
		if n<2: g.letters(p.title,Vector2(c.x,y+(14 if n==0 else 18)),10 if n==0 else 16,r.size.x-16,col)
		var art_y=[23,32,9][n]
		var h=[72,139,48][n]
		art(g,p.art,Vector2(c.x,y+art_y+h/2),r.size.x-20,h,PALETTE[p.get("tint",6)])
		var bar=Rect2(r.position.x+8,r.end.y-(35 if n==1 else 28),r.size.x-16,27 if n==1 else 21)
		frame(g,bar,col,2,false)
		price(g,p,bar,col)
		if flash>0 and flash<0.09 and [0,3,5][n]+i==corner:
			g.draw_rect(Rect2(r.end.x-16,y,10,3),g.NEON)
			g.draw_rect(Rect2(r.end.x-5,y+4,8,2),g.PINK)
	elif k.begins_with("shade"):
		var i=int(k.right(1))
		art(g,"ball" if pattern=="plain" else pattern,c,68,68,PALETTE[i])
		if not available(g.cfg,pattern,i):
			g.sprite("lock",Rect2(r.end-Vector2(27,30),Vector2(18,21)))
		elif i==preview:
			frame(g,r.grow(5),col,3,false)
			g.sprite("tick",Rect2(r.end-Vector2(29,25),Vector2(21,16)))
	elif k=="back":
		if g.screen=="detail": g.letters("X",c,22,26,col)
		else:
			triangle(g,c-Vector2(r.size.x*0.26,0),-1,col)
			g.letters("BACK",c+Vector2(13,0),18,r.size.x*0.55,col)
	elif k=="buy": price(g,product,r,col,true)
	elif k=="daily":
		g.sprite("gift",Rect2(r.position+Vector2(24,17),Vector2(34,34)),col)
		if item.enabled:
			g.letters("DAILY",c+Vector2(27,-10),17,105,col)
			g.letters("REWARD",c+Vector2(27,11),17,120,col)
		else: g.letters("CLAIMED",c+Vector2(28,0),18,117,col)
	elif k=="ad":
		triangle(g,c-Vector2(67,0),1,col)
		g.letters("WATCH AD",c+Vector2(16,-10),18,141,col)
		g.sprite("remains",Rect2(c+Vector2(-7,2),Vector2(21,21)))
		g.letters("+"+str(AD_REMAINS),c+Vector2(32,13),15,38,col)
	else: g.letters(item.text,c,item.size,r.size.x-20,col if item.enabled else Color("656565"))

func paint(g):
	var mid=round(g.height/2)
	if dialog!="":
		# Only the dialog receives input. The detail remains visible underneath.
		if g.screen=="detail": detail(g)
		g.draw_rect(Rect2(0,0,444,g.height),Color(0,0,0,0.83))
		var box=Rect2(20,mid-94,404,188)
		g.draw_rect(box,Color.BLACK)
		frame(g,box)
		g.draw_rect(Rect2(31,mid-91,14,3),g.NEON)
		g.draw_rect(Rect2(405,mid-88,10,3),g.PINK)
		g.letters(dialog,Vector2(222,mid-55),23,364)
		g.letters(message,Vector2(222,mid-16),16,358)
		if dialog=="PURCHASED": art(g,"tick",Vector2(87,mid-55),25,21)
		return
	match g.screen:
		"shop":
			art(g,"logo",Vector2(222,42),282,80)
			balance(g,"coin",91)
			balance(g,"remains",116)
			for n in 3:
				var total=page_count(n)
				for i in total:
					var box=Rect2(217+(i-(total-1)*0.5)*18,top(g,n)+SIZES[n].y+10,10,10)
					if pages[n]==i: g.draw_rect(box,WHITE)
					else: g.border(box,2,WHITE)
		"detail": detail(g)
		"color":
			g.letters("BALL COLOR",Vector2(290,54),23,191)
			for x in [149,394]:
				for j in 3:
					g.draw_rect(Rect2(x+(5 if j!=1 else 0),47+j*6,24 if j!=1 else 34,2),WHITE)
			var cy=round((mid-30+80)/2)
			art(g,"ball" if pattern=="plain" else pattern,Vector2(222,cy-39),158,158,PALETTE[preview])
			for p in [Vector2(-104,-102),Vector2(87,-119),Vector2(108,0),Vector2(-112,14),Vector2(124,-57)]:
				g.border(Rect2(Vector2(222,cy)+p,Vector2(8,8)),2,WHITE)
			for i in range(-83,84):
				var offset=round(11*sqrt(1.0-i*i/6889.0))
				for side in [-1,1]:
					if side>0 or abs(i)>38: g.draw_rect(Rect2(222+i,cy+56+side*offset,1,3),WHITE)
			g.letters(NAMES[preview],Vector2(222,cy+98),28,290)
			var y=round((mid+183+g.height-104)/2)
			frame(g,Rect2(22,y-26,400,52))
			art(g,"lock",Vector2(55,y),23,27)
			var text=g.hint if g.hint_time>0 else "BUY OR DISCOVER LOCKED COLORS"
			if pattern not in g.cfg.balls: text="CLEAR LEVEL %d TO UNLOCK THIS BALL"%g.BALL_REWARDS.find_key(pattern)
			g.letters(text,Vector2(239,y),15,325)

func detail(g):
	frame(g,Rect2(13,12,418,g.height-24),WHITE,4)
	g.letters(product.title,Vector2(201,47),26,320)
	g.draw_rect(Rect2(31,81,382,3),WHITE)
	var y=round(g.height*0.564)
	art(g,product.art,Vector2(222,round((y+84)/2)),332,y-126,PALETTE[product.get("tint",6)])
	var box=Rect2(32,y,380,g.height-y-139)
	frame(g,box)
	var lines=product.body
	if status(g.cfg,product)=="LOCKED":
		lines=["CLEAR STORY LEVEL %d"%g.BALL_REWARDS.find_key(product.skin),"TO DISCOVER THIS BALL","THEN BUY THIS COLOR"]
	for i in lines.size():
		g.letters(lines[i],box.get_center()+Vector2(0,(i-(lines.size()-1)*0.5)*28),18,342)
