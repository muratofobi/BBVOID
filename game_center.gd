extends RefCounted

const BOARDS = {
	"alltime":"bbvoid.endless.alltime",
	"monthly":"bbvoid.endless.monthly",
	"weekly":"bbvoid.endless.weekly"
}
const INTERVAL = 60.0
const INK = Color("a5a6ba")
const MEDALS = [Color("ffe327"),Color("c5d5e8"),Color("f19246")]
const LIST_TOP = 222
const LIST_SHIFT = LIST_TOP-196
const ROW_HEIGHT = 55
var offset = 0.0
var start_offset = 0.0
var waiting = false

var plugin
var scope = "global"
var period = "alltime"
var status = "GAME CENTER UNAVAILABLE"
var rows = []
var mine = {}
var player = ""
var run_owner = ""
var request = 0
var age = 0.0
var poll_in = 0.0
var retry_in = {}
var sending = {}

func start(g):
	if OS.get_name()!="iOS" or not Engine.has_singleton("BBVoidGameKit"): return
	plugin=Engine.get_singleton("BBVoidGameKit")
	plugin.authenticate()
	tick(g,0)

func start_run():
	# Never attach an anonymous run to someone who signs in later.
	run_owner=plugin.player_id() if plugin else ""

func record(g,score):
	if not plugin or run_owner=="" or score<=0: return
	# Legacy pending scores belong exclusively to the classic board.
	var pending=g.cfg.pending_scores
	pending[run_owner]=maxi(score,pending.get(run_owner,0))
	var earned_at=int(Time.get_unix_time_from_system())
	var periods=g.cfg.pending_periods.get(run_owner,{})
	for key in ["weekly","monthly"]:
		var queue=periods.get(key,[])
		# A newer, higher score supersedes a lower one even across a reset.
		while not queue.is_empty() and queue.back().score<=score:
			queue.pop_back()
		queue.append({score=score,at=earned_at})
		periods[key]=queue
	g.cfg.pending_periods[run_owner]=periods
	g.save()
	send_pending(g)

func send_pending(g):
	if not plugin or player=="" or player!=plugin.player_id(): return
	var periods=g.cfg.pending_periods.get(player,{})
	for key in BOARDS:
		if sending.has(key) or retry_in.get(key,0)>0: continue
		var item
		if key=="alltime":
			item={score=g.cfg.pending_scores.get(player,0),at=0}
			if not item.score: continue
		else:
			if not periods.has(key): continue
			item=periods[key].front()
		sending[key]=item
		retry_in[key]=INTERVAL
		plugin.submit(BOARDS[key],player,item.score,item.at)

func submitted(g,event):
	var key=BOARDS.find_key(event.get("board",""))
	if key==null or not sending.has(key): return
	var item=sending[key]
	if event.score!=item.score or event.get("at",-1)!=item.at: return
	sending.erase(key)
	if not event.ok and not event.get("expired",false): return
	retry_in.erase(key)
	if key=="alltime":
		if g.cfg.pending_scores.get(player,0)<=item.score:
			g.cfg.pending_scores.erase(player)
	else:
		var periods=g.cfg.pending_periods[player]
		var queue=periods[key]
		if queue.front()==item: queue.pop_front()
		if queue.is_empty(): periods.erase(key)
		if periods.is_empty(): g.cfg.pending_periods.erase(player)
	g.save()
	send_pending(g)
	if event.ok and g.screen=="rankings" and period==key: refresh(scope,true)

func refresh(tab,keep=false):
	request+=1
	age=0
	if not keep or scope!=tab or not plugin or player=="":
		offset=0
		rows=[]
		mine={}
		status="LOADING"
	scope=tab
	waiting=false
	if not plugin: status="GAME CENTER UNAVAILABLE"
	elif player=="": status="SIGN IN TO GAME CENTER"
	else:
		waiting=true
		plugin.fetch(BOARDS[period],player,scope=="friends",request)

func failure(reason):
	waiting=false
	rows=[]
	mine={}
	offset=0
	status=reason

func receive(g,event):
	if not waiting or event.get("request",-1)!=request or event.get("scope","")!=scope: return
	if not event.get("ok",false):
		failure("CONNECTION ERROR" if event.get("network",false) else "GAME CENTER UNAVAILABLE")
		return
	var entries=event.get("rows",null)
	var personal=event.get("mine",null)
	if not entries is Array or not personal is Dictionary:
		failure("GAME CENTER UNAVAILABLE")
		return
	for row in entries:
		if not row is Dictionary or not row.has_all(["alias","rank","score"]):
			failure("GAME CENTER UNAVAILABLE")
			return
	waiting=false
	rows=entries
	mine=personal
	status="NO SCORES" if rows.is_empty() else ""
	offset=minf(offset,limit(g))

func tick(g,dt):
	if not plugin: return
	age+=dt
	for key in retry_in.keys():
		retry_in[key]-=dt
		if retry_in[key]<=0:
			retry_in.erase(key)
			sending.erase(key)
	poll_in-=dt
	if poll_in>0: return
	poll_in=0.25
	var account=plugin.player_id()
	if account!=player:
		sending.clear()
		retry_in.clear()
		player=account
		refresh(scope)
	if player!="" and (g.cfg.pending_scores.has(player) or g.cfg.pending_periods.has(player)):
		send_pending(g)
	for i in 12:
		var raw=plugin.poll()
		if raw=="": break
		var event=JSON.parse_string(raw)
		if not event is Dictionary or player=="" or event.get("owner","")!=player: continue
		if event.has("score"): submitted(g,event)
		else: receive(g,event)
	if g.screen=="rankings":
		if waiting and age>12: failure("CONNECTION ERROR")
		if age>=INTERVAL: refresh(scope,true)
		g.queue_redraw()

func footer(g):
	return g.height-130

func limit(g):
	if rows.size()<=3: return 0.0
	return maxf(0,LIST_SHIFT+502+(rows.size()-3)*ROW_HEIGHT-footer(g)+14)

func in_list(g,y):
	return y>=LIST_TOP and y<footer(g)

func scroll(g,amount):
	offset=clampf(offset+amount,0,limit(g))
	g.queue_redraw()

func drag(g,p):
	offset=start_offset
	scroll(g,g.start_at.y-p.y)

func trophy(g,x,y,scale,col):
	# The cup, handles and stepped base share one pixel grid.
	var bands=[[-5,0,10,1],[-6,1,12,1],[-6,2,1,2],[5,2,1,2],[-4,2,8,3],
		[-5,4,10,1],[-3,5,6,1],[-2,6,4,1],[-1,7,2,1],[-2,8,4,1],[-3,9,6,1]]
	for b in bands:
		g.draw_rect(Rect2(x+b[0]*scale,y+b[1]*scale,b[2]*scale,b[3]*scale),col)

func username(g,value,center,width,h,left=false):
	var text=String(value).replace("\n"," ").replace("\r"," ")
	var glyphs=g.Local.upper(g.cfg.language,text)
	var supported=glyphs.length()<=floor(width/10.0)
	for ch in glyphs:
		if ch!=" " and ch!="." and not g.FONT.contains(ch) and ch not in g.Local.BASE: supported=false
	if supported:
		if left: center.x+=minf(width,(glyphs.length()-0.18)*h*0.95)*0.5
		g.pixel_letters(glyphs,center,h,width)
		return
	# Preserve Game Center aliases outside the atlas, including mixed scripts.
	var font=ThemeDB.fallback_font
	var size=h
	while size>14 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size-=1
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		while text.length() and font.get_string_size(text+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			text=text.left(-1)
		text+="…"
	var x=center.x if left else center.x-width/2
	g.draw_string(font,Vector2(round(x),round(center.y+size*0.34)),text,HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_CENTER,width,size)

func podium(g,i,dy):
	var entry=rows[i]
	var col=MEDALS[i]
	var x=[222,85,359][i]
	var y=dy+(205 if i==0 else 245)
	trophy(g,x,y,5 if i==0 else 4,col)
	username(g,entry.alias,Vector2(x,y+(74 if i==0 else 69)),127,16)
	g.letters(str(int(entry.score)),Vector2(x,y+(104 if i==0 else 99)),18,124,col)
	var h=83 if i==0 else 50
	g.shop.frame(g,Rect2(x-65,dy+431-h,130,h),col,3,false)
	g.letters(str(int(entry.rank)),Vector2(x,dy+431-h/2),32 if i==0 else 21,110,col)

func paint(g):
	offset=minf(offset,limit(g))
	var dy=LIST_SHIFT-round(offset)
	var end=footer(g)
	if status!="":
		g.letters(status,Vector2(222,round((end+LIST_TOP)/2)),20,392)
	else:
		if dy+431>=LIST_TOP:
			for i in mini(3,rows.size()): podium(g,i,dy)
		if rows.size()>3 and dy+498>=LIST_TOP:
			g.letters("RANK",Vector2(55,dy+472),14,63,INK)
			g.letters("PLAYER",Vector2(147,dy+472),14,90,INK)
			g.letters("SCORE",Vector2(389,dy+472),14,66,INK)
			g.draw_rect(Rect2(22,dy+495,400,2),INK)
		for i in range(3,rows.size()):
			var y=dy+528+(i-3)*ROW_HEIGHT
			if y-22>=end: break
			if y+29<LIST_TOP: continue
			var entry=rows[i]
			g.letters(str(int(entry.rank)),Vector2(55,y),19,62)
			username(g,entry.alias,Vector2(107,y),183,18,true)
			var score=str(int(entry.score))
			var width=minf(124,(score.length()-0.18)*18)
			g.letters(score,Vector2(421-width/2,y),19,width)
			if i+1<rows.size():
				for x in range(24,420,10): g.draw_rect(Rect2(x,y+27,5,2),Color("383946"))
	# Mask only the scroll viewport edges, keeping the tabs and footer pinned.
	g.draw_rect(Rect2(0,-220,444,LIST_TOP+220),Color.BLACK)
	g.draw_rect(Rect2(0,end,444,230),Color.BLACK)
	g.letters("ENDLESS",Vector2(249,40),16,113,g.NEON)
	g.letters("LEADERBOARD",Vector2(249,78),29,300)
	g.shop.frame(g,Rect2(20,end,404,109),g.NEON,3,false)
	g.draw_rect(Rect2(203,end+21,2,65),g.NEON)
	g.letters("YOUR RANK",Vector2(112,end+31),14,155,g.NEON)
	g.letters("BEST SCORE",Vector2(313,end+31),14,178,g.NEON)
	var ranked=int(mine.get("rank",0))>0
	g.letters(str(int(mine.rank)) if ranked else "-",Vector2(112,end+75),26,157)
	g.letters(str(int(mine.score)) if ranked and mine.has("score") else "-",Vector2(313,end+75),26,180)
