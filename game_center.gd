extends RefCounted

const BOARD = "bbvoid.endless.alltime"
const INTERVAL = 60.0
var plugin
var scope = "global"
var status = "GAME CENTER UNAVAILABLE"
var rows = []
var mine = {}
var player = ""
var run_owner = ""
var request = 0
var age = 0.0
var poll_in = 0.0
var retry_in = 0.0
var sending = 0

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
	var pending=g.cfg.pending_scores
	pending[run_owner]=maxi(score,pending.get(run_owner,0))
	g.save()
	send_pending(g)

func send_pending(g):
	if not plugin or player=="" or player!=plugin.player_id() or sending: return
	sending=g.cfg.pending_scores.get(player,0)
	if sending:
		retry_in=INTERVAL
		plugin.submit(BOARD,player,sending)

func refresh(tab):
	scope=tab
	request+=1
	age=0
	rows=[]
	mine={}
	if not plugin: return
	status="SIGN IN TO GAME CENTER" if player=="" else "LOADING"
	if player!="": plugin.fetch(BOARD,player,scope=="friends",request)

func tick(g,dt):
	if not plugin: return
	age+=dt
	retry_in-=dt
	poll_in-=dt
	if poll_in>0: return
	poll_in=0.25
	var account=plugin.player_id()
	if account!=player:
		sending=0
		player=account
		refresh(scope)
		send_pending(g)
	if sending and retry_in<=0: sending=0
	if retry_in<=0 and g.cfg.pending_scores.has(player): send_pending(g)
	for i in 12:
		var raw=plugin.poll()
		if raw=="": break
		var event=JSON.parse_string(raw)
		if not event is Dictionary or event.get("owner","")!=player: continue
		if event.has("score"):
			if event.ok and g.cfg.pending_scores.get(player,0)<=event.score:
				g.cfg.pending_scores.erase(player)
				g.save()
			if event.score==sending: sending=0
			if event.ok:
				send_pending(g)
				if g.screen=="rankings": refresh(scope)
		elif event.get("request",-1)==request:
			rows=event.get("rows",[])
			mine=event.get("mine",{})
			status="" if not rows.is_empty() else ("NO SCORES" if event.ok else "UNAVAILABLE")
	if g.screen=="rankings":
		if age>=INTERVAL: refresh(scope)
		elif age>12 and status=="LOADING": status="UNAVAILABLE"
		g.queue_redraw()

func paint(g):
	g.letters("ENDLESS",Vector2(251,63),34,277)
	if status!="": g.letters(status,Vector2(222,350),21,396)
	for i in rows.size():
		var row=rows[i]
		var y=254+i*56
		g.letters(str(int(row.rank)),Vector2(56,y),20,78)
		g.letters(str(int(row.score)),Vector2(358,y),20,125)
		# Game Center aliases may contain glyphs outside the pixel atlas.
		var alias=String(row.alias).to_upper()
		var supported=true
		for ch in alias:
			if ch!=" " and not g.FONT.contains(ch): supported=false
		if supported: g.letters(alias,Vector2(194,y),18,176)
		else: g.draw_string(ThemeDB.fallback_font,Vector2(106,y+7),row.alias,HORIZONTAL_ALIGNMENT_CENTER,176,18)
	g.draw_rect(Rect2(24,660,396,3),Color.WHITE)
	var rank=str(int(mine.rank)) if mine.get("rank",0)>0 else "-"
	g.letters("YOUR RANK "+rank,Vector2(222,712),22,385)
