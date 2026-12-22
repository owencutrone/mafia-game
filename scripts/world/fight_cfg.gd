class_name FightCfg
extends RefCounted
## Santo Perro bridge for the action scenes (street_fight.gd, heist.gd, chase.gd). Reads the live mission step's cfg and reports
## the result, through the runner (scripts/world/missions.gd) when it exists. Safe to call when it does not: cfg() is {}.
const RUNNER := "res://scripts/world/missions.gd"
const MAX_ARMED := 16 ## most armed people any story action may hold at once


static func _runner() -> Script:
	return load(RUNNER) if ResourceLoader.exists(RUNNER) else null


## This scene's cfg, {} when it was not opened by a mission.
static func read() -> Dictionary:
	var r := _runner()
	return r.call("cfg") if r != null else {}


## Report the result and go back to where the player was. Without a runner (tests) it only returns false.
static func finish(tree: SceneTree, ok: bool, why := "", flags := {}) -> bool:
	var r := _runner()
	if r == null or read().is_empty():
		return false
	r.call("finish_action", ok, {"why": why, "flags": flags})
	r.call("leave", tree)
	return true
