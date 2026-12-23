class_name FirstWeek
extends RefCounted
## Guided first week of Part 2. Runs after the four-step first day (biz.guide >= 4), one short hint at a time:
## production, supplies, van, property (phone), store, heat, rivals. State: biz.week_seen = [visited tab ids], biz.resupplied.
## The hint also becomes the job text, so it shows in the HUD outside the business menu.

## [id, hint, tab to open (or "" when the step happens elsewhere)]
const STEPS := [
	["make", "Week 1 · Production: open Production and start your first line. Cooking beats buying.", "make"],
	["supply", "Week 1 · Supplies: lines run dry. Restock one (buy, credit from Marco, or steal).", "make"],
	["van", "Week 1 · Vans: buy a van in Deliveries. It moves boxes while you sleep.", "van"],
	["prop", "Week 1 · Properties: press P for your phone, open Homes and buy a place. It pays rent daily.", ""],
	["shop", "Week 1 · Stores: walk into a shop on the map and buy something.", ""],
	["heat", "Week 1 · Heat: open Heat & hideout. Heat builds with every sale. Know your cover.", "heat"],
	["rivals", "Week 1 · Rivals: open Turf & rivals. They are watching your corners.", "turf"],
	["hire", "Week 2 · Crew: open Hire. More hands mean more boxes sold a day, but wages come due every week.", "hire"],
	["front", "Week 2 · Fronts: open Fronts & Law. A front washes dirty cash and pays every day. Save up for a vending route.", "fronts"],
]


static func _flag(b: Dictionary, k: String) -> bool:
	return k in b.get("week_seen", [])


static func see(b: Dictionary, tab: String) -> void:
	if not b.has("week_seen"):
		b.week_seen = []
	if not tab in b.week_seen:
		b.week_seen.append(tab)


static func done(b: Dictionary, game: Node, id: String) -> bool:
	match id:
		"make": return not Production.lines(b).is_empty()
		"supply": return bool(b.get("resupplied", false))
		"van": return bool(b.get("has_van", false))
		"prop": return not Property.owned(game).is_empty()
		"shop": return not Shops.state(game).owned.is_empty()
		"heat": return _flag(b, "heat")
		"rivals": return _flag(b, "turf")
		"hire": return _flag(b, "hire") or not BusinessPanel.tab_unlocked("hire", b, int(b.get("day", 0)))
		"front": return _flag(b, "fronts") or not BusinessPanel.tab_unlocked("fronts", b, int(b.get("day", 0)))
	return true


## Index of the first unfinished step, or STEPS.size() when the week is done. Only runs once the first day is over.
static func step(b: Dictionary, game: Node) -> int:
	if int(b.get("guide", 0)) < 4:
		return 0
	for i in STEPS.size():
		if not done(b, game, STEPS[i][0]):
			return i
	return STEPS.size()


static func hint(b: Dictionary, game: Node) -> String:
	if int(b.get("guide", 0)) < 4:
		return ""
	var i := step(b, game)
	return STEPS[i][1] if i < STEPS.size() else ""


## Keep the HUD job text in step with the guide. Call after anything changes.
static func sync(b: Dictionary, game: Node) -> void:
	if int(b.get("guide", 0)) < 4 or not game.job.get("title", "") == "Your own outfit":
		return
	var i := step(b, game)
	var t: String = STEPS[i][1] if i < STEPS.size() else "You're on your own now. Grow the outfit: more lines, more turf, a bigger name. (B = business, T = territory, P = phone.)"
	if game.job.get("text", "") != t:
		game.job.text = t
		if i == STEPS.size() and not b.get("week_done", false):
			b.week_done = true
			game.news.emit("First week done. You know the whole machine now. Nobody gives orders anymore.")
