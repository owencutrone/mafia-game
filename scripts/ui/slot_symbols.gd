class_name SlotSymbols
extends Control
## Crisp 12x12 pixel symbols for the Lucky Horseshoe reels, drawn from ASCII sprites (see SlotMachine.SYMS order:
## cherry, lemon, bell, bar, seven, ace, wild, horseshoe). A cell is a Control: plate + symbol, optionally lit.

const PAL := {"r": "e0443a", "R": "9a2a2a", "h": "fff4dc", "g": "3f8a2a", "y": "f2d34a", "Y": "c9a42a", "k": "8a5a2a", "b": "1c1c22",
	"w": "f4ead5", "s": "9a9aa6", "G": "e0a526", "p": "c05cff", "P": "7a2ca0", "c": "5fc8ff", "C": "3a6a9a", "n": "3fae5a", "N": "1f6a35"}

const ART := [
	[ # cherry
		"........gg..", ".......g.g..", "......g..g..", ".....g...g..", "....g....gg.", "..rrr...rrr.",
		".rrrrr.rrrrr", ".rhrrr.rhrrr", ".rrrrr.rrrrr", ".rrrrR.rrrrR", "..RRR...RRR.", "............"],
	[ # lemon
		"............", "....gg......", "...yyyyyy...", "..yyyyyyyyy.", ".yhhyyyyyyyy", "yyhyyyyyyyyY",
		"yyyyyyyyyyYY", ".yyyyyyyyYYY", "..yyyyyyYYY.", "...YYYYYY...", "............", "............"],
	[ # bell
		".....GG.....", "....GGGG....", "...GGhGGG...", "..GGhGGGGG..", "..GGhGGGGG..", "..GGGGGGGG..",
		".GGGGGGGGGG.", "GGGGGGGGGGGG", "kkkkkkkkkkkk", "....kkkk....", "....kkkk....", "............"],
	[ # bar
		"............", "ssssssssssss", "wwwwwwwwwwww", "wbbwwwbwwbbw", "wbwbwbwbwbwb", "wbbwwbbbwbbw",
		"wbwbwbwbwbwb", "wbbwwbwbwbwb", "wwwwwwwwwwww", "ssssssssssss", "............", "............"],
	[ # seven
		"............", ".rrrrrrrrrR.", ".rhhhhhhhrR.", ".RRRRRRRrrR.", "........rrR.", ".......rrR..",
		"......rrR...", ".....rrR....", "....rrR.....", "....rrR.....", "....rRR.....", "............"],
	[ # ace (spade)
		"............", ".....nn.....", "....nnnn....", "...nnhnnn...", "..nnhnnnnn..", ".nnnnnnnnnn.",
		".nnnnnnnnnn.", ".nnnnnnnnnN.", "..nnnnnnNN..", ".....nN.....", "....nnNN....", "...nnnNNN..."],
	[ # wild (purple star)
		".....pp.....", "....pppp....", "....pppp....", "pppppppppppp", ".pppphhpppp.", "..pppppppp..",
		"...pppppp...", "...pppppp...", "..pppppppp..", "..ppp..ppp..", ".ppp....ppp.", ".pp......pp."],
	[ # horseshoe
		"............", ".ccc....ccc.", ".cCc....cCc.", ".ccc....ccc.", ".ccc....ccc.", ".cCc....cCc.",
		".ccc....ccc.", ".cccc..cccc.", "..cccccccc..", "...cCccCcc..", "....cccc....", "............"],
]

var sym := 0
var lit := false


static func symbol_count() -> int:
	return ART.size()


## Draw symbol `s` with its top-left at p, each art pixel `u` px wide.
static func draw_symbol(ci: CanvasItem, s: int, p: Vector2, u: float) -> void:
	var rows: Array = ART[s]
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if ch == ".":
				continue
			var r := Rect2(p + Vector2(x, y) * u, Vector2(u, u))
			ci.draw_rect(Rect2(r.position + Vector2(u * 0.5, u * 0.5), r.size), Color(0, 0, 0, 0.28)) # soft drop shadow
	for y in rows.size():
		var row2: String = rows[y]
		for x in row2.length():
			var ch2 := row2[x]
			if ch2 == ".":
				continue
			ci.draw_rect(Rect2(p + Vector2(x, y) * u, Vector2(u, u)), Color(PAL[ch2]))


static func cell(symbol: int, is_lit: bool, size := Vector2(96, 66)) -> SlotSymbols:
	var c := SlotSymbols.new()
	c.sym = symbol
	c.lit = is_lit
	c.custom_minimum_size = size
	return c


func _draw() -> void:
	var col := Color(SlotMachine.COLORS[sym])
	var plate := Color("1c1410") if not lit else col.darkened(0.6)
	draw_rect(Rect2(Vector2.ZERO, size), plate)
	draw_rect(Rect2(Vector2.ZERO, size), col.lightened(0.15) if lit else Color("4a382a"), false, 3.0 if lit else 2.0)
	draw_rect(Rect2(Vector2(3, 3), Vector2(size.x - 6, 3)), Color(1, 1, 1, 0.06)) # glass sheen
	var u := maxf(1.0, floorf((size.y - 8.0) / 12.0))
	draw_symbol(self, sym, (size - Vector2(12, 12) * u) / 2.0, u)
