class_name CountMoney
extends CountGame
## Santo Perro, mission 4: Dee's three bags. The bill-counting game with her words on it.


static func play_mission(parent: Node, _cfg: Dictionary) -> Dictionary:
	return await PokerEdie.run_game(parent, CountMoney.new(), "You walked away from the count. Dee noticed.")


func setup() -> void:
	super.setup()
	title = "Dee's three bags"
