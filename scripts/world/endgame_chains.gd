class_name EndgameChains
extends RefCounted
## Two late-game story chains, played when you talk to a family member inside a building (never mid-move):
##  THE SKYLINE (facts.sky_step 0..5): follows the Santoro Tower build (tower.gd). Donna shows the lot, then the
##    sitdown on site, the night watch, and the roof at opening. Scenes sky_1..sky_5.
##  THE CANDIDATE (facts.cand_step 0..4): follows the mayoral campaign (politics.gd). Dwyer's pitch, the church rally,
##    the rival's ledger, then the swearing-in (win) or the returns (loss). Scenes pol_1..pol_3, pol_win, pol_lose.
## Text: content/story_scenes.json. Santoro hero only, with a business running.

static func active() -> bool:
	return Game.gang == "romano" and Game.facts.has("biz")


static func sky_step() -> int:
	return int(Game.facts.get("sky_step", 0))


static func cand_step() -> int:
	return int(Game.facts.get("cand_step", 0))


static func _b() -> Dictionary:
	return Game.facts.biz


## Which scene (if any) would play if you talked to this person now.
static func scene_for(id: String) -> String:
	if not active():
		return ""
	var b := _b()
	var stage: int = int(Tower.tw(b).stage)
	match sky_step():
		0:
			if id == "donna" and Tower.offered(b, Game):
				return "sky_1"
		1:
			if id == "donna" and stage >= 1:
				return "sky_2"
		2:
			if id == "sal" and stage >= 4:
				return "sky_3"
		3:
			if id == "tony" and stage >= 5:
				return "sky_4"
		4:
			if id == "lucia" and Tower.is_open(b):
				return "sky_5"
	var po := Politics.pol(b)
	match cand_step():
		0:
			if id == "donna" and Politics.offered(b, Game):
				return "pol_1"
		1:
			if id == "dom" and bool(po.active):
				return "pol_2"
		2:
			if id == "tony" and bool(po.active) and Politics.phase(Game) >= 2:
				return "pol_3"
	if id == "sal" and cand_step() >= 1 and int(po.wins) > int(Game.facts.get("cand_wins_seen", 0)):
		return "pol_win"
	if id == "donna" and cand_step() >= 1 and int(po.losses) > int(Game.facts.get("cand_losses_seen", 0)):
		return "pol_lose"
	return ""


static func wants(id: String) -> bool:
	var sid := scene_for(id)
	return sid != "" and not StoryScenes.seen(sid)


static func talk(node: Node, id: String) -> void:
	var sid := scene_for(id)
	if sid == "":
		return
	await StoryScenes.play(node, sid)
	var b := _b()
	var po := Politics.pol(b)
	var news := ""
	match sid:
		"sky_1":
			Game.facts["sky_step"] = 1
			news = "Buy the downtown lot: Business (B) > Fronts & Law > Skyscraper. It needs clean cash."
		"sky_2":
			Game.facts["sky_step"] = 2
			news = "File the permits, then raise the frame."
		"sky_3":
			Game.facts["sky_step"] = 3
			Game.respect += 1
		"sky_4":
			Game.facts["sky_step"] = 4
			Game.respect += 1
			news = "Finish a floor, then open the doors."
		"sky_5":
			Game.facts["sky_step"] = 5
			Game.respect += 4
			Tower.tw(b).prestige = minf(100.0, float(Tower.tw(b).prestige) + 15.0)
			Game.remember(Perro.t("The whole family stood on the roof of Santoro Tower."))
			news = Perro.t("Santoro Tower: the family is proud. Prestige +15.")
		"pol_1":
			Game.facts["cand_step"] = 1
			news = "Back a candidate: Business (B) > Fronts & Law > Politics."
		"pol_2":
			Game.facts["cand_step"] = 2
			_poll(po, 4.0, 0.0)
			news = "The church rally went well: your man's poll +4."
		"pol_3":
			Game.facts["cand_step"] = 3
			_poll(po, 0.0, 6.0)
			po.scandal = float(po.scandal) + 4.0
			news = "The rival's ledger photographed: rival poll -6."
		"pol_win":
			Game.facts["cand_step"] = 4
			Game.facts["cand_wins_seen"] = int(po.wins)
			Game.respect += 3
			news = "Your mayor is sworn in. Favors are open in Politics."
		"pol_lose":
			Game.facts["cand_losses_seen"] = int(po.losses)
			news = "Election lost. The new mayor's cops will lean on you. Try again next cycle."
	if news != "" and "hud" in node and node.hud != null:
		node.hud.show_news(news)
	Game.changed.emit()


static func _poll(po: Dictionary, mine: float, theirs: float) -> void:
	if not bool(po.active):
		return
	var me: int = int(po.patron)
	var polls: Array = po.polls
	polls[me] = clampf(float(polls[me]) + mine, 0.0, 100.0)
	polls[1 - me] = clampf(float(polls[1 - me]) - theirs, 0.0, 100.0)
	po.polls = polls
