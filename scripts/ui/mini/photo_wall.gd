class_name PhotoWall
extends MiniGame
## Santo Perro, mission 11: the wall of frames at La Carpa. Pick a frame to look at it closely; one of them is not about cars.
## Finding it is the Clipping proof. Missing it carries the story on (there is a second chance at Casa Calderon).

const COLS := 5
const CLIP := 7
const FRAMES := [
	["Employee of the month, May", "It's Tito.", "d8a24a"],
	["Employee of the month, June", "Also Tito.", "c98a3a"],
	["First dollar, 1984", "It's been washed.", "7aa86a"],
	["El Faro Little League", "La Carpa 3, Nobody Else 1.", "4a8ac0"],
	["The new brushes", "Somebody was very proud of the new brushes.", "c0504a"],
	["A lowrider with a ribbon", "Second place. Tito wrote \"ROBBED\" on the back.", "7a4a9a"],
	["Grand opening", "A big man with a kind face is cutting a ribbon with a machete.", "d07a4a"],
	["", "", "b8b4a8"],
	["A very clean truck", "Just the truck. No people. It is very clean.", "5a9a9a"],
	["Christmas party", "El Gordo is Santa. Nobody else could have been Santa.", "a83a3a"],
]

var looks := 4
var sel := 0
var caption := ""
var seen: Array = []


static func play_mission(parent: Node, cfg: Dictionary) -> Dictionary:
	var g := PhotoWall.new()
	g.looks = int(cfg.get("looks", 4))
	return await PokerEdie.run_game(parent, g, "You looked at the floor instead.")


func setup() -> void:
	title = "The wall at La Carpa"
	hint = "Point at a frame (or use the arrow keys) and click to look closer."


func frame_rect(i: int) -> Rect2:
	var r := box()
	return Rect2(r.position + Vector2(38 + (i % COLS) * 160, 86 + (i / COLS) * 156), Vector2(144, 126))


func step(_d: float) -> void:
	var m := get_local_mouse_position()
	if Input.get_last_mouse_velocity() != Vector2.ZERO:
		for i in FRAMES.size():
			if frame_rect(i).has_point(m):
				sel = i


func key(k: int) -> void:
	match k:
		KEY_LEFT, KEY_A: sel = posmod(sel - 1, FRAMES.size())
		KEY_RIGHT, KEY_D: sel = posmod(sel + 1, FRAMES.size())
		KEY_UP, KEY_W, KEY_DOWN, KEY_S: sel = posmod(sel + COLS, FRAMES.size())
		KEY_SPACE, KEY_E, KEY_ENTER, KEY_KP_ENTER: look(sel)


func look(i: int) -> void:
	if i in seen:
		return
	if i == CLIP:
		finish(1.0, "This one isn't about cars.")
		return
	seen.append(i)
	caption = "%s. %s" % [FRAMES[i][0], FRAMES[i][1]]
	if seen.size() >= looks:
		finish(0.2, "\"Mr. Price. She will see you now.\"")


func paint(r: Rect2) -> void:
	for i in FRAMES.size():
		var f := frame_rect(i)
		draw_rect(f, Color("3a2a1c"))
		draw_rect(f, Retro.EDGE if i == sel else Color("6a5038"), false, 4.0 if i == sel else 2.0)
		var p := f.grow(-10.0)
		if i == CLIP:
			_clipping(p)
		else:
			_photo(p, Color(FRAMES[i][2]), i)
		if i in seen:
			draw_rect(f, Color(0, 0, 0, 0.45))
	mid(caption, r.position.y + 428, 20)
	mid("Tito is looking at his watch. %d more." % (looks - seen.size()), r.position.y + 470, 16, Retro.DIM)


func _photo(p: Rect2, c: Color, i: int) -> void:
	draw_rect(p, c.lightened(0.45))
	draw_rect(Rect2(p.position + Vector2(0, p.size.y * 0.68), Vector2(p.size.x, p.size.y * 0.32)), c.darkened(0.35))
	var a := p.position + Vector2(p.size.x * 0.5, p.size.y * 0.62)
	if i in [4, 5, 8]: # a car or a truck
		draw_rect(Rect2(a + Vector2(-42, -14), Vector2(84, 22)), c)
		draw_rect(Rect2(a + Vector2(-22, -30), Vector2(46, 18)), c.darkened(0.2))
		for x in [-26.0, 26.0]:
			draw_circle(a + Vector2(x, 10), 8.0, Color("1c1814"))
	elif i == 2: # a dollar
		draw_rect(Rect2(a + Vector2(-40, -26), Vector2(80, 36)), Color("a8c49a"))
		draw_circle(a + Vector2(0, -8), 11.0, Color("6a8a5e"))
	else: # people
		var n := 1 if i < 2 else 4
		for k in n:
			var x := (k - (n - 1) / 2.0) * 26.0
			draw_rect(Rect2(a + Vector2(x - 9, -12), Vector2(18, 36)), c.darkened(0.1 * k))
			draw_circle(a + Vector2(x, -20), 8.0, Color("8a5a3a"))


## Newsprint: no colour, a headline, a crowd looking one way and a pale suit at the edge.
func _clipping(p: Rect2) -> void:
	draw_rect(p, Color("cfc8b4"))
	for y in 2:
		draw_rect(Rect2(p.position + Vector2(8, 7 + y * 9), Vector2(p.size.x - 16 - y * 34, 5)), Color("2a2620"))
	var ph := Rect2(p.position + Vector2(8, 28), Vector2(p.size.x - 16, p.size.y - 46))
	draw_rect(ph, Color("8e897c"))
	for k in 4:
		draw_rect(Rect2(ph.position + Vector2(8 + k * 17, 20), Vector2(11, 40)), Color("4a463e"))
		draw_circle(ph.position + Vector2(13 + k * 17, 16), 5.0, Color("5e594e"))
	draw_rect(Rect2(ph.end - Vector2(14, 40), Vector2(14, 40)), Color("f2efe6"))
	draw_circle(ph.end - Vector2(6, 45), 5.0, Color("c8c0ae"))
	for y in 2:
		draw_rect(Rect2(p.position + Vector2(8, p.size.y - 13 + y * 6), Vector2(p.size.x - 16, 2)), Color("6a6456"))
