extends RefCounted

const Local = preload("res://locale.gd")
const MAX_LEVEL = 20
const COST_PER_LEVEL = 100
const NAMES = {
	"plain":"GROWTH", "A1":"CHAIN DAMAGE", "A3":"EXTENDED AIM",
	"B2":"VELOCITY", "B4":"DUPLICATE"
}
const INFO = {
	"plain":["INCREASES BALL SIZE AND", "ITS COLLISION RADIUS"],
	"A1":["EACH HIT CAN ALSO DAMAGE", "THE NEAREST OTHER BLOCK"],
	"A3":["ADDS DOTS TO THE AIM GUIDE", "ALONG THE BOUNCE PATH"],
	"B2":["INCREASES BALL SPEED", "WITHOUT CHANGING DAMAGE"],
	"B4":["EVERY 2S EACH ORIGINAL BALL", "CAN SPAWN ONE RANDOM COPY"]
}

static func level(cfg,pattern):
	var value=cfg.skill_levels.get(pattern,0)
	return clampi(value,0,MAX_LEVEL) if value is int else 0

static func cost(current):
	return (current+1)*COST_PER_LEVEL if current>=0 and current<MAX_LEVEL else 0

# Probabilities are measured in hundredths of one percent.
static func effect(pattern,lv):
	var stats={growth=0, chain_chance=0, damage=0, dots=0, velocity=0, duplicate_chance=0}
	lv=clampi(lv,0,MAX_LEVEL)
	if lv==0: return stats
	match pattern:
		"plain": stats.growth=5*lv
		"A1":
			stats.chain_chance=1000+100*lv
			stats.damage=1+roundi(0.75*lv)
		"A3": stats.dots=3+2*lv
		"B2": stats.velocity=5+5*lv
		"B4":
			stats.duplicate_chance=50*lv
	return stats

static func description(pattern,lv,language="en"):
	if lv==0: return Local.text(language,"NO BONUS")
	var stats=effect(pattern,lv)
	match pattern:
		"plain": return Local.text(language,"%sX SIZE")%decimal(1.0+stats.growth/100.0,language)
		"A1": return Local.text(language,"%d%% CHANCE   %d DAMAGE")%[int(stats.chain_chance/100.0),stats.damage]
		"A3": return Local.text(language,"+%d AIM DOTS")%stats.dots
		"B2": return Local.text(language,"+%d%% SPEED")%stats.velocity
		"B4": return Local.text(language,"%s%% CHANCE   +1 BALL")%decimal(stats.duplicate_chance/100.0,language)
	return ""

static func decimal(number,language):
	if language=="tr" and number==int(number): return str(int(number))
	return str(number).replace(".",",") if language=="tr" else str(number)
