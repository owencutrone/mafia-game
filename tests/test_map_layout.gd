extends Node
## The big map: every place is reachable by road, the edge is forest, banks sit downtown, nothing suburban is a club.
## Run as a Driver autoload like test_traffic.gd.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var city := City.new()
	var home: Vector2i = city.places.home.door
	for id in city.places:
		check(not city.road_path(home, city.places[id].door).is_empty(), "%s reachable by road" % id)
		check(city.is_road(city.places[id].door), "%s door is a road" % id)
	for id in City.STREET_PEOPLE:
		check(city.is_road(City.STREET_PEOPLE[id]), "street person %s on a road" % id)
	for x in City.W:
		check(city.tiles[0][x] == City.FOREST, "top edge is forest at %d" % x)
	check(city.gates.size() > 5, "roads end at gates")
	for id in ["bank_mercantile", "bank_trust", "bank_savings", "exchange"]:
		check(city.district_at(city.places[id].rect.position).name == "Downtown", id + " is downtown")
	for id in ["club", "club_brighton", "velvet_room"]:
		check(city.district_at(city.places[id].rect.position).name in ["Uptown", "Brighton Row", "Midtown", "Downtown", "Chinatown"], id + " is in a nightlife district")
	for id in ["manor_whitfield", "manor_carrington", "manor_vandermeer", "country_club"]:
		check(city.places.has(id) and city.district_at(city.places[id].rect.get_center()).name == "Crestwood Estates", id + " in Crestwood " + str(city.places.get(id, {}).get("rect")) + city.district_at(city.places[id].rect.get_center()).name)
	for id in ["mall", "sub_diner", "chapel"]:
		check(city.places.has(id) and city.district_at(city.places[id].rect.get_center()).name == "Suburbs", id + " in the suburbs")
	check(City.new().places.manor_whitfield.rect == city.places.manor_whitfield.rect, "layout is deterministic")
	print("MAP LAYOUT TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
