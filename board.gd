extends RefCounted

# Each row contains seven cells. Positive numbers are HP, negative HP denotes
# a triangle, and P is a pickup. Row order is top to bottom.
const P = 10000
const STAGES = [
	[[0,1,0,2,0,1,0],[0,0,1,0,1,0,0],[0,0,0,P,0,0,0]],
	[[0,2,0,2,0,2,0],[2,0,2,0,2,0,1],[0,0,P,1,0,0,0]],
	[[0,2,2,2,2,2,0],[2,0,0,-2,0,0,1],[0,-1,0,0,0,-1,0],[0,0,1,P,0,0,0]],
	[[2,0,2,0,2,0,2],[0,-2,0,2,0,-2,2],[2,P,2,-2,2,0,2],[0,0,2,P,2,0,0]],
	[[2,2,0,3,0,2,2],[2,-3,0,2,0,-2,0],[2,0,-2,0,-2,0,2],[0,2,0,2,-2,2,0],[0,0,-2,P,-2,0,2]],
	[[3,3,0,3,0,3,3],[3,-3,3,0,3,-3,0],[3,0,2,-3,0,0,3],[0,2,-2,0,-2,2,0],[2,2,0,P,0,0,2]],
	[[3,0,4,3,4,0,3],[3,-3,3,0,0,-3,3],[0,0,3,-3,3,3,0],[-2,2,0,P,0,2,-2],[0,-2,-2,0,-2,-2,0]],
	[[3,4,0,4,0,4,3],[0,-4,3,0,3,-3,0],[3,0,0,3,0,3,3],[3,0,-3,0,-3,0,3],[0,2,2,2,2,P,0],[0,0,P,-2,2,2,0]],
	[[4,3,0,4,0,3,4],[3,-3,3,0,3,-3,3],[3,0,0,-3,0,-3,3],[3,0,3,3,2,0,3],[-2,2,0,0,0,2,-2],[0,0,2,0,P,2,0]],
	[[4,3,4,0,4,3,4],[0,-4,3,4,3,-4,0],[3,3,0,-3,0,3,3],[3,3,3,0,3,0,3],[0,-3,3,0,3,-2,0],[2,0,0,P,0,-2,2]],
	[[4,3,0,5,0,3,4],[0,-4,3,0,3,-4,3],[4,0,3,-4,3,0,4],[-3,0,4,3,3,0,-3],[3,3,0,0,3,3,3],[-2,0,2,P,2,0,0]],
	[[3,4,4,0,4,4,3],[-3,0,3,5,3,0,-3],[3,3,-4,0,-4,0,3],[4,0,3,3,3,0,4],[-3,P,0,P,0,3,3],[-3,3,0,3,0,3,-2]],
	[[4,4,0,5,0,4,4],[3,-3,3,0,3,-3,3],[0,-3,4,-4,4,-3,0],[3,-3,0,3,0,-3,3],[3,3,3,0,3,0,3],[0,2,P,0,-3,2,0]],
	[[4,0,4,5,4,0,4],[3,4,0,-3,0,4,3],[-4,0,3,3,3,0,-4],[3,0,4,4,3,0,3],[3,3,-3,0,-3,3,-3],[0,-2,2,3,P,-2,0]],
	[[4,-4,4,5,4,0,4],[3,4,0,4,0,4,3],[0,3,4,-4,4,3,0],[4,-3,3,0,3,-3,4],[3,3,0,4,0,3,3],[0,3,-3,P,-3,3,0]],
	[[5,5,4,6,4,0,5],[-5,0,4,-4,4,0,-5],[4,4,5,0,5,4,4],[5,-4,4,5,0,-4,4],[0,P,4,3,4,3,0],[0,3,-3,P,-3,3,0]],
	[[6,4,5,0,5,4,6],[5,-4,0,6,4,-4,5],[4,0,-5,4,-5,0,4],[0,5,4,4,4,4,0],[4,0,4,P,4,0,4],[3,0,-3,0,-3,3,-3]],
	[[6,5,0,6,4,5,6],[0,-4,5,4,5,-4,4],[5,4,4,-5,4,0,5],[3,4,0,4,0,4,3],[-3,0,4,0,4,3,-3],[3,-3,P,0,3,0,3]],
	[[6,5,-4,5,-4,0,6],[5,4,5,4,5,0,5],[4,4,-5,4,-5,0,4],[4,4,0,5,4,4,4],[0,-3,4,0,4,-3,3],[-3,3,-3,0,P,3,0]],
	[[6,6,6,7,6,0,6],[4,-5,4,0,4,-5,4],[5,4,4,-5,4,0,5],[-4,4,5,0,5,4,-4],[4,P,4,5,0,5,4],[3,3,-3,P,-3,3,0]],
	[[4,4,5,6,5,4,4],[4,-4,4,0,4,-5,4],[0,5,4,0,4,5,0],[0,0,6,4,6,0,0],[0,4,0,P,0,4,0],[-4,0,0,0,0,0,-5]],
	[[6,0,4,5,4,0,6],[5,4,0,5,0,4,5],[-4,4,0,6,0,4,-5],[0,0,5,4,5,0,0],[0,5,0,0,0,5,0],[4,0,0,P,0,0,4]],
	[[4,-4,5,0,5,-5,4],[0,4,6,0,6,4,0],[0,0,4,5,4,0,0],[-4,0,0,P,0,0,-5],[5,4,0,0,0,4,5],[4,0,5,0,5,0,4]],
	[[6,0,0,7,0,0,6],[5,5,6,7,6,5,5],[0,-5,6,0,6,-6,0],[7,0,0,P,0,0,7],[0,5,5,0,5,5,0],[-5,0,5,0,5,0,-6]],
	[[5,6,7,8,7,6,5],[6,-5,5,0,5,-6,6],[7,5,0,0,0,5,7],[6,-6,5,0,5,-5,6],[5,5,6,0,6,5,5],[0,-5,0,P,0,-6,0]],
	[[0,0,6,7,6,0,0],[0,6,5,7,5,6,0],[6,5,-5,0,-6,5,6],[5,0,0,8,0,0,5],[-5,5,0,P,0,5,-6],[0,6,5,0,5,6,0]],
	[[-6,7,6,8,6,7,-7],[6,0,0,7,0,0,6],[7,6,0,8,0,6,7],[0,-6,6,0,6,-7,0],[8,0,7,P,7,0,8],[6,6,0,0,0,6,6]],
	[[8,7,6,0,6,7,8],[0,7,-7,0,-6,7,0],[6,0,8,9,8,0,6],[7,6,0,0,0,6,7],[0,-6,6,P,6,-7,0],[7,0,0,6,0,0,7]],
	[[6,8,7,9,7,8,6],[6,0,-6,6,-7,0,6],[7,0,8,0,8,0,7],[0,7,6,0,6,7,0],[-6,0,0,P,0,0,-7],[6,6,7,0,7,6,6]],
	[[9,8,9,10,9,8,9],[8,7,-8,0,-7,7,8],[7,0,8,10,8,0,7],[9,7,0,P,0,7,9],[7,8,-7,0,-8,8,7],[0,7,8,0,8,7,0]],
	[[7,-7,7,0,7,-8,7],[0,8,7,0,7,8,0],[-6,0,7,0,7,0,-6],[0,0,9,7,9,0,0],[0,7,0,P,0,7,0],[-7,0,0,0,0,0,-8],[7,7,8,9,8,7,7]],
	[[8,7,0,8,0,7,8],[-7,7,0,9,0,7,-8],[7,0,-6,8,-6,0,7],[0,0,8,7,8,0,0],[0,8,0,0,0,8,0],[7,0,0,P,0,0,7],[9,0,7,8,7,0,9]],
	[[0,8,10,0,10,8,0],[0,0,8,9,8,0,0],[0,6,0,-7,0,6,0],[-8,0,0,P,0,0,-9],[9,8,0,0,0,8,9],[8,0,9,0,9,0,8],[8,-8,9,0,9,-9,8]],
	[[8,8,9,10,9,8,8],[0,-8,9,0,9,-9,0],[-6,0,7,0,7,0,-6],[10,0,0,P,0,0,10],[0,8,8,0,8,8,0],[-8,0,8,0,8,0,-9],[9,0,0,10,0,0,9]],
	[[9,-8,8,0,8,-9,9],[10,8,0,0,0,8,10],[7,0,-6,8,-6,0,7],[9,-9,8,0,8,-8,9],[8,8,9,0,9,8,8],[0,-8,0,P,0,-9,0],[8,9,10,11,10,9,8]],
	[[0,10,9,11,9,10,0],[10,9,-9,0,-10,9,10],[0,6,0,-7,0,6,0],[9,0,0,12,0,0,9],[-9,9,0,P,0,9,-10],[0,10,9,0,9,10,0],[0,0,10,11,10,0,0]],
	[[9,0,0,10,0,0,9],[10,9,0,11,0,9,10],[-6,0,7,0,7,0,-6],[0,-9,9,0,9,-10,0],[11,0,10,P,10,0,11],[9,9,0,0,0,9,9],[-9,10,9,11,9,10,-10]],
	[[0,10,-10,0,-9,10,0],[9,0,11,12,11,0,9],[7,0,-6,8,-6,0,7],[10,9,0,0,0,9,10],[0,-9,9,P,9,-10,0],[10,0,0,9,0,0,10],[11,10,9,0,9,10,11]],
	[[10,0,-10,10,-11,0,10],[11,0,12,0,12,0,11],[0,6,0,-7,0,6,0],[0,11,10,0,10,11,0],[-10,0,0,P,0,0,-11],[10,10,11,0,11,10,10],[10,12,11,13,11,12,10]],
	[[11,10,-11,0,-10,10,11],[10,0,11,13,11,0,10],[-6,0,7,0,7,0,-6],[12,10,0,P,0,10,12],[10,11,-10,0,-11,11,10],[0,10,11,0,11,10,0],[12,11,12,13,12,11,12]],
	[[11,11,-10,0,-10,11,11],[11,0,11,13,11,0,11],[-10,11,0,0,0,11,-10],[13,11,0,P,0,11,13],[0,-10,11,0,11,-10,0],[11,11,-10,0,-10,11,11],[11,13,11,11,11,13,11]],
	[[13,13,12,12,12,0,0],[12,0,-10,12,0,-10,12],[12,12,0,12,0,12,12],[-10,12,0,P,0,12,-10],[12,12,0,12,0,12,12],[12,-10,0,12,-10,0,12],[0,0,12,12,12,13,13]],
	[[11,13,0,13,0,13,11],[11,11,11,-10,11,11,11],[-10,0,11,0,11,0,-10],[13,11,0,P,0,11,13],[11,0,-10,11,-10,0,11],[-10,11,0,11,0,11,-10],[13,11,11,0,11,11,13]],
	[[-11,14,12,0,12,14,-11],[12,0,12,12,12,0,12],[12,-11,12,0,12,-11,12],[14,12,0,P,0,12,14],[0,12,12,0,12,12,0],[12,-11,0,14,0,-11,12],[12,12,14,12,14,12,12]],
	[[12,-11,14,14,14,-11,12],[12,12,0,0,0,12,12],[14,0,12,-11,12,0,14],[12,0,-11,P,-11,0,12],[14,12,0,0,0,12,14],[-11,12,12,0,12,12,-11],[12,14,12,12,12,14,12]],
	[[14,14,12,0,12,14,14],[12,-11,0,12,0,-11,12],[12,12,-11,12,-11,12,12],[0,14,12,0,12,14,0],[12,-11,0,P,0,-11,12],[12,0,12,12,12,0,12],[14,14,12,0,12,14,14]],
	[[13,0,13,13,13,0,13],[15,13,-12,13,-12,13,15],[13,13,0,0,0,13,13],[-12,0,13,P,13,0,-12],[13,13,0,0,0,13,13],[15,13,-12,13,-12,13,15],[13,15,13,13,13,15,13]],
	[[13,13,15,15,15,13,13],[13,-12,0,0,0,-12,13],[15,0,13,15,13,0,15],[-12,13,0,P,0,13,-12],[0,13,15,-12,15,13,0],[13,13,0,13,0,13,13],[15,15,-12,13,-12,15,15]],
	[[15,15,0,13,0,15,15],[13,-12,13,15,13,-12,13],[15,0,13,0,13,0,15],[13,13,0,P,0,13,13],[-12,13,13,0,13,13,-12],[13,0,13,15,13,0,13],[15,15,13,13,13,15,15]],
	[[0,0,14,16,14,0,0],[0,14,16,-13,16,14,0],[14,-13,14,14,14,-13,14],[16,14,0,P,0,14,16],[16,14,0,14,0,14,16],[14,-13,16,16,16,-13,14],[16,16,14,14,14,16,16]]
]
const Skills = preload("res://ball_skills.gd")
const R = 7.0
const HALF = 26.5
const LEFT = 13.0
const RIGHT = 431.0
const TOP = 64.0
const PITCH = 61.0
var pitch = PITCH
const SPEED = 585.0
const DELAY = 0.115
const FLASH = 0.075
const STALL_TIME = 3.0
const STALL_DY = 1.5
const STALL_SLOPE = 0.001
const RECALL_TIME = 0.4
const CLEAR_RECALL_TIME = 0.28
const CIRCLE_FROM = 12
const CIRCLE_CHANCE = 0.024
const INF_DIST = 1e8
const CORNERS = [Vector2(-HALF,-HALF),Vector2(HALF,-HALF),Vector2(HALF,HALF),Vector2(-HALF,HALF)]
var blocks = []
var balls = []
var sparks = []
var stage = 1
var turn = 1
var score = 0
var count = 1
var bonus = 0
var broken = 0
var hundredths = 0
var pending = 0
var delay = 0.0
var baseline = 840.0
var origin = 222.0
var returned = -1.0
var direction = Vector2.UP
var firing = false
var revive_used = false
var result = ""
var rng = RandomNumberGenerator.new()
# Skill rolls must not advance the level generator.
var skill_rng = RandomNumberGenerator.new()
var skill = Skills.effect("plain",0)
var radius = R
var ball_speed = SPEED
signal sound(kind)

func start(level, bottom, story_balls=1, pattern="plain", skill_level=0):
	revive_used=false
	skill=Skills.effect(pattern,skill_level)
	radius=R*(1.0+skill.growth/100.0)
	ball_speed=SPEED*(1.0+skill.velocity/100.0)
	broken = 0
	hundredths = 0
	bonus = 0
	delay = 0.0
	stage = level
	baseline = bottom
	pitch = PITCH
	var rows_to_floor = floor((bottom-166.0)/PITCH)
	if bottom-166.0-rows_to_floor*PITCH<2*R:
		pitch = (bottom-166.0)/rows_to_floor
	elif bottom-166.0-rows_to_floor*PITCH<2*radius:
		# Keep the original losing row, but leave space for the larger launch.
		pitch = (bottom-166.0-2*radius-0.01)/rows_to_floor
	turn = 1
	score = 0
	count = story_balls if stage else 1
	origin = 222.0
	returned = -1.0
	result = ""
	firing = false
	pending = 0
	blocks.clear()
	balls.clear()
	sparks.clear()
	if stage:
		var rows = STAGES[stage-1]
		# Carry rounding across cells so even 1 HP blocks scale fairly.
		var percent = 150 + maxi(0,stage-10)
		var remainder = 50
		for i in rows.size():
			for x in 7:
				var v = rows[i][x]
				if v and v!=P:
					var scaled = absi(v)*percent+remainder
					remainder = scaled%100
					v = signi(v)*floori(scaled/100.0)
				if v:
					add_cell(x,i,v)
	else:
		for i in 3:
			endless_row(i)

func add_cell(x, row, value, orb=false):
	var shape = "orb" if orb else ("triangle" if value<0 else ("plus_one" if value==P else "block"))
	var corner = rng.randi_range(0,3)
	var c = Vector2(43+60*x,139.5+row*pitch)
	var points = []
	var edges = []
	for i in 4:
		if shape!="triangle" or i!=(corner+2)%4:
			points.append(CORNERS[i])
	for i in points.size():
		var e = points[(i+1)%points.size()] - points[i]
		edges.append([points[i],e.normalized(),e.length(),e.normalized().orthogonal()])
	blocks.append({pos=c,hp=abs(value),initial_hp=abs(value),kind=shape,corner=corner,edges=edges,flash=0.0})

func endless_row(row):
	var slots = [0,1,2,3,4,5,6]
	for i in range(6,0,-1):
		var j = rng.randi_range(0,i)
		var temp = slots[i]
		slots[i] = slots[j]
		slots[j] = temp
	var amount = min(5,3+int(turn/6.0))
	var hp = 1+int((turn-1)/3.0)
	for i in amount:
		var orb = turn>=CIRCLE_FROM and rng.randf()<CIRCLE_CHANCE
		var tri = turn>=4 and rng.randf()<0.2
		var value = rng.randi_range(max(1,hp-1),hp+int(turn/7.0))
		value = roundi(value*1.15)
		add_cell(slots[i],row,-value if tri else value,orb)
	if (turn>1 or row==2) and turn%3!=0 and (turn==1 or rng.randf()<0.85):
		add_cell(slots[amount],row,P)

func launch():
	return Vector2(origin,baseline-radius)

func aim(v):
	if v.length()<9 or v.y>=0:
		return Vector2.ZERO
	return Vector2(v.x,min(v.y,-abs(v.x)*0.18)).normalized()

func fire(d):
	if firing or result or d==Vector2.ZERO:
		return
	direction = d
	firing = true
	returned = -1.0
	broken = 0
	hundredths = 0
	bonus = 0
	pending = count
	delay = 0.0
	sound.emit("fire")

# Time of entry of a ray into a disk. Reject the departing root.
func disk(p:Vector2,d:Vector2,r:float)->float:
	var along = -p.dot(d)
	if along<=0: return INF_DIST
	var delta = r*r - p.cross(d)**2
	if delta<=0.00001: return INF_DIST
	return maxf(0,along-sqrt(delta))

# Sweep the ball against offset edges and round vertex caps.
func trace(p:Vector2,d:Vector2,limit:float):
	var best = limit
	var normal = Vector2.ZERO
	var hit = null
	if abs(d.x)>0.000001:
		var tx = ((RIGHT-radius if d.x>0 else LEFT+radius)-p.x)/d.x
		if tx<=best:
			best = maxf(tx,0)
			normal = Vector2.LEFT if d.x>0 else Vector2.RIGHT
	if abs(d.y)>0.000001:
		var ty = ((baseline-radius if d.y>0 else TOP+radius)-p.y)/d.y
		if ty<=best:
			best = maxf(ty,0)
			normal = Vector2.UP if d.y>0 else Vector2.DOWN
	if normal==Vector2.UP: hit = "floor"
	for b in blocks:
		if b.kind=="plus_one" or b.hp<=0: continue
		var q:Vector2 = p-b.pos
		if abs(q.x)>HALF+radius+best or abs(q.y)>HALF+radius+best: continue
		if b.kind=="orb":
			var t = disk(q,d,HALF+radius)
			if t<best:
				best=t
				normal=(q+t*d).normalized()
				hit=b
			continue
		for edge in b.edges:
			var a:Vector2 = q-edge[0]
			var n:Vector2 = edge[3]
			var dot = d.dot(n)
			if dot < -0.000001:
				var t = (radius-a.dot(n))/dot
				if t>=-0.0001 and t<best:
					var projection = (a+d*t).dot(edge[1])
					if projection>=0 and projection<=edge[2]:
						best=maxf(t,0)
						normal=n
						hit=b
			var cap = disk(a,d,radius)
			if cap<best:
				best=cap
				normal=(a+d*cap).normalized()
				hit=b
	return [best,normal,hit]

func reflect(d,n):
	var v = d.bounce(n).normalized()
	# Preserve the original glancing bounce outside the horizontal stall band.
	if abs(v.y)>STALL_SLOPE and abs(v.y)<0.025 and abs(n.x)>0.999:
		v = Vector2(v.x,0.08).normalized()
	return v

func guide(d):
	var dots = []
	var p = launch()
	for i in 10+skill.dots:
		var left = 21.0 if i==0 else 17.0
		for j in 12:
			if left<=0.00001: break
			var h = trace(p,d,left)
			p += d*h[0]
			left -= h[0]
			if h[1]!=Vector2.ZERO:
				if h[2] is String: return dots
				d = reflect(d,h[1])
				p += h[1]*0.002
				left -= 0.002
		dots.append(p)
	return dots

func strike(b, contact):
	if b.hp<=0 or b.kind=="plus_one": return
	damage(b,contact,1)
	if not skill.chain_chance or skill_rng.randi_range(0,9999)>=skill.chain_chance: return
	var closest=null
	var best=INF_DIST
	for other in blocks:
		if is_same(other,b) or other.hp<=0 or other.kind=="plus_one": continue
		var distance=b.pos.distance_squared_to(other.pos)
		if distance<best:
			best=distance
			closest=other
	if closest!=null:
		# A secondary hit uses the same scoring path but cannot trigger a chain.
		damage(closest,closest.pos,skill.damage)

func damage(b,contact,amount):
	b.hp=maxi(0,b.hp-amount)
	b.flash = FLASH
	sparks.append({pos=contact,time=FLASH})
	if stage==0 and b.hp==0:
		broken += 1
		hundredths += b.initial_hp*(100+min(25,(broken-1)*5))
		@warning_ignore("integer_division")
		score += hundredths/100
		hundredths %= 100
	sound.emit("break" if b.hp<=0 else "hit")

func reset_watch(ball):
	ball.still = 0.0
	ball.start_y = ball.pos.y
	ball.last_wall = 0
	ball.walls = 0

func move_ball(ball, distance):
	if not ball.has("still"): reset_watch(ball)
	for pass_index in 24:
		if distance<=0.00001: break
		var h = trace(ball.pos,ball.dir,distance)
		for b in blocks:
			if b.kind=="plus_one" and b.hp>0 and disk(ball.pos-b.pos,ball.dir,radius+12)<=h[0]:
				b.hp = 0
				reset_watch(ball)
				bonus += 1
				sound.emit("bonus")
		ball.pos += ball.dir*h[0]
		if abs(ball.dir.y)>STALL_SLOPE or abs(ball.pos.y-ball.start_y)>STALL_DY:
			reset_watch(ball)
		else:
			ball.still += h[0]/ball_speed
		distance -= h[0]
		if h[1]==Vector2.ZERO: break
		if h[2] is String:
			ball.remaining = distance
			return true
		if h[2]!=null:
			strike(h[2],ball.pos-radius*h[1])
			reset_watch(ball)
		elif h[1].x!=0:
			var wall = int(h[1].x)
			if wall==ball.last_wall: reset_watch(ball)
			ball.last_wall = wall
			ball.walls += 1
		else:
			reset_watch(ball)
		ball.dir = reflect(ball.dir,h[1])
		ball.pos += h[1]*0.002
		distance -= 0.002
	return false

func has_targets():
	return blocks.any(func(b): return b.hp>0 and b.kind!="plus_one")

func step(dt, speed_scale=1.0):
	if not firing: return
	var clearing = not has_targets()
	if clearing:
		# Never launch the remaining volley or collect pickups while recalling.
		pending = 0
	delay -= dt
	if pending and delay<=0:
		var original={pos=launch(),dir=direction}
		if skill.duplicate_chance>0: original.copy_timer=2.0
		balls.append(original)
		pending -= 1
		delay += DELAY
	var active = []
	var first = -1.0
	var landing = returned
	for ball in balls:
		if clearing and not ball.has("recall"):
			ball.recall = 0.0
		if ball.has("recall"):
			# Interpolate the remaining distance so a late natural landing can retarget smoothly.
			var elapsed = ball.recall
			ball.recall = minf(1.0,elapsed+dt/((CLEAR_RECALL_TIME if clearing else RECALL_TIME)*speed_scale))
			var target = Vector2(returned if returned>=0 else origin,baseline-radius)
			var a = smoothstep(0.0,1.0,elapsed)
			var b = smoothstep(0.0,1.0,ball.recall)
			ball.pos = ball.pos.lerp(target,(b-a)/maxf(0.000001,1.0-a))
			if ball.recall<1.0: active.append(ball)
		elif move_ball(ball,dt*ball_speed):
			if returned<0 and ball.remaining>first:
				first=ball.remaining
				landing=ball.pos.x
		else:
			if ball.still>=STALL_TIME and ball.walls>=2 and abs(ball.dir.y)<=STALL_SLOPE:
				ball.recall = 0.0
			elif ball.has("copy_timer"):
				ball.copy_timer-=dt
				if ball.copy_timer<=0.000001:
					ball.copy_timer+=2.0
					if skill_rng.randi_range(0,9999)<skill.duplicate_chance:
						# Copies have no timer and cannot duplicate.
						active.append({pos=ball.pos,dir=Vector2.from_angle(skill_rng.randf_range(0.0,TAU))})
			active.append(ball)
	returned=landing
	balls = active
	if balls.is_empty() and pending==0:
		firing = false
		if returned>=0: origin = returned
		count += bonus
		end_turn()

func end_turn():
	broken = 0
	hundredths = 0
	blocks = blocks.filter(func(b):return b.hp>0)
	if stage and not blocks.any(func(b):return b.kind!="plus_one"):
		result = "win"
		return
	turn += 1
	for b in blocks:
		b.pos.y += pitch
		if b.pos.y+HALF>=baseline-0.001:
			if b.kind!="plus_one":
				result = "loss"
			else:
				b.hp = 0
	if not stage and result=="": endless_row(0)

func revive():
	if result!="loss" or revive_used: return
	revive_used=true
	blocks=blocks.filter(func(b): return b.hp>0 and b.pos.y+HALF<baseline-0.001)
	result=""
	if not stage:
		endless_row(0)
	elif not blocks.any(func(b):return b.kind!="plus_one"):
		result="win"

func visuals(dt):
	for b in blocks:
		b.flash = max(0,b.flash-dt)
	for s in sparks:
		s.time -= dt
	sparks = sparks.filter(func(s):return s.time>0)
	blocks = blocks.filter(func(b):return b.hp>0 or b.flash>0)
