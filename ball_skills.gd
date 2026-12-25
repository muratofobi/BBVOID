extends RefCounted

const MAX_LEVEL = 20
const COST_PER_LEVEL = 100
const NAMES = {
	"plain":"GROWTH", "A1":"CHAIN DAMAGE", "A3":"EXTENDED AIM",
	"B2":"VELOCITY", "B4":"MULTISHOT"
}
const INFO = {
	"plain":["INCREASES BALL SIZE AND", "ITS COLLISION RADIUS"],
	"A1":["EACH HIT CAN ALSO DAMAGE", "THE NEAREST OTHER BLOCK"],
	"A3":["ADDS DOTS TO THE AIM GUIDE", "ALONG THE BOUNCE PATH"],
	"B2":["INCREASES BALL SPEED", "WITHOUT CHANGING DAMAGE"],
	"B4":["EACH VOLLEY CAN LAUNCH", "TEMPORARY EXTRA BALLS"]
}

static func level(cfg,pattern):
	var value=cfg.skill_levels.get(pattern,0)
	return clampi(value,0,MAX_LEVEL) if value is int else 0

static func cost(current):
	return (current+1)*COST_PER_LEVEL if current>=0 and current<MAX_LEVEL else 0

# Probabilities are measured in hundredths of one percent.
static func effect(pattern,lv):
	var stats={growth=0, chain_chance=0, damage=0, dots=0, velocity=0, multi_chance=0, extra=0}
	lv=clampi(lv,0,MAX_LEVEL)
	if lv==0: return stats
	match pattern:
		"plain": stats.growth=5*lv
		"A1":
			stats.chain_chance=1000+100*lv
			stats.damage=1+lv
		"A3": stats.dots=3+2*lv
		"B2": stats.velocity=5+5*lv
		"B4":
			stats.multi_chance=100+25*lv
			stats.extra=1+lv
	return stats

static func description(pattern,lv):
	if lv==0: return "NO BONUS"
	var stats=effect(pattern,lv)
	match pattern:
		"plain": return str(1.0+stats.growth/100.0)+"X SIZE"
		"A1": return "%d%% CHANCE   %d DAMAGE"%[int(stats.chain_chance/100.0),stats.damage]
		"A3": return "+%d AIM DOTS"%stats.dots
		"B2": return "+%d%% SPEED"%stats.velocity
		"B4": return "%s%% CHANCE   +%d BALLS"%[str(stats.multi_chance/100.0),stats.extra]
	return ""
