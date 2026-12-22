class_name SideRace
extends RaceGame
## Santo Perro side mission "Dice's Ride": the Strip race in the Boat. Win = first over the line.


static func play_mission(parent: Node, _cfg: Dictionary) -> Dictionary:
	return await PokerEdie.run_game(parent, SideRace.new(), "You limped home in second. The Boat is fine. Dice is fine.")


func setup() -> void:
	super.setup()
	title = "The Strip, midnight"
	stake = "One lap. First over the line takes the pot."
