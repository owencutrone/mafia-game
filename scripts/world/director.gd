class_name Director
extends RefCounted
## Storyteller: one weighted picker for city events (content/events.json) plus the cop pull-over card.
## It only QUEUES a card; city.gd opens it when you have stopped (can_interrupt), so nothing ever interrupts driving.
## After trouble it picks calm cards, after quiet days it picks trouble. Each card has a cooldown in days.
## State: Game.facts.director = {cd: {id: day}, quiet: days since a trouble card, queued: card dict or {}}.
## The card itself lives in Game.facts.event_card while the dialogue is open (resolved in Game._talk_stranger).

const CHANCE := 0.035 # per roll (one per block driven)
const COOLDOWN := 6
const COPS := {
	"pruitt": {"name": "Officer Pruitt", "likes": "donuts", "line": "Pruitt eyes the window. \"License. And is that a bakery smell?\""},
	"dalton": {"name": "Sergeant Dalton", "likes": "steak", "line": "Dalton doesn't look up from his notebook. \"Eaten yet today?\""},
	"kowal": {"name": "Officer Kowalczyk", "likes": "tickets", "line": "Kowalczyk taps the roof. \"Nice car. Harbor Sox are in town, you know.\""},
}
const GIFTS := {"donuts": "A dozen donuts", "steak": "A steak dinner voucher", "tickets": "Two Harbor Sox tickets"}
const GIFT_COST := 400


static func st(game: Node) -> Dictionary:
	if not game.facts.has("director"):
		game.facts.director = {"cd": {}, "quiet": 0, "queued": {}}
	return game.facts.director


static func queued(game: Node) -> bool:
	return not st(game).queued.is_empty()


static func cards(game: Node) -> Array:
	return game.content.get("events", {}).get("cards", [])


## One roll per block driven. Returns true when a card was queued.
static func roll(game: Node, district: String, rng: RandomNumberGenerator) -> bool:
	var s := st(game)
	if game.story < 2 or not s.queued.is_empty() or rng.randf() > CHANCE:
		return false
	var heat: float = float(game.facts.biz.heat) if game.facts.has("biz") else 0.0
	var want_calm := heat > 40.0 or int(s.quiet) < 0 # heat = drama: ease off
	var pool: Array = []
	var weights: Array = []
	for c in cards(game):
		if int(c.get("min_story", 0)) > game.story or game.day - int(s.cd.get(c.id, -99)) < COOLDOWN:
			continue
		var d: Array = c.get("districts", [])
		if not d.is_empty() and not district in d:
			continue
		var w := 1.0
		if (c.tone == "calm") == want_calm:
			w += 2.0
		if c.tone == "trouble":
			w += float(s.quiet) * 0.5 # quiet days build pressure for trouble
		pool.append(c)
		weights.append(w)
	if pool.is_empty():
		return false
	var total := 0.0
	for w in weights:
		total += float(w)
	var r := rng.randf() * total
	for i in pool.size():
		r -= float(weights[i])
		if r <= 0.0 or i == pool.size() - 1:
			s.queued = pool[i]
			return true
	return false


## Open the queued card (call only when can_interrupt()). Returns false if nothing is queued.
static func open_queued(game: Node) -> bool:
	var s := st(game)
	if s.queued.is_empty():
		return false
	var c: Dictionary = s.queued
	s.queued = {}
	s.cd[c.id] = game.day
	s.quiet = 0 if c.tone == "trouble" else int(s.quiet) + 1
	game.facts.event_card = c
	return true


## A cop spots you. Builds the pull-over card for a named cop, with the outcome of each choice decided now.
static func pullover(game: Node, rng: RandomNumberGenerator) -> bool:
	var heat: float = float(game.facts.biz.heat) if game.facts.has("biz") else 0.0
	if Payoffs.paid(game, "cops"):
		game.news.emit("A cruiser slows beside you, sees who it is, and drives on. The precinct is paid up.")
		return false
	var id: String = COPS.keys()[rng.randi() % COPS.size()]
	var cop: Dictionary = COPS[id]
	var fine := 300 + roundi(heat) * 10
	var choices: Array = []
	for g in GIFTS:
		var right: bool = g == cop.likes
		choices.append({"label": "%s ($%s)" % [GIFTS[g], Retro.fmt(int(GIFT_COST))], "cash": -GIFT_COST, "heat": -12 if right else 3,
			"text": "%s takes it like a man who has been waiting all week. \"Drive safe.\"" % cop.name if right
			else "%s looks at the gift like it insulted his mother. A long lecture about civic duty. Then a ticket." % cop.name})
	choices.append({"label": "Slip him cash ($%s)" % Retro.fmt(int(fine)), "cash": -fine, "heat": -6,
		"text": "The envelope disappears. \"I didn't see anything. Neither did my partner. He's not here. But still.\""})
	var talk_ok := rng.randf() < 0.45
	choices.append({"label": "Talk your way out", "cash": 0 if talk_ok else -fine, "heat": -2 if talk_ok else 4,
		"text": "You tell the one about your cousin the deacon. He laughs. Mostly." if talk_ok else "\"Cute.\" He writes the ticket in block letters. $%d." % fine})
	game.facts.event_card = {"id": "pullover", "title": cop.name, "text": cop.line + "\n\nHeat on you: %s." % ("high" if heat > 40 else "some" if heat > 15 else "light"),
		"tone": "trouble", "choices": choices, "rep": 0}
	return true


## Resolve choice i of the open card. Returns the result line. Applies cash, respect, heat and district rep.
static func resolve(game: Node, i: int) -> String:
	var c: Dictionary = game.facts.get("event_card", {})
	var ch: Array = c.get("choices", [])
	if c.is_empty() or i < 0 or i >= ch.size():
		return ""
	var o: Dictionary = ch[i]
	var cash := int(o.get("cash", 0))
	if cash < 0 and game.money < -cash:
		return "You pat your pockets. Nothing. This could have gone better."
	game.facts.erase("event_card")
	game._gain(cash, int(o.get("resp", 0)), str(c.title))
	if game.facts.has("biz") and o.has("heat"):
		game.facts.biz.heat = maxf(0.0, float(game.facts.biz.heat) + float(o.heat))
	for f in o.get("frep", {}): # how a gang feels about you (street vignettes)
		if game.reps.has(f):
			game._rep(f, int(o.frep[f]))
	var dk := str(game.facts.get("gig_dist", ""))
	if game.facts.has("biz") and (o.get("grab", false) or o.get("truce", false)): # gang turf wars (scripts/world/turf_life.gd)
		var b: Dictionary = game.facts.biz
		var rg := RandomNumberGenerator.new()
		rg.randomize()
		if o.get("grab", false):
			return TurfLife.grab(b, game, dk, rg)
		var own := str(Turf.owner(b, dk))
		if TurfLife.is_gang(own):
			return Turf.deal(b, game, own, "truce")
	if o.has("rep") and dk != "":
		var rn: String = Reputation.add(game, dk, int(o.rep))
		if rn != "":
			game.news.emit(rn)
	game.remember("On the street: %s." % str(c.title).to_lower())
	if o.has("job"): # a fare or a tail: city.gd starts it on the real map (scripts/world/fares.gd)
		game.facts["pending_job"] = str(o.job)
	if o.has("mini"): # a real mini-game: city.gd plays it as soon as the dialogue closes (SideGames.run)
		game.facts["pending_mini"] = str(o.mini)
	return str(o.text)
