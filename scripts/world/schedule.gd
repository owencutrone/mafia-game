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
	"ray": {5: ["alley", Vector2i(4, 2)]},
	"minjun": {1: ["diner", Vector2i(12, 5)], 5: ["nightclub", Vector2i(11, 6)]},       # Monday coffee, Friday a drink
	"sujin": {2: ["diner", Vector2i(9, 3)], 4: ["kitchen", Vector2i(3, 6)]},            # watches the neighbors
	"danny": {3: ["karaoke", Vector2i(10, 4)], 6: ["diner", Vector2i(7, 5)]},           # Wednesday karaoke night
	"hector": {1: ["diner", Vector2i(6, 5)], 5: ["diner", Vector2i(5, 6)]},
	"carmen": {0: ["kitchen", Vector2i(8, 4)], 3: ["diner", Vector2i(10, 3)]},          # Sunday with Nonna, swapping recipes
	"lalo": {2: ["nightclub", Vector2i(9, 6)], 6: ["kitchen", Vector2i(10, 6)]},
	"han": {2: ["diner", Vector2i(11, 3)]},
}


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
	if game.day <= QUIET_DAYS or game.job.get("person", "") == id:
		return [home, home_tile]
	var visit: Array = VISITS.get(id, {}).get(weekday(game.day), [])
	if visit.is_empty():
		return [home, home_tile]
	return visit

## {id: tile} of living people in this room today. Use in place of room.people.
static func people_in(room_id: String, game) -> Dictionary:
	var room: Dictionary = Interiors.ROOMS.get(room_id, {})
	if room.is_empty():
		return {}
	if room_id in SCRIPTED_ROOMS:
		return room["people"].duplicate()
	var out := {}
	for id in game.people:
		if not game.people[id].alive:
			continue
		var w := where(id, game)
		if w[0] == room_id:
			out[id] = w[1]
	return out

## A short line for the phone or HUD: "Tuesday: Paulie is at Rosie's Diner."
static func whereabouts(id: String, game) -> String:
	var w := where(id, game)
	if w[0] == "":
		return ""
	return "%s: %s is at %s." % [day_name(game.day), game.person_name(id), Interiors.ROOMS[w[0]]["name"]]
