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


## Headless runs (CI, bots) that reach a mission fight, heist or chase on screen cannot play it: the step wins itself,
## unless the cfg says "play": true. Scenes that a test fills with its own cfg are never auto-won.
static var _lost: Array = []

static func auto_win(tree: SceneTree, from_runner: bool, cfg: Dictionary) -> bool:
	if not from_runner or DisplayServer.get_name() != "headless" or cfg.get("play", false):
		return false
	var key := "%s/%s" % [Missions.st().mission, str(Missions.st().step)]
	if OS.get_environment("BOT_LOSE_FIRST") == "1" and not key in _lost: # bots: lose each fight once to test the retry card
		_lost.append(key)
		finish.call_deferred(tree, false, "You went down.", {"auto": true})
		return true
	finish.call_deferred(tree, true, "", {"auto": true})
	return true
