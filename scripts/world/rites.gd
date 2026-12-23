class_name Rites
extends RefCounted
## Things you do with furniture in the new rooms: the apartment bed and safe, funerals for
## the dead (church or funeral home), and the police front desk. State: facts.safe (cash in
## the safe, raids can't touch it), facts.buried [ids], facts.fallen [{id, name, day, kind}].

const SIMPLE := 2000
const PROPER := 10000


## Furniture kind -> the room actions it offers: [[label, action id]].
static func actions(kind: String, location: String, game: Node) -> Array:
	var out: Array = []
	match kind:
		"bed":
			out.append(["Sleep until morning", "sleep"])
		"safe":
			out.append(["Stash $1000 in the safe (holding $%s)" % Retro.fmt(int(game.facts.get("safe", 0))), "stash"])
			out.append(["Stash half your cash", "stash_half"])
			if int(game.facts.get("safe", 0)) > 0:
				out.append(["Take it all out", "take"])
		"coffin", "altar":
			for id in unburied(game):
				var n: String = game.person_name(id)
				out.append(["Simple service for %s ($%s)" % [n, Retro.fmt(int(SIMPLE))], "simple:" + id])
				out.append(["Proper send-off for %s ($%s)" % [n, Retro.fmt(int(PROPER))], "proper:" + id])
			if out.is_empty():
				out.append(["Light a candle", "candle"])
		"counter":
			if location != "police_station":
				return out
			out.append(["Ask the desk sergeant about you", "ask"])
			if game.facts.has("biz") and HeatCase.stage(game.facts.biz) > 0:
				out.append([Perro.t("Leave an envelope for Detective Brennan"), "envelope"])
	return out


## The dead you knew who haven't had a funeral yet.
static func unburied(game: Node) -> Array:
	var buried: Array = game.facts.get("buried", [])
	var out: Array = []
	for id in game.people:
		var p: Dictionary = game.people[id]
		if not p.alive and p.get("met", false) and not id in buried:
			out.append(id)
	if game.crew != null:
		for id in game.crew.members:
			if not game.crew.members[id].alive and not id in buried and not id in out:
				out.append(id)
	return out


static func do(action: String, game: Node) -> String:
	var f: Dictionary = game.facts
	match action:
		"stash", "stash_half":
			var amt: int = mini(1000, game.money) if action == "stash" else game.money / 2
			if amt <= 0:
				return "Your pockets are empty."
			game._cash(-amt, "Into the safe")
			f.safe = int(f.get("safe", 0)) + amt
			return "$%s into the safe. It holds $%s now." % [Retro.fmt(int(amt)), Retro.fmt(int(f.safe))]
		"take":
			var s: int = int(f.get("safe", 0))
			f.safe = 0
			game._cash(s, "Out of the safe")
			return "You take $%s out of the safe." % Retro.fmt(int(s))
		"candle":
			return "You light a candle. The flame doesn't move. Neither do you, for a while."
		"ask":
			if not f.has("biz"):
				return "The sergeant looks you over. \"Never heard of you.\" For now, that's good news."
			var st: String = HeatCase.stage_name(f.biz)
			return Perro.t("The sergeant doesn't look up. \"Brennan's file on you? %s.\"") % st
		"envelope":
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			return HeatCase.pay_off(f.biz, game, rng)
	if action.begins_with("simple:") or action.begins_with("proper:"):
		var parts := action.split(":")
		return funeral(game, parts[1], parts[0] == "proper")
	return ""


static func funeral(game: Node, id: String, proper: bool) -> String:
	var cost: int = PROPER if proper else SIMPLE
	var payer_is_boss: bool = not game.owns_gang
	if not payer_is_boss and game.money < cost:
		return "A funeral costs $%s. You don't have it." % Retro.fmt(int(cost))
	if not payer_is_boss:
		game._cash(-cost, "Funeral for " + game.person_name(id))
	var f: Dictionary = game.facts
	if not f.has("buried"):
		f.buried = []
	f.buried.append(id)
	if not f.has("fallen"):
		f.fallen = []
	f.fallen.append({"id": id, "name": game.person_name(id), "day": game.day, "kind": "proper" if proper else "simple"})
	var n: String = game.person_name(id)
	var line := ""
	if f.has("letter_" + id):
		line = {"truth": " The family sits in the front row. They know the truth, and they came anyway.",
			"lie": " The family thanks you for the kind letter. You can't look at them.",
			"pay": " The family squeezes your hand. The money helped. It didn't help enough."}.get(str(f["letter_" + id]), "")
	if proper:
		game.respect += 5
		if game.crew != null:
			for m in game.crew.members:
				if game.crew.members[m].alive:
					game.crew.members[m]["grief_until_day"] = game.day - 1 # the send-off lets them move on
		game.remember("Gave %s a proper send-off." % n)
		return "Flowers, a full church, a long black car. The crew stands a little straighter. (+5 respect)%s%s" % [line, " The boss paid." if payer_is_boss else ""]
	game.remember("Buried %s." % n)
	return "A short service, a few words, cheap flowers. It's done.%s%s" % [line, " The boss paid." if payer_is_boss else ""]
