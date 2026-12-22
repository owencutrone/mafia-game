class_name PokerEdie
extends MiniGame
## Mama Edie's kitchen table (Santo Perro, mission 1): three hands of five-card draw for pennies, against her and Tre.
## Hand ranking is scripts/world/poker.gd. She cheats: one of her throwaways becomes a queen every hand. You cannot really lose.

const HANDS := 3
const ANTE := 5 # cents
const CW := 96.0
const CH := 132.0
const EDIE_SAYS := ["You gonna play those or raise them?", "Mm-hm.", "Eat something, you think better.", "I'm just an old woman."]
const TRE_SAYS := ["Listen, listen, listen. I'm all in. How much is all in?", "I got a system.", "Is a six good?", "That's a passing hand!"]

var rng := RandomNumberGenerator.new()
var deck: Array = []
var hands := {"you": [], "edie": [], "tre": []}
var toss: Array = [] # indexes of your cards to change
var phase := "draw" # draw, show
var hand_no := 0
var cents := 40
var won := 0
var line := ""


static func play_mission(parent: Node, _cfg: Dictionary) -> Dictionary:
	return await run_game(parent, PokerEdie.new(), "You left the table.")


## Shows a mini-game over the current scene and turns its score into a mission result.
static func run_game(parent: Node, g: MiniGame, left: String) -> Dictionary:
	var layer := CanvasLayer.new()
	layer.layer = 40
	parent.add_child(layer)
	layer.add_child(g)
	var s: float = await g.done
	var why := g.result if s >= 0.0 else left
	layer.queue_free()
	return {"ok": s >= 0.5, "why": why, "score": s}


func setup() -> void:
	title = "Mama Edie's table"
	stake = "Penny stakes. Five-card draw."
	hint = "Click the cards you want to change (or press 1 to 5), then SPACE."
	rng.randomize()


func begin() -> void:
	_deal()


func _deal() -> void:
	hand_no += 1
	deck = range(52)
	for i in range(51, 0, -1): # shuffled with our own rng so tests can seed it
		var j := rng.randi_range(0, i)
		var c: int = deck[i]
		deck[i] = deck[j]
		deck[j] = c
	for who: String in hands:
		hands[who] = []
		for i in 5:
			hands[who].append(deck.pop_back())
	toss = []
	phase = "draw"
	cents -= ANTE
	line = "TRE: " + str(TRE_SAYS[rng.randi() % TRE_SAYS.size()])
	Audio.cards_shuffle()


## Keep pairs and better, throw the rest (at most three).
func _their_draw(who: String) -> void:
	var h: Array = hands[who]
	var loose: Array = range(5).filter(func(i): return h.filter(func(c): return int(c) % 13 == int(h[i]) % 13).size() == 1)
	loose.sort_custom(func(a, b): return int(h[a]) % 13 < int(h[b]) % 13)
	for i in loose.slice(0, 3):
		h[i] = deck.pop_back()
	if who == "edie":
		var queens: Array = deck.filter(func(c): return int(c) % 13 == 10)
		if not loose.is_empty() and not queens.is_empty(): # the visiting queen
			h[loose[0]] = queens[0]
			deck.erase(queens[0])


func _show() -> void:
	for i in toss:
		hands.you[i] = deck.pop_back()
	_their_draw("tre")
	_their_draw("edie")
	phase = "show"
	Audio.card_deal()
	var mine := Poker.score5(hands.you)
	if mine > Poker.score5(hands.edie) and mine > Poker.score5(hands.tre):
		won += 1
		cents += ANTE * 3
		line = "You win the pot. EDIE: Hm. Beginner's luck."
	elif Poker.score5(hands.edie) >= Poker.score5(hands.tre):
		line = "Mama Edie wins. EDIE: " + str(EDIE_SAYS[rng.randi() % EDIE_SAYS.size()])
	else:
		line = "Tre wins. TRE: I told you! I TOLD you I had a system!"


func key(k: int) -> void:
	if k >= KEY_1 and k <= KEY_5:
		_toggle(k - KEY_1)
	elif k == KEY_SPACE or k in ACT:
		if phase == "draw":
			for i in 5: # a click on a card arrives here as SPACE too
				if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _card_box(i).has_point(get_local_mouse_position()):
					_toggle(i)
					return
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _button().has_point(get_local_mouse_position()):
				_show()
		elif hand_no < HANDS:
			_deal()
		else:
			finish(1.0 if won > 0 else 0.6, "You won %d of %d. Pocket: %d cents." % [won, HANDS, cents])


func _toggle(i: int) -> void:
	if phase != "draw":
		return
	if i in toss:
		toss.erase(i)
	else:
		toss.append(i)
	Audio.card_deal()


func _card_box(i: int) -> Rect2:
	var r := box()
	return Rect2(r.position + Vector2(170 + i * (CW + 10), 330 - (18 if i in toss else 0)), Vector2(CW, CH))


func _button() -> Rect2:
	var r := box()
	return Rect2(r.position + Vector2(r.size.x / 2 - 130, 468), Vector2(260, 32))


func _card(at: Rect2, c: int, up: bool, size_px: int) -> void:
	draw_rect(at, Color("f6f1e4") if up else Color("8a3a2a"))
	draw_rect(at, Color("14100d"), false, 2.0)
	if not up:
		draw_rect(at.grow(-6), Color("e9c46a", 0.5), false, 2.0)
		return
	var suit := c / 13
	var col := Color("c8281f") if suit == 1 or suit == 2 else Color("14100d")
	txt(Poker.RANKS[c % 13].replace("T", "10") + ["♣", "♦", "♥", "♠"][suit], at.position + Vector2(0, at.size.y * 0.5 + size_px * 0.35), size_px, col, at.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func paint(r: Rect2) -> void:
	txt("Hand %d of %d   Your pennies: %d" % [mini(hand_no, HANDS), HANDS, cents], r.position + Vector2(22, 82), 18, Retro.DIM)
	var x := 30.0
	for who: String in ["edie", "tre"]:
		txt("MAMA EDIE" if who == "edie" else "TRE", r.position + Vector2(x, 118), 18, Retro.EDGE)
		for i in 5:
			_card(Rect2(r.position + Vector2(x + i * 74, 128), Vector2(68, 92)), int(hands[who][i]), phase == "show", 24)
		if phase == "show":
			txt(Poker.category(Poker.score5(hands[who])), r.position + Vector2(x, 244), 18)
		x += 420.0
	txt(line, r.position + Vector2(22, 286), 19, Retro.CREAM, r.size.x - 44, HORIZONTAL_ALIGNMENT_CENTER)
	for i in 5:
		_card(_card_box(i), int(hands.you[i]), true, 34)
		if i in toss:
			txt("change", _card_box(i).position + Vector2(0, -6), 14, Retro.HOT, CW, HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(_button(), Retro.INK)
	draw_rect(_button(), Retro.EDGE, false, 2.0)
	var words := "SPACE: next hand" if hand_no < HANDS else "SPACE: push back your chair"
	if phase == "draw":
		words = "SPACE: keep these" if toss.is_empty() else "SPACE: change %d" % toss.size()
	txt(words, _button().position + Vector2(0, 23), 18, Retro.EDGE, _button().size.x, HORIZONTAL_ALIGNMENT_CENTER)
