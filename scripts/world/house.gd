class_name House
extends RefCounted
## Part 2: Laws of the Family (house rules with a perk and a hidden cost), the Honour/Fear meters, and the
## weekly Meeting Agenda (3 items; an unanswered item gets worse). State in biz.house. Money is small-scale.

const LAWS := {
	"clean_streets": {"name": "No powder near schools", "perk": "Heat -2 a week, honour +2.", "cost": "Powder and pills sell 10% cheaper (your dealers grumble).", "honour": 2, "fear": 0, "heat": -2, "cash": 0},
	"zero_rats": {"name": "Zero tolerance for rats", "perk": "Fear +2 a week.", "cost": "Honour -1, and a crew man loses 2 loyalty (he's nervous).", "honour": -1, "fear": 2, "heat": 0, "cash": 0},
	"open_door": {"name": "Open door for the cops' friends", "perk": "Heat -3 a week.", "cost": "Honour -2, $40 a week in coffee and envelopes.", "honour": -2, "fear": 0, "heat": -3, "cash": -40},
	"crew_cut": {"name": "Crew keeps 30% of the take", "perk": "Everyone gains 2 loyalty a week.", "cost": "Costs 30% of the crew wage bill each week.", "honour": 1, "fear": 0, "heat": 0, "cash": 0},
	"family_first": {"name": "Family first: Sunday dinner is mandatory", "perk": "Honour +3 a week.", "cost": "$50 a week for the table, fear -1.", "honour": 3, "fear": -1, "heat": 0, "cash": -50},
}
const MAX_LAWS := 3
const AGENDA := [
	{"id": "grievance", "title": "A crew man wants a raise", "opts": [["Give him $60", 60, "loyal"], ["Tell him to earn it", 0, "angry"], ["Share a drink and talk", 15, "ok"]]},
	{"id": "rival_offer", "title": "A rival's man wants a quiet word", "opts": [["Pay $80 for goodwill", 80, "friend"], ["Say no", 0, "ok"], ["Send him home with a message", 0, "fear"]]},
	{"id": "supplier", "title": "Old Marco says prices are going up", "opts": [["Accept it, shake hands", 0, "ok"], ["Push back: honour on the line", 0, "honour"], ["Lean on him: let him feel it", 0, "fear"]]},
	{"id": "widow", "title": "A widow asks the family for help", "opts": [["Give $50", 50, "honour"], ["Politely decline", 0, "ok"], ["Have her son work off it", 0, "ok"]]},
]


static func st(b: Dictionary) -> Dictionary:
	if not b.has("house"):
		b.house = {"laws": [], "honour": 50, "fear": 30, "agenda": [], "missed": 0}
	return b.house


static func has_law(b: Dictionary, id: String) -> bool:
	return id in st(b).laws


static func toggle(b: Dictionary, id: String) -> String:
	var s := st(b)
	if id in s.laws:
		s.laws.erase(id)
		s.honour = int(s.honour) - 2
		return "You repeal \"%s\". Some people notice you changed your mind." % LAWS[id].name
	if s.laws.size() >= MAX_LAWS:
		return "A family can only keep %d laws at once. Repeal one first." % MAX_LAWS
	s.laws.append(id)
	return "New law: %s. Perk: %s Cost: %s" % [LAWS[id].name, LAWS[id].perk, LAWS[id].cost]


## Fear makes the shops pay, honour makes friends. Used by Shakedown and Business.
static func shop_mult(b: Dictionary) -> float:
	return 1.0 + (int(st(b).fear) - 50) / 250.0


static func price_mult(b: Dictionary, g: String) -> float:
	return 0.9 if has_law(b, "clean_streets") and g in ["powder", "pills"] else 1.0


static func standing(b: Dictionary) -> String:
	var s := st(b)
	return "Honour %d (%s) · Fear %d (%s)" % [int(s.honour), "respected" if int(s.honour) >= 70 else ("doubted" if int(s.honour) <= 30 else "known"),
		int(s.fear), "dreaded" if int(s.fear) >= 70 else ("soft" if int(s.fear) <= 30 else "firm")]


static func _shift(b: Dictionary, what: String, n: int) -> void:
	var s := st(b)
	s[what] = clampi(int(s[what]) + n, 0, 100)


static func answer(b: Dictionary, game: Node, idx: int, opt: int) -> String:
	var s := st(b)
	if idx < 0 or idx >= s.agenda.size() or s.agenda[idx].get("done", false):
		return ""
	var item: Dictionary = AGENDA[int(s.agenda[idx].k)]
	var o: Array = item.opts[opt]
	var cost: int = int(o[1])
	if cost > game.money:
		return "You can't cover $%s." % Retro.fmt(int(cost))
	if cost > 0:
		game._cash(-cost, item.title)
	s.agenda[idx].done = true
	match str(o[2]):
		"loyal":
			for id in game.crew.alive_ids() if game.crew != null else []:
				game.crew.members[id].loyalty = clampi(int(game.crew.members[id].loyalty) + 3, 0, 100)
			_shift(b, "honour", 2)
			return "The crew hears you take care of your own."
		"angry":
			if game.crew != null:
				for id in game.crew.alive_ids():
					game.crew.members[id].loyalty = clampi(int(game.crew.members[id].loyalty) - 3, 0, 100)
			_shift(b, "fear", 2)
			return "He nods and goes quiet. The crew noticed."
		"friend":
			var gs := RivalAI.gangs(game)
			if not gs.is_empty():
				Turf._change(b, gs[game.day % gs.size()], 8)
			return "Money talks politely. A rival thinks better of you."
		"honour":
			_shift(b, "honour", 3)
			return "You stand your ground like a gentleman."
		"fear":
			_shift(b, "fear", 3)
			_shift(b, "honour", -1)
			return "The message lands. He doesn't look you in the eye."
	return "Handled."


## Weekly: missed agenda items fester, laws pay and charge, then a fresh agenda is drawn.
static func open_items(b: Dictionary) -> int:
	var n := 0
	for a in st(b).agenda:
		if not a.get("done", false):
			n += 1
	return n


static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var s := st(b)
	var open := 0
	for a in s.agenda:
		if not a.get("done", false):
			open += 1
	if open > 0 and s.get("seen", false):
		s.missed = int(s.missed) + open
		_shift(b, "honour", -open)
		if game.crew != null:
			for id in game.crew.alive_ids():
				game.crew.members[id].loyalty = clampi(int(game.crew.members[id].loyalty) - open, 0, 100)
		out.append("%d agenda item%s went unanswered. People noticed you didn't show." % [open, "" if open == 1 else "s"])
	for id in s.laws:
		var l: Dictionary = LAWS[id]
		_shift(b, "honour", int(l.honour))
		_shift(b, "fear", int(l.fear))
		b.heat = maxf(0.0, float(b.heat) + float(l.heat))
		var cash: int = int(l.cash)
		if id == "crew_cut":
			cash = -roundi(0.3 * BizDepth.wages(game))
			if game.crew != null:
				for m in game.crew.alive_ids():
					game.crew.members[m].loyalty = clampi(int(game.crew.members[m].loyalty) + 2, 0, 100)
		if id == "zero_rats" and game.crew != null and not game.crew.alive_ids().is_empty():
			var m2: String = game.crew.alive_ids()[rng.randi() % game.crew.alive_ids().size()]
			game.crew.members[m2].loyalty = clampi(int(game.crew.members[m2].loyalty) - 2, 0, 100)
		if cash < 0 and game.money >= -cash:
			game._cash(cash, "Law: " + l.name)
	if int(s.honour) >= 70:
		for g in RivalAI.gangs(game):
			Turf._change(b, g, 1)
	s.agenda = []
	var pool := range(AGENDA.size())
	pool.shuffle()
	for i in 3:
		if i < pool.size():
			s.agenda.append({"k": pool[i], "done": false})
	out.append("Sit-down this week: %d things on the agenda (House tab)." % s.agenda.size())
	return out
