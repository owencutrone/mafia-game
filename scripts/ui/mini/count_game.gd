class_name CountGame
extends MiniGame
## Counting the take: sort each bill into its pile before it reaches the table. 1 $1, 2 $5, 3 $20, 4 $100.

const DENOMS := [1, 5, 20, 100]
const COLS := ["8fbf7a", "7aa8bf", "c8a24c", "bf7a9a"]
const TOTAL := 14
var bills: Array = [] # {d: denom index, y}
var spawned := 0
var right := 0
var wrong := 0
var timer := 0.0
var rng := RandomNumberGenerator.new()
var shown := ""


func setup() -> void:
	title = "Counting the take"
	hint = "Press 1 / 2 / 3 / 4 to file the lowest bill: $1, $5, $20, $100. Misfiles cost you."
	rng.randomize()


func step(d: float) -> void:
	timer -= d
	if timer <= 0.0 and spawned < TOTAL:
		bills.append({"d": rng.randi_range(0, 3), "y": 0.0})
		spawned += 1
		timer = 1.0
	for b in bills:
		b.y += 120.0 * d
	while not bills.is_empty() and bills[0].y > 300.0:
		bills.pop_front()
		wrong += 1
		shown = "Missed one!"
	if spawned >= TOTAL and bills.is_empty():
		var s := clampf((right - wrong * 0.5) / float(TOTAL), 0.0, 1.0)
		finish(grade(s >= 0.6, (s - 0.6) / 0.4, s), "%d of %d filed right. The ledger %s." % [right, TOTAL, "balances" if s >= 0.6 else "is off"])


func key(k: int) -> void:
	var i := k - KEY_1
	if i < 0 or i > 3 or bills.is_empty():
		return
	var b: Dictionary = bills.pop_front()
	if b.d == i:
		right += 1
		shown = ""
	else:
		wrong += 1
		shown = "Wrong pile"


func paint(r: Rect2) -> void:
	for i in 4:
		var p := Rect2(r.position + Vector2(90 + i * 180, 410), Vector2(150, 70))
		draw_rect(p, Color(COLS[i]).darkened(0.4))
		txt("%d  $%s" % [i + 1, Retro.fmt(int(DENOMS[i]))], p.position + Vector2(20, 44), 26)
	for i in bills.size():
		var b: Dictionary = bills[i]
		var x := r.position.x + r.size.x / 2.0 - 70
		draw_rect(Rect2(x, r.position.y + 80 + b.y, 140, 54), Color(COLS[b.d]))
		draw_rect(Rect2(x, r.position.y + 80 + b.y, 140, 54), Color.BLACK, false, 2.0)
		txt("$%s" % Retro.fmt(int(DENOMS[b.d])), Vector2(x + 40, r.position.y + 118 + b.y), 28, Color.BLACK)
	txt("Right %d   Wrong %d   %s" % [right, wrong, shown], r.position + Vector2(22, 90), 20, Retro.CREAM)
