class_name Interiors
extends RefCounted
## Walkable rooms as plain data. Border tiles are walls; exit is the door gap in the bottom wall.
## furniture: [Rect2i, kind]. people: talkable cast standing at a tile. extras: background folks.

const ROOMS := {
	"kitchen": {
		"name": "Nonna Lucia's Kitchen", "place": "lucia", "size": Vector2i(14, 9), "exit": Vector2i(7, 8),
		"spawn": Vector2i(2, 2), "floor": "c9b79c", "checker": true,
		"furniture": [[Rect2i(1, 1, 3, 1), "sink"], [Rect2i(4, 1, 2, 1), "counter"], [Rect2i(7, 1, 3, 1), "stove"],
			[Rect2i(10, 1, 3, 1), "counter"], [Rect2i(5, 4, 4, 2), "table"], [Rect2i(1, 6, 1, 2), "shelf"],
			[Rect2i(11, 5, 2, 2), "crates"]],
		"people": {"lucia": Vector2i(10, 3)},
		"extras": [[Vector2i(8, 2), "f1ede4", "c8946a"], [Vector2i(3, 5), "f1ede4", "e8c4a0"]],
	},
	"warehouse": {
		"name": "Pier 9 Warehouse", "place": "docks", "size": Vector2i(18, 11), "exit": Vector2i(9, 10),
		"spawn": Vector2i(9, 9), "floor": "8a7a62", "checker": false,
		"furniture": [[Rect2i(1, 1, 2, 3), "crates"], [Rect2i(3, 1, 2, 2), "crates"], [Rect2i(1, 6, 3, 3), "crates"],
			[Rect2i(5, 7, 2, 2), "crates"], [Rect2i(13, 2, 3, 1), "desk"], [Rect2i(16, 1, 1, 3), "shelf"],
			[Rect2i(8, 2, 2, 1), "table"], [Rect2i(12, 7, 4, 2), "truck"]],
		"people": {"sal": Vector2i(14, 1), "tony": Vector2i(12, 3), "paulie": Vector2i(4, 5), "vince": Vector2i(9, 4)},
		"extras": [[Vector2i(7, 1), "6b5a45", "e4b890"]],
	},
}

const KINDS := {
	"sink": ["9fb6c0", 10], "counter": ["d4a24c", 10], "stove": ["5a5a5e", 12], "table": ["d4a24c", 8],
	"shelf": ["7a4a2a", 18], "crates": ["b08850", 14], "desk": ["7a4a2a", 10], "truck": ["2a9d8f", 16],
}
