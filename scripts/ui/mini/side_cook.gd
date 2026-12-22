class_name SideCook
extends BalanceGame
## Santo Perro side mission "Soup's Oxtail": keep the pot in the green while Big Soup watches.


static func play_mission(parent: Node, _cfg: Dictionary) -> Dictionary:
	var r: Dictionary = await PokerEdie.run_game(parent, SideCook.new(), "You stepped away from the pot. Big Soup says nothing, loudly.")
	r["ok"] = true # a scorched pot never ends the story; it only changes what Soup says
	return r


func setup() -> void:
	mode = "cook"
	super.setup()
	title = "Big Soup's oxtail"
	stake = "Four hours, compressed. Salt later."
	hint = "HOLD SPACE to raise the flame, release to lower it. Keep the pot in the green."
