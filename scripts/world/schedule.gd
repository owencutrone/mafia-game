class_name Schedule
extends RefCounted
## Where people are today, so the city isn't frozen. Pure data and logic.
## Each person has a home room (their spot in Interiors.ROOMS) and visits by
## day of the week. The current job's person always stays home so the story
## never loses them, and scripted rooms are left alone.

const WEEK := ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
const QUIET_DAYS := 2              # first days: everyone where the intro expects them
const SCRIPTED_ROOMS := ["sunday_dinner", "wall"]

## id -> {weekday (0 = Sunday): [room, tile]}. Days not listed = home.
const VISITS := {
	"sal": {0: ["kitchen", Vector2i(6, 3)]},                              # Sunday lunch at Nonna's
	"tony": {3: ["nightclub", Vector2i(13, 5)], 6: ["diner", Vector2i(4, 6)]},
	"paulie": {2: ["diner", Vector2i(3, 3)], 5: ["diner", Vector2i(3, 3)]}, # pie for the knee
	"vince": {1: ["kitchen", Vector2i(4, 3)], 4: ["karaoke", Vector2i(6, 6)], 6: ["diner", Vector2i(8, 6)]},
	"minjun": {1: ["diner", Vector2i(12, 5)], 5: ["nightclub", Vector2i(11, 6)]},       # Monday coffee, Friday a drink
	"sujin": {2: ["diner", Vector2i(9, 3)], 4: ["kitchen", Vector2i(3, 6)]},            # watches the neighbors
	"danny": {3: ["karaoke", Vector2i(10, 4)], 6: ["diner", Vector2i(7, 5)]},           # Wednesday karaoke night
	"hector": {1: ["diner", Vector2i(6, 5)], 5: ["diner", Vector2i(5, 6)]},
	"carmen": {0: ["kitchen", Vector2i(8, 4)], 3: ["diner", Vector2i(10, 3)]},          # Sunday with Nonna, swapping recipes
	"lalo": {2: ["nightclub", Vector2i(9, 6)], 6: ["kitchen", Vector2i(10, 6)]},
	"han": {2: ["diner", Vector2i(11, 3)]},
	"dkim": {2: ["karaoke", Vector2i(12, 8)], 3: ["casino", Vector2i(10, 6)], 5: ["casino", Vector2i(10, 6)]},   # Tuesday: yelled at by the family; Wed/Fri: high-roller table
	"rayven": {3: ["karaoke", Vector2i(6, 3)], 6: ["nightclub", Vector2i(11, 8)]},                              # Wednesday karaoke night, Saturday dancing
	"sascha": {6: ["diner", Vector2i(10, 5)]},                                                                # Saturday: lunch, alone, with a binder
}


## id -> [from_hour, to_hour] at their post (to may pass 24 = after midnight). Outside it they are
## off somewhere else. Never applies on quiet days or to the current job's person.
const SHIFTS := {
	"lucia": [6.0, 22.0], "gino": [6.0, 23.0], "hector": [8.0, 21.0],
	"han": [17.0, 27.0], "danny": [18.0, 28.0], "minjun": [16.0, 27.0], "sujin": [10.0, 23.0],
	"rosa": [19.0, 29.0], "lalo": [18.0, 28.0], "carmen": [8.0, 22.0],
	"sascha": [10.0, 21.0], "rayven": [8.0, 22.0], "dkim": [20.0, 31.0], "vince": [9.0, 26.0], "paulie": [8.0, 25.0], "tony": [10.0, 27.0],
}
const NIGHT_ROOMS := ["karaoke", "nightclub", "casino"]


static func on_shift(id: String, hour: float) -> bool:
	if not SHIFTS.has(id):
		return true
	var s: Array = SHIFTS[id]
	return (hour >= s[0] and hour < s[1]) or (hour + 24.0 >= s[0] and hour + 24.0 < s[1])


## Background folks present right now: crowds by day of week and hour (nightlife fills at night,
## diners at mealtimes). Returns fresh [tile, suit, skin] copies so they can be moved.
static func extras_in(room_id: String, game) -> Array:
	var room: Dictionary = Interiors.ROOMS.get(room_id, {})
	var base: Array = room.get("extras", [])
	var out: Array = []
	var h: float = game.hour()
	var quiet: bool = game.day <= QUIET_DAYS or room_id in SCRIPTED_ROOMS
	var p := 1.0
	if room_id in NIGHT_ROOMS:
		p = 1.0 if (h >= 18.0 or h < 4.0) else (0.4 if h >= 12.0 else 0.15)
		if weekday(game.day) in [5, 6]:
			p = minf(1.0, p + 0.25)
	elif room_id == "diner":
		p = 1.0 if (h >= 7.0 and h < 10.0) or (h >= 11.5 and h < 14.0) or (h >= 17.0 and h < 20.0) else 0.45
	elif h >= 23.0 or h < 6.0:
		p = 0.4
	for i in base.size():
		var roll := float(hash("%s/%d/%d/%d" % [room_id, game.day, int(h / 4.0), i]) % 100) / 100.0
		if quiet or roll < p:
			out.append([base[i][0], base[i][1], base[i][2]])
	return out


static func weekday(day: int) -> int:
	return posmod(day, 7)

static func day_name(day: int) -> String:
	return WEEK[weekday(day)]

## Home room of a person: the first non-scripted room listing them.
static func home_of(id: String) -> String:
	for room in Interiors.ROOMS:
		if not room in SCRIPTED_ROOMS and Interiors.ROOMS[room]["people"].has(id):
			return room
	return ""

## [room, tile] where this person is today, or ["", null] if nowhere indoors.
static func where(id: String, game) -> Array:
	var home := home_of(id)
	var home_tile = Interiors.ROOMS[home]["people"][id] if home != "" else null
	if game.day <= QUIET_DAYS or game.job.get("person", "") == id or _job_mentions(id, game):
		return [home, home_tile]
	if not on_shift(id, game.hour()):
		return ["", null]   # off the clock: out of every building right now
	var visit: Array = VISITS.get(id, {}).get(weekday(game.day), [])
	if visit.is_empty():
		return [home, home_tile]
	return visit

## True if the current job's text names this person, so a mission never sends you to an empty room.
static func _job_mentions(id: String, game) -> bool:
	var who: String = game.PEOPLE[id].get("name", "") if game.PEOPLE.has(id) else ""
	var last: String = who.split(" ")[-1] if who != "" else ""
	var text: String = str(game.job.get("text", "")) + " " + str(game.job.get("title", ""))
	return last != "" and text.contains(last)

## {id: tile} of living people in this room today. Use in place of room.people.
static func people_in(room_id: String, game) -> Dictionary:
	var room: Dictionary = Interiors.ROOMS.get(room_id, {})
	if room.is_empty():
		return {}
	if room_id in SCRIPTED_ROOMS:
		return room["people"].duplicate()
	var out := {}
	var used := {}
	var visitors := []
	for id in game.people:
		if not game.people[id].alive:
			continue
		var w := where(id, game)
		if w[0] != room_id:
			continue
		if room["people"].has(id) and w[1] == room["people"][id]:
			out[id] = w[1]   # at home: authored spot wins
			used[w[1]] = true
		else:
			visitors.append([id, w[1]])
	for v in visitors:   # visitors take the nearest free floor tile to their wanted spot
		var t := _free_tile(room, v[1], used)
		out[v[0]] = t
		used[t] = true
	return out

## Nearest floor tile to `want` that is inside the walls and not furniture, an extra,
## the door, the spawn point or already taken.
static func _free_tile(room: Dictionary, want: Vector2i, used: Dictionary) -> Vector2i:
	var best := want
	var best_d := 1 << 30
	for y in range(1, room["size"].y - 1):
		for x in range(1, room["size"].x - 1):
			var t := Vector2i(x, y)
			if used.has(t) or t == room["spawn"] or t == room["exit"]:
				continue
			var blocked := false
			for fur in room["furniture"]:
				if fur[0].has_point(t):
					blocked = true
					break
			for ex in room.get("extras", []):
				if ex[0] == t:
					blocked = true
			if blocked:
				continue
			var d := absi(t.x - want.x) + absi(t.y - want.y)
			if d < best_d:
				best_d = d
				best = t
	return best

## A short line for the phone or HUD: "Tuesday: Paulie is at Rosie's Diner."
static func whereabouts(id: String, game) -> String:
	var w := where(id, game)
	if w[0] == "":
		return ""
	return "%s: %s is at %s." % [day_name(game.day), game.person_name(id), Interiors.ROOMS[w[0]]["name"]]
