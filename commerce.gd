extends RefCounted

const ITEMS = {
	"com.mcosoft.bbvoid.starter": 5,
	"com.mcosoft.bbvoid.void": 6
}
var native
var prices = {}
var busy = false
var restore_status = ""
var restoring = false
var privacy = false
var loading = false
var on_reward: Callable
var on_failure: Callable

func start(g):
	if OS.get_name() != "iOS" or not Engine.has_singleton("BBVoidGameKit"): return
	native = Engine.get_singleton("BBVoidGameKit")
	g.shop.rewarded_provider = watch
	native.store_command("start")

func catalog():
	if native and not loading:
		loading = true
		native.store_command("catalog")

func watch(success, failure):
	if not native or on_reward.is_valid() or on_failure.is_valid():
		failure.call()
		return
	on_reward = success
	on_failure = failure
	native.store_command("ad")

func request(g, id):
	if not native or busy: return
	if id == "privacy":
		native.store_command(id)
		return
	if id != "restore" and not prices.has(id): return
	restoring = id=="restore"
	restore_status=""
	busy = true
	native.store_command(id)
	g.layout()
	g.queue_redraw()

func tick(g):
	if not native: return
	var raw = native.store_poll()
	if raw == "": return
	var data = JSON.parse_string(raw)
	if data is Dictionary: receive(g, data)

func receive(g, data):
	var visible = g.screen in ["shop","detail"]
	var action = data.get("event","")
	match action:
		"reward","noAd":
			var callback = on_reward if action == "reward" else on_failure
			on_reward = Callable()
			on_failure = Callable()
			if callback.is_valid(): callback.call()
			return
		"privacy": privacy = data.required == "1"
		"prices","unsupported":
			loading = false
			prices.clear()
			for id in ITEMS:
				if data.has(id): prices[id] = data[id]
			if action == "unsupported":
				busy = false
				if restoring: restore_status="RESTORE UNAVAILABLE"
				restoring=false
		"grant","owned":
			if not ITEMS.has(data.id): return
			var hero = ITEMS[data.id]
			var snapshot = g.cfg.duplicate(true)
			if hero not in g.cfg.heroes: g.cfg.heroes.append(hero)
			if action == "grant" and data.id not in g.cfg.paid:
				if hero == 5: g.cfg.coin += 5000
				if hero == 6: g.cfg.remains += 100
			if data.id not in g.cfg.paid: g.cfg.paid.append(data.id)
			if snapshot != g.cfg and not g.save():
				g.cfg = snapshot
				if visible: g.shop.popup(g,"SAVE FAILED","REOPEN TO RETRY")
				return
			if action == "grant":
				native.store_command("finish:"+data.transaction)
				if visible: g.shop.popup(g,"PURCHASED","ITEM UNLOCKED")
		"privacyFailed":
			if visible: g.shop.popup(g,"UNAVAILABLE","TRY AGAIN LATER")
		"restored","done","failed","pending","cancelled":
			busy = false
			if restoring:
				restore_status="PURCHASES CHECKED" if action=="restored" else "RESTORE FAILED"
				restoring=false
			if visible:
				if action == "restored": g.shop.popup(g,"RESTORE COMPLETE","PURCHASES CHECKED")
				if action == "failed": g.shop.popup(g,"STORE ERROR","TRY AGAIN LATER")
				if action == "pending": g.shop.popup(g,"PENDING","AWAITING APPROVAL")
	if visible or g.screen=="settings":
		g.layout()
		g.queue_redraw()
