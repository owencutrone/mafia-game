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

	"karaoke": {
		"name": "Seoul Garden Karaoke", "place": "karaoke", "size": Vector2i(16, 10), "exit": Vector2i(8, 9),
		"spawn": Vector2i(8, 8), "floor": "6a4a5a", "checker": true, "tint": "2a1030",
		"furniture": [[Rect2i(1, 1, 7, 1), "bar"], [Rect2i(11, 1, 4, 2), "stage"], [Rect2i(10, 1, 1, 1), "speaker"],
			[Rect2i(1, 4, 2, 2), "booth"], [Rect2i(1, 7, 2, 1), "booth"],
			[Rect2i(5, 5, 2, 1), "table"], [Rect2i(9, 5, 2, 1), "table"], [Rect2i(13, 5, 2, 2), "booth"]],
		"decor": [[Rect2i(11, 3, 4, 1), "dance"]],
		"people": {"dooho": Vector2i(4, 3), "han": Vector2i(8, 3)},
		"extras": [[Vector2i(12, 2), "e76f51", "eccaa4"], [Vector2i(5, 2), "f1ede4", "c8946a"], [Vector2i(10, 6), "264653", "e0b090"]],
	},
	"nightclub": {
		"name": "Club Santos", "place": "club", "size": Vector2i(18, 11), "exit": Vector2i(9, 10),
		"spawn": Vector2i(9, 9), "floor": "3a2a4a", "checker": true, "tint": "401040",
		"furniture": [[Rect2i(1, 1, 5, 1), "bar"], [Rect2i(8, 1, 4, 1), "stage"], [Rect2i(7, 1, 1, 1), "speaker"],
			[Rect2i(12, 1, 1, 1), "speaker"], [Rect2i(15, 1, 2, 3), "couch"], [Rect2i(1, 4, 2, 2), "couch"],
			[Rect2i(1, 8, 2, 1), "couch"], [Rect2i(15, 6, 2, 2), "couch"], [Rect2i(16, 9, 1, 1), "jukebox"]],
		"decor": [[Rect2i(5, 3, 8, 5), "dance"]],
		"people": {"rosa": Vector2i(14, 5)},
		"extras": [[Vector2i(9, 2), "e9c46a", "c8946a"], [Vector2i(7, 5), "b0303a", "e8c4a0"], [Vector2i(10, 6), "2a9d8f", "a8714a"],
			[Vector2i(3, 3), "f4a261", "e0b090"], [Vector2i(12, 4), "264653", "e4b890"]],
	},
	"alley": {
		"name": "Back Alley Behind the Cleaners", "place": "cleaners", "size": Vector2i(12, 9), "exit": Vector2i(6, 8),
		"spawn": Vector2i(6, 7), "floor": "4a443c", "checker": false, "tint": "10151a",
		"furniture": [[Rect2i(1, 1, 3, 1), "fence"], [Rect2i(8, 1, 3, 1), "fence"], [Rect2i(1, 3, 2, 1), "dumpster"],
			[Rect2i(9, 3, 1, 2), "barrels"], [Rect2i(1, 6, 2, 1), "barrels"], [Rect2i(9, 6, 2, 1), "dumpster"]],
		"decor": [[Rect2i(5, 3, 2, 2), "puddle"]],
		"people": {"park": Vector2i(6, 2)},
		"extras": [[Vector2i(4, 5), "2b2b2b", "e0b090"]],
	},
	"diner": {
		"name": "Rosie's Diner", "place": "diner", "size": Vector2i(14, 9), "exit": Vector2i(7, 8),
		"spawn": Vector2i(7, 7), "floor": "d8cfae", "checker": true,
		"furniture": [[Rect2i(1, 1, 7, 1), "counter"], [Rect2i(10, 1, 3, 1), "jukebox"], [Rect2i(1, 4, 2, 2), "booth"],
			[Rect2i(5, 4, 2, 2), "booth"], [Rect2i(10, 4, 3, 2), "booth"], [Rect2i(1, 7, 2, 1), "booth"]],
		"people": {"ray": Vector2i(8, 3)},
		"extras": [[Vector2i(4, 2), "e9e2cf", "e4b890"], [Vector2i(11, 7), "6b5a45", "f0c8a8"]],
	},
	## Not on the map yet: the story code opens these by setting Game.location to the id.
	"sunday_dinner": {
		"name": "Sunday Dinner", "place": "lucia", "size": Vector2i(16, 9), "exit": Vector2i(8, 8),
		"spawn": Vector2i(8, 7), "floor": "b08a5a", "checker": false, "tint": "4a2a10",
		"furniture": [[Rect2i(4, 3, 8, 2), "long_table"], [Rect2i(1, 1, 2, 1), "shelf"], [Rect2i(13, 1, 2, 1), "shelf"]],
		"decor": [[Rect2i(3, 2, 10, 4), "rug"], [Rect2i(11, 5, 1, 1), "empty_chair"]],
		"people": {"sal": Vector2i(8, 2), "tony": Vector2i(5, 5), "lucia": Vector2i(10, 5), "paulie": Vector2i(6, 2), "vince": Vector2i(9, 5)},
		"extras": [[Vector2i(4, 2), "6b4a3a", "e8c4a0"], [Vector2i(12, 2), "8a4f3a", "f0c8a8"]],
	},
	"wall": {
		"name": "Wall of the Fallen", "place": "docks", "size": Vector2i(14, 8), "exit": Vector2i(7, 7),
		"spawn": Vector2i(7, 6), "floor": "5a4636", "checker": false, "tint": "1a1008",
		"furniture": [[Rect2i(5, 4, 4, 1), "shrine"]],
		"decor": [[Rect2i(2, 1, 10, 1), "portraits"]],
		"people": {}, "extras": [],
	},
}

const KINDS := {
	"sink": ["9fb6c0", 10], "counter": ["d4a24c", 10], "stove": ["5a5a5e", 12], "table": ["d4a24c", 8],
	"shelf": ["7a4a2a", 18], "crates": ["b08850", 14], "desk": ["7a4a2a", 10], "truck": ["2a9d8f", 16],
	"bar": ["7a4a2a", 14], "booth": ["a8322a", 10], "stage": ["5a3a5a", 4], "speaker": ["2a2a2e", 22],
	"couch": ["8a2a5a", 8], "jukebox": ["e9c46a", 24], "dumpster": ["3f6f4a", 16], "barrels": ["8a5a30", 14], "fence": ["6b5a45", 20], "long_table": ["8a5a30", 10], "shrine": ["3b2417", 12],
}
