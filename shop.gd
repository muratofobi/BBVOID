extends RefCounted

const Skills = preload("res://ball_skills.gd")
const WHITE = Color.WHITE
const PALETTE = [Color("0b88fc"),Color("fff600"),Color("fc1691"),Color("aa50fa"),Color("00fb32"),Color("fc8100"),WHITE]
const NAMES = ["BLUE","YELLOW","PINK","PURPLE","GREEN","ORANGE","WHITE"]
const COLOR_COST = 500
const BUNDLE_COST = 120
const DAILY_COIN = 50
const DAILY_REMAINS = 2
const AD_REMAINS = 3
const DAILY_AD_LIMIT = 5
const PACKS = [
	{title="STARTER BUNDLE",art="starter",sku="com.mcosoft.bbvoid.starter",body=["5000 COINS AND HOLLOW","THE WHITE CLOAKED TRAVELER"]},
	{title="VOID BUNDLE",art="void_bundle",sku="com.mcosoft.bbvoid.void",body=["100 REMAINS COINS","AND MAGIC CAT"]},
	{title="COLOR BUNDLE",art="colors",cost=BUNDLE_COST,currency="remains",body=["UNLOCK EVERY COLOR FOR","ALL BALLS YOU OWN NOW","EXCLUDES FUTURE BALLS"]}
]
const TITLES = ["VOID WALKER","LUMA","RELAY","THE DIVER","THE KNIGHT","HOLLOW","MAGIC CAT","SYLVA","E.C.H.O.","ANDO LÓMEN","KNELLKEEPER"]
const STORIES = [
	"When everything turned into the Void, he was the only one used to it, and the only one left standing…",
	"Drawn to even the faintest light, Luma wandered into the void and lost the way home. The little moth now hopes that one of the scattered sparks will lead back to its family…",
	"Relay was carrying one final letter when the path between worlds vanished. The Courier still searches the endless void for the recipient of that last letter…",
	"Once a fearless explorer of the ocean’s deepest reaches, the Diver has now taken it upon himself to explore the silent depths of the void. Even as his lantern barely lights the way, he knows how to uncover fragments of forgotten worlds.",
	"The Knight wears the remains of armor from a kingdom that disappeared into the void. The Knight is forever sworn to remain loyal to the kingdom and find its people again.",
	"A wanderer with no memory of where he came from, Hollow follows the faint lights scattered across the void. With every step, he ventures into the darkness that leads to his hidden past…",
	"Magic Cat travels through the void with a deck of mysterious cards and a trick for every situation. No one knows what is written on the next card, including the cat.",
	"Sylva carries a bow carved from the last tree of a forgotten forest. She follows a trail of drifting leaves, hoping it will lead her home.",
	"Built to collect signals from distant worlds, E.C.H.O. still follows a message whose source disappeared long ago. Somewhere in the silence of the void, the robot hopes to hear its creator’s voice again…",
	"When the Void consumed everything, millions sacrificed their lives to protect Ando Lómen, the gateway between universes. Though they partially succeeded, even Ando Lómen no longer remembers where the passage leads…",
	"One of many disciples who have devoted their lives to tolling the sacred bell for every soul claimed by the Void…",
]
const CHARACTERS = [
	{title=TITLES[5],art="hollow",hero=5,cost=1600,currency="coin"},
	{title=TITLES[6],art="cat",hero=6,cost=2000,currency="coin"},
	{title=TITLES[8],art="robot",hero=8,cost=2400,currency="coin"},
	{title=TITLES[7],art="sylva",hero=7,cost=2800,currency="coin"},
	{title=TITLES[10],art="knellkeeper",hero=10,cost=3000,currency="coin"}
]
const GLYPHS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz.,’…"
const PAGE_WIDTH = 400
const SIZES = [Vector2(126,126),Vector2(144,210),Vector2(92,92)]
const STRIDES = [132,158,98]
const TOPS = [139,298,545]
const VISIBLE = [3,2,4]
var rows = [PACKS,CHARACTERS,[]]
var pages = [0,0,0]
var product = {}
var pattern = "plain"
var offered_level = -1
var preview = 6
var commerce
var dialog = ""
var message = ""
var drag_row = -1
var moved = false
var positions = [0.0,0.0,0.0]
var drag_start = 0.0
var from_skin = false
var text_lines = []
var text_offset = 0.0
var flash = 0.30
var mystery_clock = 0.0
var today = ""
var ad_id = 0
var active_ad = 0
var rewarded_provider: Callable

func open(g):
	commerce=g.commerce
	commerce.catalog()
	if rows[2].is_empty():
		for skin in g.skins:
			for i in 6:
				rows[2].append({title=NAMES[i]+" BALL",art="ball" if skin=="plain" else skin,
					skin=skin,tint=i,cost=COLOR_COST,currency="coin",
					body=["UNLOCK "+NAMES[i]+" FOR","THIS BALL PATTERN ONLY"]})
	dialog=""
	today=Time.get_date_string_from_system(false)
	g.show_screen("shop")

func profile(g,id):
	product={title=TITLES[id],art=g.HEROES[id],hero=id}
	dialog=""
	show_detail(g,true)

func hidden_story(g):
	return from_skin and product.has("hero") and product.hero in g.REWARDS.values() and product.hero not in g.cfg.heroes

func show_detail(g,skin):
	from_skin=skin
	text_offset=0
	text_lines.clear()
	if product.has("hero") and not hidden_story(g):
		var line=""
		var story_text=g.Local.story(g.cfg.language,product.art,STORIES[product.hero])
		for word in story_text.split(" "):
			if line.length()+1+word.length()>28:
				text_lines.append(line)
				line=""
			line+=("" if line=="" else " ")+word
		text_lines.append(line)
	g.show_screen("detail")

func text_box(g):
	var y=round(g.height*0.564)
	return Rect2(32,y,380,g.height-y-139)

func in_text(g,point):
	return dialog=="" and product.has("hero") and not hidden_story(g) and text_box(g).has_point(point)

func text_limit(g):
	return maxf(0,text_lines.size()*22-text_box(g).size.y+36)

func scroll_text(g,delta):
	if dialog!="" or not product.has("hero"): return
	text_offset=clampf(text_offset+delta,0,text_limit(g))
	g.queue_redraw()

func story(g,box):
	var limit=text_limit(g)
	text_offset=minf(text_offset,limit)
	var y=round(box.get_center().y-text_lines.size()*11+limit/2-text_offset)
	for line in text_lines:
		var x=222-line.length()*6
		if y+18>box.position.y+16 and y<box.end.y-16:
			for ch in line:
				var idx=GLYPHS.find(g.Local.BASE.get(ch,ch))
				if ch in g.Local.BASE: g.Local.mark(g,ch,x,y,10,14,WHITE,true)
				if ch=="ó":
					idx=GLYPHS.find("o")
					g.draw_line(Vector2(x+4,y+4),Vector2(x+7,y+1),WHITE,2)
				if ch=="ı":
					g.draw_texture_rect_region(g.images.story_text,Rect2(x,y+4,10,14),Rect2(idx*6,2,5,7))
				elif idx>=0:
					g.draw_texture_rect_region(g.images.story_text,Rect2(x,y,10,18),Rect2(idx*6,0,5,9))
				x+=12
		y+=22
	if limit>0:
		for edge in [box.position.y,box.end.y-16]:
			g.draw_rect(Rect2(50,edge,344,16),Color.BLACK)
		var bar=box.size.y-42
		var thumb=round(bar*bar/(bar+limit))
		g.draw_rect(Rect2(box.end.x-13,box.position.y+21+round((bar-thumb)*text_offset/limit),3,thumb),g.NEON)

func open_color(g,skin):
	pattern=skin
	preview=g.cfg.ball_color if skin==g.cfg.ball else 6
	dialog=""
	g.show_screen("color")

func upgrade(g,confirm=false):
	if g.screen!="skill" or pattern not in g.cfg.balls: return
	var lv=Skills.level(g.cfg,pattern)
	var price=Skills.cost(lv)
	if price==0 or (confirm and offered_level!=lv):
		popup(g,"","")
		return
	if g.cfg.coin<price:
		popup(g,"NOT ENOUGH FUNDS",g.t("YOU NEED %d COINS")%price)
		return
	if not confirm:
		offered_level=lv
		popup(g,"UPGRADE?",g.t("SPEND %d COINS FOR LV %d?")%[price,lv+1])
		return
	offered_level=-1
	var previous=g.cfg.skill_levels.duplicate()
	g.cfg.coin-=price
	g.cfg.skill_levels[pattern]=lv+1
	if not g.save():
		g.cfg.coin+=price
		g.cfg.skill_levels=previous
		g.save_data.set_value("local","coin",g.cfg.coin)
		g.save_data.set_value("local","skill_levels",previous)
		popup(g,"SAVE FAILED","NO COINS SPENT")
		return
	popup(g,"UPGRADED",g.t(Skills.NAMES[pattern])+"   "+g.t("LV")+" "+str(lv+1))

func available(cfg,skin,i):
	return skin in cfg.balls and (i==6 or (i>=0 and i<6 and skin+":"+str(i) in cfg.colors))

func missing(cfg):
	var result=[]
	for skin in cfg.balls:
		for i in 6:
			if not available(cfg,skin,i): result.append(skin+":"+str(i))
	return result

func status(cfg,p):
	if p.has("hero") and p.hero in cfg.heroes: return "OWNED"
	if p.has("sku"):
		if p.sku in cfg.paid: return "OWNED"
		if not commerce or not commerce.native: return "COMING SOON"
		if commerce.busy: return "WAIT"
		if commerce.prices.has(p.sku): return ""
		return "LOADING" if commerce.loading else "UNAVAILABLE"
	if not p.has("cost"): return "COMING SOON"
	if p.has("hero"): return ""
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

var pending_remains=false

func hero_offer(p,use_remains):
	if not use_remains: return p
	var offer=p.duplicate()
	offer.currency="remains"
	offer.cost=roundi(p.cost*0.01)
	return offer

func buy(g,confirmed=false,use_remains=false):
	if not confirmed: pending_remains=use_remains and product.has("hero")
	var p=hero_offer(product,pending_remains)
	if from_skin or g.screen!="detail" or dialog!=("ARE YOU SURE?" if confirmed else ""): return
	if status(g.cfg,p)!="":
		if confirmed: popup(g,"","")
		return
	if p.has("sku"):
		g.commerce.request(g,p.sku)
		return
	var balance=g.cfg[p.currency]
	var amount=g.t("%d COINS" if p.currency=="coin" else "%d REMAINS COINS")%p.cost
	if p.cost>balance:
		popup(g,"NOT ENOUGH FUNDS",g.t("YOU NEED %s")%amount)
		return
	if not confirmed and 10*p.cost>=7*balance:
		popup(g,"ARE YOU SURE?",g.t("SPEND %s?")%amount)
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
	popup(g,"CLAIMED",g.t("+%d COINS  +%d REMAINS COINS")%[DAILY_COIN,DAILY_REMAINS])

# The provider receives one callback for its verified reward event and one
# for dismissal without reward, failure or unavailability.
func ads_left(g):
	if Time.get_date_string_from_system(false)>g.cfg.ad_day: return DAILY_AD_LIMIT
	return maxi(0,DAILY_AD_LIMIT-g.cfg.ads_watched)

func watch(g,debug_provider=Callable()):
	if active_ad or ads_left(g)==0 or g.screen!="shop" or dialog!="": return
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
	if reward and ads_left(g)>0:
		var day=Time.get_date_string_from_system(false)
		if day>g.cfg.ad_day:
			g.cfg.ad_day=day
			g.cfg.ads_watched=0
		g.cfg.ads_watched+=1
		g.cfg.remains+=AD_REMAINS
		g.save()
		if g.screen=="shop": popup(g,"CLAIMED",g.t("+%d REMAINS COINS")%AD_REMAINS)
	elif g.screen=="shop": popup(g,"AD UNAVAILABLE","NO REWARD GRANTED")

func activate(g,k):
	if dialog!="":
		if k=="confirm" and dialog=="UPGRADE?": upgrade(g,true)
		elif k=="confirm" and dialog=="ARE YOU SURE?": buy(g,true)
		elif k in ["back","ok","cancel"]: popup(g,"","")
		return
	if k=="back":
		if g.screen=="detail" and from_skin:
			g.show_screen("character")
			return
		if g.screen=="detail": today=Time.get_date_string_from_system(false)
		g.show_screen({"skill":"color","color":"ball","detail":"shop","shop":"home"}[g.screen])
	elif k=="wear" and from_skin and product.hero in g.cfg.heroes:
		g.cfg.hero=product.hero
		g.save()
		g.show_screen("character")
	elif k=="buy_remains": buy(g,false,true)
	elif k=="buy": buy(g)
	elif k=="daily": daily(g)
	elif k=="ad": watch(g)
	elif k=="privacy": g.commerce.request(g,k)
	elif k=="skill" and g.screen=="color": g.show_screen("skill")
	elif k=="upgrade": upgrade(g)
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
		show_detail(g,false)
	elif k.begins_with("arrow"):
		turn(g,int(k[5]),1 if k.ends_with("R") else -1)
	g.layout()
	g.queue_redraw()

func top(g,n):
	return TOPS[n]+round((g.height-795)*(n+1)/4.0)

func page_count(n):
	return ceili(float(rows[n].size())/VISIBLE[n])

func count(n,page=-1):
	if page<0: page=pages[n]
	return mini(VISIBLE[n],rows[n].size()-page*VISIBLE[n])

func entry(n,i):
	return rows[n][pages[n]*VISIBLE[n]+i]

func center(n,page,i):
	return 222+(i-(count(n,page)-1)*0.5)*STRIDES[n]

func sliding(key):
	if not key.begins_with("card"): return false
	var n=int(key[4])
	return positions[n]!=pages[n]*PAGE_WIDTH

func turn(g,n,step):
	pages[n]=clampi(pages[n]+step,0,page_count(n)-1)
	g.layout()
	g.queue_redraw()

func cancel_drag():
	drag_row=-1
	moved=false

func start_drag(g,p):
	cancel_drag()
	if dialog!="" or p.x<0 or p.x>444: return
	for n in 3:
		if p.y>=top(g,n) and p.y<=top(g,n)+SIZES[n].y:
			drag_row=n
			drag_start=positions[n]
			return

func drag(g,p):
	if drag_row<0: return false
	if p.distance_to(g.start_at)>8: moved=true
	if moved:
		var last=(page_count(drag_row)-1)*PAGE_WIDTH
		positions[drag_row]=clampf(drag_start+g.start_at.x-p.x,0,last)
	return moved

func end_drag(g,p):
	var n=drag_row
	var used=drag(g,p)
	cancel_drag()
	if not used: return false
	var dx=g.start_at.x-p.x
	var target=roundi(positions[n]/PAGE_WIDTH)
	if abs(dx)>52 and abs(dx)>abs(g.start_at.y-p.y) and target==pages[n]:
		target+=signi(roundi(dx))
	turn(g,n,target-pages[n])
	return true

func tick(g,dt):
	if g.screen=="detail":
		if hidden_story(g):
			mystery_clock+=dt
			g.queue_redraw()
		return
	for n in 3:
		var goal=pages[n]*PAGE_WIDTH
		if drag_row==n or positions[n]==goal: continue
		positions[n]=lerpf(positions[n],goal,1-exp(-24*dt))
		if abs(positions[n]-goal)<0.5: positions[n]=float(goal)
		g.queue_redraw()
	var prev=flash
	flash+=dt
	if flash>=3.0:
		flash=fmod(flash,3.0)
		var day=Time.get_date_string_from_system(false)
		if day!=today:
			today=day
			g.layout()
	if flash<0.30 or prev<0.30: g.queue_redraw()

func layout(g):
	var mid=round(g.height/2)
	if dialog!="":
		if dialog in ["ARE YOU SURE?","UPGRADE?"]:
			g.add("cancel",46,mid+17,167,56,"CANCEL",21)
			g.add("confirm",231,mid+17,167,56,"UPGRADE" if dialog=="UPGRADE?" else "BUY",21)
		else: g.add("ok",132,mid+17,180,56,"OK",22)
		return
	match g.screen:
		"shop":
			g.add("back",12,82,147,42)
			for n in 3:
				var size=SIZES[n]
				for i in count(n):
					var x=center(n,pages[n],i)
					g.add("card%d%d"%[n,i],x-size.x/2,top(g,n),size.x,size.y)
				for side in ["L","R"]:
					if side=="L" and pages[n]==0: continue
					if side=="R" and pages[n]+1>=page_count(n): continue
					g.add("arrow"+str(n)+side,0 if side=="L" else 420,top(g,n)+size.y/2-26,24,52)
					g.controls.back().hit=g.controls.back().rect
			g.add("daily",12,g.height-115,204,68,"",20,today>g.cfg.daily)
			g.add("ad",228,g.height-115,204,68,"",20,not active_ad and ads_left(g)>0)
			if g.commerce.native:
				if g.commerce.privacy: g.add("privacy",12,g.height-42,420,36,"AD PRIVACY",14)
		"detail":
			g.add("back",375,25,42,42)
			if from_skin:
				var id=product.hero
				var caption="EQUIP" if id!=g.cfg.hero else "EQUIPPED"
				if id not in g.cfg.heroes:
					caption="AVAILABLE IN SHOP"
					if id in g.REWARDS.values():
						caption=g.t("UNLOCK AT LEVEL %d")%g.REWARDS.find_key(id)
				g.add("wear",34,g.height-111,376,78,caption,24,id in g.cfg.heroes)
			elif product.has("hero") and status(g.cfg,product)=="":
				g.add("buy",34,g.height-111,181,78)
				g.add("buy_remains",229,g.height-111,181,78)
			else:
				g.add("buy",34,g.height-111,376,78,"",30,status(g.cfg,product)=="")
		"color":
			g.add("back",13,33,123,41)
			for i in 7:
				var x=222+(i-1.5)*106 if i<4 else 222+(i-5)*114
				g.add("shade"+str(i),x-48,mid-30+(117 if i>3 else 0),96,96)
			g.add("skill",22,g.height-104,198,69,"SKILL INFO",18 if g.cfg.language=="tr" else 21)
			g.add("apply",232,g.height-104,190,69,"EQUIP",26,available(g.cfg,pattern,preview))
		"skill":
			g.add("back",13,33,123,41)
			var lv=Skills.level(g.cfg,pattern)
			var owned=pattern in g.cfg.balls
			var caption="MAX LEVEL" if owned else g.t("UNLOCK AT LEVEL %d")%g.BALL_REWARDS.find_key(pattern)
			g.add("upgrade",22,g.height-104,400,69,caption,22,owned and lv<Skills.MAX_LEVEL)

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
	if p.has("sku"):
		var font=ThemeDB.fallback_font
		var amount=(g.t("BUY")+"  " if large else "")+commerce.prices[p.sku]
		var size_px=28 if large else 15
		while size_px>9 and font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>r.size.x-4: size_px-=1
		g.draw_string(font,Vector2(r.position.x,c.y+size_px*0.34),amount,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,size_px,col)
		return
	var h=31 if large else (11 if r.size.x<70 else (13 if r.size.x<120 else 16))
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
	if card and sliding(k) and not item.has("page"): return
	var c=r.get_center()
	if k.begins_with("arrow"):
		triangle(g,c,1 if k.ends_with("R") else -1,col)
		return
	var glitch=g.screen=="shop" and dialog=="" and col.a==1.0 and flash<0.30 and (not card or not sliding(k))
	var frame_rect=r
	if glitch:
		frame_rect.position.x+=1 if flash<0.15 else -1
	frame(g,frame_rect,col,3,not card or r.size.x>100)
	if col.a<1.0: return
	if glitch:
		g.draw_rect(Rect2(frame_rect.end.x-42,r.position.y,30,3),g.NEON)
		g.draw_rect(Rect2(frame_rect.position.x+10,r.end.y-3,25,3),Color("ff354e"))
		g.draw_rect(Rect2(frame_rect.end.x-5,r.position.y+8,5,10),Color("ff354e"))
	if card:
		var n=int(k[4])
		var i=int(k[5])
		var p=rows[n][item.get("page",pages[n])*VISIBLE[n]+i]
		var y=r.position.y
		if n<2: g.letters(p.title,Vector2(c.x,y+(14 if n==0 else 18)),10 if n==0 else 16,r.size.x-16,col)
		var art_y=[23,32,9][n]
		var h=[72,139,48][n]
		art(g,p.art,Vector2(c.x,y+art_y+h/2),r.size.x-20,h,PALETTE[p.get("tint",6)])
		var bar=Rect2(r.position.x+8,r.end.y-(35 if n==1 else 28),r.size.x-16,27 if n==1 else 21)
		frame(g,bar,col,2,false)
		if n==1 and status(g.cfg,p)=="":
			var half=bar.size.x/2
			for j in 2:
				price(g,hero_offer(p,j==1),Rect2(bar.position+Vector2(half*j,0),Vector2(half,bar.size.y)),col)
			g.draw_rect(Rect2(c.x-1,bar.position.y+5,2,17),col)
		else: price(g,p,bar,col)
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
	elif k=="upgrade" and item.enabled:
		var value=Skills.cost(Skills.level(g.cfg,pattern))
		g.letters("UPGRADE",c-Vector2(74,0),24,160,col)
		art(g,"coin",c+Vector2(43,0),30,30)
		g.digits(value,c+Vector2(106,0),24,17,3,col)
	elif k in ["buy","buy_remains"] and product.has("hero") and item.enabled:
		g.letters("BUY",c-Vector2(0,17),17,120,col)
		var offer=hero_offer(product,k=="buy_remains")
		var width=str(offer.cost).length()*16
		art(g,offer.currency,c+Vector2(-width*0.5-4,12),27,27)
		g.digits(offer.cost,c+Vector2(17,12),21,14,2,col)
	elif k=="buy": price(g,product,r,col,true)
	elif k=="daily":
		g.sprite("gift",Rect2(r.position+Vector2(24,17),Vector2(34,34)),col)
		if item.enabled:
			g.letters("DAILY",c+Vector2(27,-10),17,105,col)
			g.letters("REWARD",c+Vector2(27,11),17,120,col)
		else: g.letters("CLAIMED",c+Vector2(28,0),18,117,col)
	elif k=="ad":
		triangle(g,c-Vector2(67,0),1,col)
		g.letters("LOADING" if active_ad else ("WATCH AD" if ads_left(g)>0 else "LIMIT REACHED"),c+Vector2(16,-10),18,141,col)
		g.sprite("remains",Rect2(c+Vector2(-7,2),Vector2(21,21)))
		g.letters("+"+str(AD_REMAINS),c+Vector2(32,13),15,38,col)
	else: g.letters(item.text,c,item.size,r.size.x-20,col if item.enabled else Color("656565"))

# While moving, draw the visible pair of pages. Resting controls are
# inactive until the page and its hit targets coincide again.
func moving_row(g,n):
	var left=floori(positions[n]/PAGE_WIDTH)
	var y=top(g,n)
	for page in range(left,mini(left+2,page_count(n))):
		for i in count(n,page):
			var x=center(n,page,i)+round(page*PAGE_WIDTH-positions[n])
			var size=SIZES[n]
			if x+size.x/2<=22 or x-size.x/2>=422: continue
			var rect=Rect2(x-size.x/2,y,size.x,size.y)
			button(g,{key="card%d%d"%[n,i],page=page},rect,WHITE)
	for x in [-PAGE_WIDTH,422]:
		g.draw_rect(Rect2(x,y,PAGE_WIDTH+22,SIZES[n].y),Color.BLACK)

func skill_info(g):
	var lv=Skills.level(g.cfg,pattern)
	var mid=round(g.height/2)
	var known=pattern in g.cfg.balls
	balance(g,"coin",54)
	g.letters(Skills.NAMES[pattern],Vector2(222,mid-277),28,386)
	art(g,"ball" if pattern=="plain" else pattern,Vector2(222,mid-176),114,114,PALETTE[preview])
	if not known: art(g,"lock",Vector2(272,mid-137),30,34)
	g.letters(g.t("LEVEL %d OF %d")%[lv,Skills.MAX_LEVEL],Vector2(222,mid-84),18,350)
	for i in Skills.MAX_LEVEL:
		var bar=Rect2(44+i*18,mid-58,14,13)
		if i<lv: g.draw_rect(bar,g.NEON)
		else: g.border(bar,2,Color("575757"))
	for i in 2:
		g.letters(Skills.INFO[pattern][i],Vector2(222,mid-9+i*25),16,378)
	frame(g,Rect2(22,mid+51,400,196))
	g.letters("CURRENT",Vector2(222,mid+80),16,334,g.NEON)
	g.letters(Skills.description(pattern,lv,g.cfg.language),Vector2(222,mid+114),20,356)
	g.draw_rect(Rect2(48,mid+147,348,2),WHITE)
	if lv<Skills.MAX_LEVEL:
		g.letters("NEXT LEVEL",Vector2(222,mid+177),16,334)
		g.letters(Skills.description(pattern,lv+1,g.cfg.language),Vector2(222,mid+212),20,356)
	else:
		g.letters("MAX LEVEL",Vector2(222,mid+197),22,334,g.NEON)

func paint(g):
	var mid=round(g.height/2)
	if dialog!="":
		# Only the dialog receives input. The detail remains visible underneath.
		if g.screen=="detail": detail(g)
		elif g.screen=="skill": skill_info(g)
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
				if positions[n]!=pages[n]*PAGE_WIDTH: moving_row(g,n)
				var total=page_count(n)
				if total<=1: continue
				for i in total:
					var box=Rect2(217+(i-(total-1)*0.5)*18,top(g,n)+SIZES[n].y+10,10,10)
					if pages[n]==i: g.draw_rect(box,WHITE)
					else: g.border(box,2,WHITE)
		"detail": detail(g)
		"skill": skill_info(g)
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
			if pattern not in g.cfg.balls: text=g.t("CLEAR LEVEL %d TO UNLOCK THIS BALL")%g.BALL_REWARDS.find_key(pattern)
			g.letters(text,Vector2(239,y),15,325)

func detail(g):
	frame(g,Rect2(13,12,418,g.height-24),WHITE,4)
	if hidden_story(g):
		mystery_detail(g)
		return
	var title=g.t("%s BALL")%g.t(NAMES[product.tint]) if product.has("skin") else product.title
	g.letters(title,Vector2(201,47),26,320)
	g.draw_rect(Rect2(31,81,382,3),WHITE)
	var y=round(g.height*0.564)
	art(g,product.art,Vector2(222,round((y+84)/2)),332,y-126,PALETTE[product.get("tint",6)])
	var box=text_box(g)
	if product.has("hero"):
		story(g,box)
		frame(g,box)
		return
	frame(g,box)
	var lines=product.body
	if product.has("skin"): lines=[g.t("UNLOCK %s FOR")%g.t(NAMES[product.tint]),"THIS BALL PATTERN ONLY"]
	if status(g.cfg,product)=="LOCKED":
		lines=[g.t("CLEAR STORY LEVEL %d")%g.BALL_REWARDS.find_key(product.skin),"TO DISCOVER THIS BALL","THEN BUY THIS COLOR"]
	for i in lines.size():
		g.letters(lines[i],box.get_center()+Vector2(0,(i-(lines.size()-1)*0.5)*28),18,342)

func mystery_detail(g):
	var title=g.t("%s BALL")%g.t(NAMES[product.tint]) if product.has("skin") else product.title
	g.letters(title,Vector2(201,47),26,320)
	g.draw_rect(Rect2(31,81,382,3),WHITE)
	var key=product.art+"_shadow"
	var texture=g.images[key]
	var size=texture.get_size()
	var y=round(g.height*0.564)
	var scale_factor=minf(260.0/size.x,(y-150)/size.y)
	var dest_size=(size*scale_factor).round()
	var origin=Vector2(222-dest_size.x/2,round((y+84)/2)-dest_size.y/2)
	for slice in range(0,int(size.y),3):
		var height=mini(3,int(size.y)-slice)
		var noise=sin(product.hero*14.1+slice*91.7+floor(mystery_clock*8)*12.6)
		if noise < -0.5: continue
		var dx=round(noise*20)
		g.draw_texture_rect_region(texture,Rect2(origin+Vector2(dx,slice*scale_factor),Vector2(dest_size.x,height*scale_factor)),Rect2(0,slice,size.x,height),Color("555555"))
	g.sprite("lock",Rect2(202,round((y+84)/2)-20,40,40))
	var box=text_box(g)
	frame(g,box)
	var symbols=["?? / ? ? / ??", "??? / ?? / ?", "? / ???? / ??", "?? / ? / ???"]
	for i in 4:
		var shift=round(sin(i*19+floor(mystery_clock*8)*12)*12)
		g.letters(symbols[(i+int(mystery_clock*4))%symbols.size()],box.get_center()+Vector2(shift,(i-1.5)*25),18,320,Color("777777"))
