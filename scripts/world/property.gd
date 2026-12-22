class_name Property
extends RefCounted
## Real estate you can buy from the phone (Homes app). Each place pays rent every morning.
## State: Game.facts.props = [ids]. Rents are tuned so the cheap ones pay back in about 12 weeks (balance report 3).

const PROPS := {
	"bakery": {"name": "Harbor Street Bakery", "price": 300000, "rent": 1750, "desc": "Small storefront. The tenant pays in bread, and also cash."},
	"laundromat": {"name": "Suds & Duds Laundromat", "price": 450000, "rent": 2650, "desc": "Quarters all day. Nobody asks about the back room."},
	"walkup": {"name": "Tenement walk-up, The Rough", "price": 700000, "rent": 4100, "desc": "Six flats, one working boiler. Tenants fear you slightly, which helps."},
	"bar": {"name": "The Blue Lantern, Brighton Row", "price": 900000, "rent": 5300, "desc": "A corner bar with a piano nobody plays. Cash business."},
	"penthouse": {"name": "Downtown penthouse", "price": 3000000, "rent": 17600, "desc": "Top floor. Wraparound view of everyone who owes you.", "respect": 5},
}


static func owned(game: Node) -> Array:
	if not game.facts.has("props"):
		game.facts.props = []
	return game.facts.props


static func buy(game: Node, id: String) -> String:
	var p: Dictionary = PROPS[id]
	if id in owned(game):
		return "You already own the %s." % str(p.name)
	if game.money < int(p.price):
		return "$%s. The agent says he'll hold it for you. He won't." % Retro.fmt(int(p.price))
	game._cash(-int(p.price), "Bought: " + str(p.name))
	owned(game).append(id)
	game.remember("Bought %s." % str(p.name))
	var msg := "Signed. You now own %s. Rent: $%s a day." % [str(p.name), Retro.fmt(int(p.rent))]
	if int(p.get("respect", 0)) > 0:
		game.respect += int(p.respect)
		msg += " (+%d respect)" % int(p.respect)
	game.changed.emit()
	return msg


static func daily_rent(game: Node) -> int:
	var total := 0
	for id in owned(game):
		total += int(PROPS[id].rent)
	return total


## Called from Game.sleep(): the morning rent line, or "".
static func morning(game: Node) -> String:
	var rent: int = daily_rent(game)
	if rent <= 0:
		return ""
	game._cash(rent, "Rent from your properties")
	return "Rent came in from your properties: $%s." % Retro.fmt(int(rent))
