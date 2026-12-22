class_name RaceGame
extends MiniGame
## Back-alley street race. A / D (or arrows) change lanes; hitting a car costs you a second. First across the line wins.

const LANES := 3
const GOAL := 100.0
var lane := 1
var dist := 0.0
var rivals := [0.0, 0.0]
var rv_speed := [4.6, 4.1]
var stun := 0.0
var cars: Array = [] # {lane, y} y = distance ahead
var rng := RandomNumberGenerator.new()
var hits := 0


func setup() -> void:
	title = "Street race"
	hint = "A / D to change lanes. Dodge the traffic. First over the line takes the pot."
	rng.randomize()


func begin() -> void:
	var y := 14.0
	while y < GOAL - 5.0:
		cars.append({"lane": rng.randi_range(0, LANES - 1), "y": y})
		y += rng.randf_range(5.0, 9.0)


func step(d: float) -> void:
	stun = maxf(0.0, stun - d)
	var spd := 5.2 * (0.35 if stun > 0.0 else 1.0)
	dist += spd * d
	for i in 2:
		rivals[i] += (rv_speed[i] + sin(t * 1.3 + i) * 0.5) * d
	for c in cars:
		if c.lane == lane and absf(float(c.y) - dist) < 1.4 and stun <= 0.0:
			stun = 0.9
			hits += 1
	if dist >= GOAL:
		var ahead := 0
		for i in 2:
			if rivals[i] >= GOAL - 0.5:
				ahead += 1
		finish([1.0, 0.65, 0.35][ahead], ["First across. Pot's yours.", "Second. Close.", "Third. Everybody saw."][ahead])
	elif t > 40.0:
		finish(0.2, "You wrecked it. Rivals are long gone.")


func key(k: int) -> void:
	if k == KEY_A or k == KEY_LEFT:
		lane = maxi(lane - 1, 0)
	elif k == KEY_D or k == KEY_RIGHT:
		lane = mini(lane + 1, LANES - 1)


func paint(r: Rect2) -> void:
	var road := Rect2(r.position + Vector2(r.size.x / 2.0 - 180, 70), Vector2(360, 430))
	draw_rect(road, Color("2a2a30"))
	for i in range(1, LANES):
		for j in 8:
			var yy := road.position.y + fposmod(j * 60.0 + dist * 28.0, 480.0) - 30.0
			if yy > road.position.y and yy < road.end.y - 24:
				draw_rect(Rect2(road.position.x + i * 120 - 2, yy, 4, 28), Color(1, 1, 1, 0.5))
	for c in cars:
		var yy := road.end.y - 80 - (float(c.y) - dist) * 28.0
		if yy > road.position.y - 40 and yy < road.end.y:
			draw_rect(Rect2(road.position.x + c.lane * 120 + 30, yy, 60, 90 * 0.7), Color("3a6a8a"))
	draw_rect(Rect2(road.position.x + lane * 120 + 30, road.end.y - 80, 60, 63), Retro.HOT if stun <= 0.0 else Color("777"))
	for i in 2:
		txt("Rival %d  %d%%" % [i + 1, mini(roundi(rivals[i]), 100)], r.position + Vector2(30, 120 + i * 32), 18, Retro.DIM)
	txt("You  %d%%" % mini(roundi(dist), 100), r.position + Vector2(30, 200), 22, Retro.EDGE)
