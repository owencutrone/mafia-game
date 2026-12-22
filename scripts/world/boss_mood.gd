class_name BossMood
extends RefCounted
## Part 2: rival boss personalities (sliders 0-5) with a telegraphed weekly move, an underdog catch-up,
## and the seasonal demand curve. Pure rules; state in biz.boss = {gang: {intent, since}}.
## A boss picks next week's move now and you see it as a "mood line", so nothing is an unreadable ambush.

## patience, greed, pride, paranoia
const SLIDERS := {
	"kim": [5, 3, 3, 4], "hernandez": [1, 4, 5, 2], "ocampo": [2, 2, 1, 1], "santos": [4, 4, 2, 3],
	"dixon": [2, 3, 4, 5], "pastel": [3, 5, 3, 5], "jackson": [4, 2, 4, 2], "romano": [3, 3, 4, 3],
}
const MOVES := ["expand", "tax", "raid", "treaty", "hoard", "retaliate"]
const MOVE_TEXT := {
	"expand": "is eyeing more corners", "tax": "wants a toll from the small crews", "raid": "is sizing up your stash",
	"treaty": "is thinking about a handshake", "hoard": "is sitting on cash and saying nothing", "retaliate": "is nursing a grudge",
}
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
## good -> multiplier per season (Spring, Summer, Autumn, Winter)
const DEMAND := {
	"cigarettes": [1.0, 1.0, 1.0, 1.05], "fakes": [1.0, 1.1, 1.0, 1.15], "booze": [1.0, 1.15, 1.0, 1.1],
	"stereos": [1.0, 1.0, 1.05, 1.15], "powder": [1.0, 1.1, 1.0, 1.0], "weed": [1.1, 1.1, 1.0, 0.9],
	"guns": [1.0, 1.0, 1.1, 1.0], "pills": [1.0, 0.95, 1.05, 1.1],
}
const WEEKEND_BONUS := {"booze": 1.1, "powder": 1.1, "pills": 1.05}


static func season(day: int) -> int:
	return (day / 28) % 4


static func season_name(day: int) -> String:
	return SEASONS[season(day)]


## Used by Business.price. Day comes from biz.day (kept by Business.end_day).
static func demand(day: int, g: String) -> float:
	var m: float = DEMAND.get(g, [1.0, 1.0, 1.0, 1.0])[season(day)]
	if day % 7 >= 5:
		m *= WEEKEND_BONUS.get(g, 1.0)
	return m


static func forecast(day: int) -> String:
	var up: Array = []
	for g in DEMAND:
		if demand(day + 7, g) > demand(day, g) + 0.04:
			up.append(Business.GOODS[g].name.get_slice(" (", 0))
	return "%s now. %s" % [season_name(day), ("Next week looks better for: " + ", ".join(up)) if not up.is_empty() else "No big swings expected next week."]


static func state(b: Dictionary) -> Dictionary:
	if not b.has("boss"):
		b.boss = {}
	return b.boss


static func _weights(gang: String, feeling: int) -> Array:
	var s: Array = SLIDERS.get(gang, [3, 3, 3, 3])
	var hostile := feeling <= -30
	return [
		1.0 + s[1] * 0.5 + s[2] * 0.3,                       # expand
		0.5 + s[1] * 0.6,                                     # tax
		(0.3 + s[3] * 0.4 + (3 - s[0]) * 0.3) if hostile else 0.2,   # raid
		(0.5 + s[0] * 0.7) if feeling > -50 else 0.1,         # treaty
		0.5 + s[3] * 0.3,                                     # hoard
		(0.3 + s[2] * 0.6) if hostile else 0.1,               # retaliate
	]


static func mood_line(b: Dictionary, game: Node, gang: String) -> String:
	var it: String = str(state(b).get(gang, {}).get("intent", ""))
	if it == "":
		return "%s: quiet." % game.FACTIONS[gang].leader
	return "%s %s." % [game.FACTIONS[gang].leader, MOVE_TEXT[it]]


static func describe(gang: String) -> String:
	var s: Array = SLIDERS.get(gang, [3, 3, 3, 3])
	var out: Array = []
	out.append("patient" if s[0] >= 4 else ("hot-headed" if s[0] <= 2 else "even-tempered"))
	if s[1] >= 4: out.append("greedy")
	if s[2] >= 4: out.append("proud")
	if s[3] >= 4: out.append("paranoid")
	return ", ".join(out)


## Weekly: carry out last week's telegraphed move, pick the next, and help the weakest gang.
static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var st := state(b)
	var gs := RivalAI.gangs(game)
	for g in gs:
		var gname: String = game.FACTIONS[g].name
		var cur: String = str(st.get(g, {}).get("intent", ""))
		var feeling := Turf.feeling(b, g)
		match cur:
			"expand":
				RivalAI._set_power(b, g, RivalAI.power(b, g) + 4)
			"hoard":
				RivalAI._set_power(b, g, RivalAI.power(b, g) + 2)
			"treaty":
				Turf._change(b, g, 10)
				out.append("%s sends word: they'd rather be friends. Relations improve." % gname)
			"tax":
				if not Turf.yours(b).is_empty() and feeling < 40:
					var toll := 40 * Turf.yours(b).size()
					toll = mini(toll, game.money)
					if toll > 0:
						game._cash(-toll, "Toll to " + gname)
						out.append("%s's collector stopped by your corners and took a $%s toll." % [gname, Retro.fmt(int(toll))])
			"raid":
				if Business.stock(b) > 0 and not Turf.has_deal(b, game, g, "truce"):
					var lot: Dictionary = b.lots[rng.randi() % b.lots.size()]
					var n := mini(int(lot.qty), rng.randi_range(2, 4))
					lot.qty = int(lot.qty) - n
					b.lots = b.lots.filter(func(l): return int(l.qty) > 0)
					out.append("%s hit a stash of yours: %d boxes of %s gone. You were warned." % [gname, n, Business.GOODS[lot.good].name])
			"retaliate":
				Turf._change(b, g, -5)
				RivalAI._set_power(b, g, RivalAI.power(b, g) + 2)
				out.append("%s is still angry about what you did. Their men glare when you pass." % gname)
		# pick next week's move from personality weights
		var w := _weights(g, feeling)
		var total := 0.0
		for x in w:
			total += x
		var r := rng.randf() * total
		var pick := 0
		for i in w.size():
			r -= w[i]
			if r <= 0.0:
				pick = i
				break
		st[g] = {"intent": MOVES[pick], "since": game.day}
		if MOVES[pick] in ["raid", "retaliate"] and feeling <= -30:
			out.append("Word on the street: %s." % mood_line(b, game, g))
	# underdog catch-up: the weakest gang sometimes gets a lucky break
	var weakest := ""
	for g in gs:
		if weakest == "" or RivalAI.power(b, g) < RivalAI.power(b, weakest):
			weakest = g
	if weakest != "" and rng.randf() < 0.3:
		RivalAI._set_power(b, weakest, RivalAI.power(b, weakest) + 6)
		out.append("%s caught a lucky break: a shipment came in and a cousin joined up." % game.FACTIONS[weakest].name)
	return out
