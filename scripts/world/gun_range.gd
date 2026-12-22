class_name GunRange
extends RefCounted
## Rocco's first-gun side mission (story scene c3_gun_range): Uncle Frankie drives him to Sarge's range, four lanes teach
## the gunplay (aim, shoot, reload and jams, hit locations, cover), and Rocco leaves with the Hand-Me-Down.
## Rules only here (scoring, the pistol's stats); the lanes are drawn by scripts/ui/range_game.gd, words live in content/range.json.
## facts: first_gun (bool), range_score (int), range_grade, nicky_card (took Nicky's score card).

const MAG := 6
const RELOAD_TIME := 1.1
const CLEAR_TIME := 0.8
const SOLD_AS_NEW := "Hand-Me-Down" # the gift: weak, pulls left, jams. "Tidy .38" at Harbor Arms or the Services app fixes it.
## Silhouette zones, in a man-sized box centred at his feet (y up is negative): head circle, chest box, limbs.
const HEAD_C := Vector2(0, -78)
const HEAD_R := 17.0
const CHEST := Rect2(-24, -58, 48, 62)
const ARM_L := Rect2(-38, -56, 14, 52)
const ARM_R := Rect2(24, -56, 14, 52)
const LEGS := Rect2(-22, 4, 44, 62)


static func has_gun(game: Node) -> bool:
	return bool(game.facts.get("first_gun", false))


static func upgraded(game: Node) -> bool:
	return "tidy" in game.facts.get("shop", {}).get("owned", [])


## Aim-spread multiplier for shots in a firefight: the Hand-Me-Down is loose, a real pistol is the old baseline.
static func looseness(game: Node) -> float:
	return 1.0 if upgraded(game) else 1.5


static func has_revolver(game: Node) -> bool:
	return "revolver" in game.facts.get("shop", {}).get("owned", [])


## A revolver never jams (Arms "jam": 0.0); the Tidy .38 hardly does; the Hand-Me-Down does.
static func jam_chance(game: Node) -> float:
	if has_revolver(game):
		return 0.0
	return 0.02 if upgraded(game) else 0.09


## Where on a standing man a point lands: "head", "chest", "limb" or "" (a miss). p is relative to his feet.
static func zone(p: Vector2) -> String:
	if p.distance_to(HEAD_C) <= HEAD_R:
		return "head"
	if CHEST.has_point(p):
		return "chest"
	if ARM_L.has_point(p) or ARM_R.has_point(p) or LEGS.has_point(p):
		return "limb"
	return ""


static func points(z: String) -> int:
	return {"head": 10, "chest": 5, "limb": 2}.get(z, 0)


## How much a hit hurts a man with 2 hit points: a head shot ends it, a chest shot takes one, a limb only scratches.
static func damage(z: String) -> float:
	return {"head": 2.0, "chest": 1.0, "limb": 0.5}.get(z, 0.0)


## 0 Disaster, 1 Fine, 2 Sharp from the hit-location lane (max 80) plus the cover drill (kills of 4, hits taken).
static func grade(lane_score: int, kills: int, hurt: int) -> int:
	var t := lane_score + kills * 8 - hurt * 4
	return 2 if t >= 52 else (1 if t >= 24 else 0)


static func grade_name(g: int) -> String:
	return ["Disaster", "Fine", "Sharp"][clampi(g, 0, 2)]


static func data() -> Dictionary:
	return Game.content.get("range", {})


## The whole mission after the car ride: Sarge, four lanes, Frankie's talk, the gun. Headless runs skip the lanes.
static func run(parent: Node) -> void:
	var d := data()
	var vars := {"hero": "Rocco", "grade": ""}
	await Cutscene.play(parent, d.get("arrive", []), vars)
	var lane_score := 0
	var kills := 0
	var hurt := 0
	var live: bool = DisplayServer.get_name() != "headless"
	for i in 4:
		var st: Dictionary = d.stages[i]
		await Cutscene.play(parent, st.get("before", []), vars)
		if live:
			var r: Dictionary = await RangeGame.play(parent, st)
			if st.kind == "silhouette":
				lane_score = int(r.get("score", 0))
			elif st.kind == "cover":
				kills = int(r.get("kills", 0))
				hurt = int(r.get("hurt", 0))
		else:
			lane_score = 30
			kills = 2
		await Cutscene.play(parent, st.get("after", []), vars)
		if i == 1:
			await Cutscene.play(parent, d.get("mishap", []), vars)
	var g := grade(lane_score, kills, hurt)
	Game.facts["range_score"] = lane_score
	Game.facts["range_grade"] = grade_name(g)
	Game._rel("frankie", g + 1)
	Game._rel("sarge", g + 1)
	vars["grade"] = grade_name(g)
	await Cutscene.play(parent, d.get("grades", [[], [], []])[g], vars)
	await Cutscene.play(parent, d.get("lane_four", []), vars)
	await Cutscene.play(parent, d.get("frankie_talk", []), vars)
	await Cutscene.play(parent, d.get("gift", []), vars)
	Game.facts["first_gun"] = true
	Inventory.add(Game, "pistol") # the Hand-Me-Down lands in your pockets (inventory, I)
	Game.remember("Sarge's range: Frankie taught you to shoot (%s). You carry the Hand-Me-Down now. Decide slowly." % grade_name(g))
	Game.changed.emit()
	Game._check_chapter() # the boss's big offer was waiting on this
