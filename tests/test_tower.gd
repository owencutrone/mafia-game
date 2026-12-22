extends Node
## Santoro Tower: lot -> permit -> frame -> floors -> open, with daily/weekly upkeep afterwards.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)
func days(b: Dictionary, n: int, rng: RandomNumberGenerator) -> void:
	for i in n:
		Game.day += 1
		Tower.end_day(b, Game, rng)
		if Game.day % 7 == 0:
			Tower.week(b, Game)
func _ready() -> void:
	await get_tree().process_frame
	Game.dev_skip_to_business()
	var b: Dictionary = Game.facts.biz
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	check(Tower.buy_lot(b, Game) != "" and int(Tower.tw(b).stage) == 0, "lot refused before the gate")
	Game.money = 5000000
	for i in 3:
		Fronts.st(b).props.append({"name": "Test %d" % i, "d": "A", "paid": 100000, "value": 100000, "reno": 0, "rented": false})
	check(Tower.offered(b, Game), "offered with money and 3 buildings")
	Tower.buy_lot(b, Game)
	check(int(Tower.tw(b).stage) == 1, "lot bought")
	Tower.start_permit(b, Game)
	check(int(Tower.tw(b).stage) == 2, "permit started")
	days(b, 15, rng)
	check(int(Tower.tw(b).stage) == 3, "permit approved")
	Tower.start_frame(b, Game, rng)
	check(int(Tower.tw(b).stage) == 4, "frame started")
	days(b, 29, rng)
	check(int(Tower.tw(b).stage) == 5, "frame topped out")
	for k in ["law", "bank"]:
		Tower.add_floor(b, Game, k, rng)
		days(b, 8, rng)
	check(Tower.floors_built(b) == 2, "two floors built")
	Tower.open_doors(b, Game)
	check(int(Tower.tw(b).stage) == 6, "opening scheduled")
	days(b, 8, rng)
	check(Tower.is_open(b), "tower open")
	var before: int = Game.money
	days(b, 30, rng)
	check(Game.money != before, "weeks pay rent/upkeep")
	check(Tower.wash_cap(b) > 0, "wash capacity once open")
	print("PASS tower" if fails == 0 else "FAILED tower: %d" % fails)
	get_tree().quit()
