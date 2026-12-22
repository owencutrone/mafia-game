extends Node
## Shops, car take-back, phone cars, properties. Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	# every store room exists, has a register and a place on the map
	var city := City.new()
	for sid in Shops.STORES:
		var found := false
		for rid in Interiors.ROOMS:
			var r: Dictionary = Interiors.ROOMS[rid]
			if r.get("shop", "") == sid:
				found = true
				check(city.places.has(r.place), "place for " + rid)
				check(r.furniture.any(func(f): return f[1] == "register"), "register in " + rid)
		check(found, "room for store " + sid)
	check(Interiors.ROOMS.apartment.size.x * Interiors.ROOMS.apartment.size.y < 14 * 9, "apartment is smaller")
	check(Interiors.ROOMS.apartment.furniture.any(func(f): return f[1] == "safe"), "safe kept")
	# tailor
	Game.money = 100
	check(Shops.buy(Game, "tailor", "suit_navy").contains("short"), "too poor for suit")
	Game.money = 10000
	Shops.buy(Game, "tailor", "suit_navy")
	check(Game.money == 8700 and Shops.state(Game).outfit == "1d2f5a", "bought and wearing suit")
	check(PixelPerson.look_for("player").suit == Color("1d2f5a"), "player look changes")
	Shops.buy(Game, "tailor", "suit_charcoal")
	check(Shops.buy(Game, "tailor", "suit_navy").contains("change") and Game.money == 7800, "re-wear is free")
	# barber and gifts
	Shops.buy(Game, "barber", "hair_bald")
	check(PixelPerson.look_for("player").style == "bald", "bald")
	var rel0: int = Game.people.sal.rel
	Shops.buy(Game, "deli", "wine")
	check(Game.people.sal.rel > rel0, "gift helps")
	check(Shops.buy(Game, "deli", "cigars").contains("already"), "one gift a day")
	# arms hooks
	check(Shops.buy(Game, "arms", "vest").contains("Frankie"), "no gun, no gun shop")
	Game.facts.first_gun = true
	check(Shops.heist_hp(Game) == 3 and Shops.aim_spread(Game) == 1.5, "no gear yet: the Hand-Me-Down is loose")
	Shops.buy(Game, "arms", "vest")
	Shops.buy(Game, "arms", "sights")
	check(Shops.heist_hp(Game) == 4 and Shops.aim_spread(Game) < 1.0, "gear counts")
	Game.money += 2200
	Shops.buy(Game, "arms", "tidy")
	check(GunRange.upgraded(Game) and Shops.aim_spread(Game) == 0.5, "Tidy .38 makes the pistol true")
	# furniture shows up in the apartment
	Shops.buy(Game, "furniture", "f_tv")
	check(Shops.apartment_extras(Game).size() == 1, "tv in apartment")
	# car comes back after chapter one
	Game.vehicle = "pizza_car"
	Game._set_chapter(2)
	check(Game.vehicle == "", "lent car taken back")
	Game.money = 1000
	check(Cars.buy_remote(Game, "clunker").contains("delivery"), "phone price includes delivery")
	Game.money = 4000
	Cars.buy_remote(Game, "clunker")
	check(Game.vehicle == "clunker" and Game.money == 1100, "bought clunker by phone for 250+40")
	# properties
	Game.money = 500000
	Property.buy(Game, "bakery")
	check(Game.money == 200000 and Property.daily_rent(Game) == 1750, "bakery bought")
	Game.sleep()
	check(Game.money == 201750, "rent paid in the morning")
	check(Game.save_game() and Game.load_game() and "bakery" in Property.owned(Game) and Shops.state(Game).outfit == "1d2f5a", "save/load")
	print("SHOPS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
