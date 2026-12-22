class_name StadiumJob
extends RefCounted
## Cousin Dario "Dibs" Santoro, pro winger for the Harbor Gulls at Eastside Stadium. A four-scene errand
## (content/story_scenes.json stad_1..4): meet Dario, fetch Nonna's cannoli, rescue him at halftime, watch him score.
## State: facts.stadium_step 0..4. Scenes only play when you talk to someone inside a building, never mid-move.
## Santoro hero only, from chapter 2 on.

const PAY := 4000
const LINES := ["Dibs here. Left foot, right heart. Three goals this week and a very clean tin.",
	"Frankie asked to be the Gull again. The Gull has not been the same.",
	"Nails sent a fruit basket. It was just cough drops.",
	"Angie hugged the goalpost. The goalpost is fine. Mostly.",
	"Nonna sent a tin to the whole bench. We are 'too skinny,' she says."]


static func step() -> int:
	return int(Game.facts.get("stadium_step", 0))


static func active() -> bool:
	return Game.gang == "romano" and Game.story >= 2


## Does this person's talk start or continue the mission right now?
static func wants(id: String) -> bool:
	if not active():
		return false
	return id == "dario" or (id == "lucia" and step() == 1)


static func talk(node: Node, id: String) -> void:
	if id == "lucia":
		await StoryScenes.play(node, "stad_2")
		Game.facts["stadium_step"] = 2
		_news(node, "Nonna packed a tin of cannoli for Dario. Don't eat them.")
		return
	match step():
		0:
			await StoryScenes.play(node, "stad_1")
			Game.facts["stadium_step"] = 1
			_news(node, "Get Nonna Lucia's cannoli for Dario, then bring them back.")
		1:
			await Cutscene.play(node, [{"say": "dario", "name": "DARIO", "text": "Nonna's cannoli, Rocco. Left foot. Please. I can already smell the hearse."}])
		2:
			await StoryScenes.play(node, "stad_3")
			await StoryScenes.play(node, "stad_4")
			Game.facts["stadium_step"] = 4
			Game._cash(PAY, "Dario's winner's bonus")
			Game._rel("dario", 8)
			Game.remember("Dario scored at Eastside Stadium. Season tickets, third row.")
			_news(node, "Dario scored! $%s winner's bonus and season tickets." % Retro.fmt(int(PAY)))
		_:
			await Cutscene.play(node, [{"say": "dario", "name": "DARIO", "text": LINES[randi() % LINES.size()]}])
	Game.changed.emit()


static func _news(node: Node, msg: String) -> void:
	if "hud" in node and node.hud != null:
		node.hud.show_news(msg)
