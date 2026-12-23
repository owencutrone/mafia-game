class_name Perro
extends RefCounted
## The Santo Perro content pack (content/perro/*.json) as plain data, layered over the Made Man tables.
## Every function takes the original table and returns a changed COPY, so the originals stay untouched and
## switching saves never mixes casts. Used only when Game.campaign == "perro". Owner: world pack thread.

const DIR := "res://content/perro/"
## Old-cast words that must never reach the screen in a perro game. Whole words, case sensitive.
const BANNED := ["Santoro", "Rocco", "Nonna", "Sal", "Vince", "Tony Marchetti", "Brennan", "Little Harbor"]

static var _cache := {}

static func load_json(file: String) -> Dictionary:
	if _cache.has(file):
		return _cache[file]
	var d := {}
	var f := FileAccess.open(DIR + file + ".json", FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			d = parsed
	_cache[file] = d
	return d

## The named hero: {id, name, short}.
static func hero() -> Dictionary:
	return load_json("cast").get("hero", {"id": "player", "name": "Shawn Price", "short": "Shawn"})

## Perro cast rows in the Game.PEOPLE shape (name, role, faction, suit, skin, hat). Notes, rank and look are read apart.
static func cast_rows() -> Dictionary:
	var out := {}
	var rows: Dictionary = load_json("cast").get("people", {})
	for id in rows:
		var r: Dictionary = rows[id]
		out[id] = {"name": r.name, "role": r.role, "faction": r.faction, "suit": r.suit, "skin": r.skin, "hat": r.hat}
		if r.has("lines"):
			out[id]["lines"] = r.lines # small talk: plain text or {text, if}
	return out

static func cast_ids() -> Array:
	return load_json("cast").get("people", {}).keys()

## Writer notes (secret, arc) for one person. Never shown to the player.
static func notes(id: String) -> Dictionary:
	return load_json("cast").get("people", {}).get(id, {}).get("notes", {})

## Rank index of a person inside their gang (like Game.RANK_OF), perro cast only.
static func rank_of() -> Dictionary:
	var out := {}
	var rows: Dictionary = load_json("cast").get("people", {})
	for id in rows:
		if rows[id].has("rank"):
			out[id] = int(rows[id].rank)
	return out

## Portrait/sprite key for a person: their own id unless the row says otherwise (Shawn uses "player").
static func look_key(id: String) -> String:
	return String(load_json("cast").get("people", {}).get(id, {}).get("look", id))

## Old people who stay in the world data but are hidden: everything in the old table that is not in the perro cast
## and not on the keep list (the side characters that live in every campaign).
static func dormant_ids(old_people: Dictionary) -> Array:
	var keep: Array = load_json("cast").get("keep", [])
	var cast: Dictionary = load_json("cast").get("people", {})
	var out := []
	for id in old_people:
		if not cast.has(id) and not id in keep:
			out.append(id)
	return out

## Game.PEOPLE for a perro game: the perro cast, plus every dormant old person flagged "dormant" and every kept person as is.
static func people_table(old_people: Dictionary) -> Dictionary:
	var out := {}
	var dormant := dormant_ids(old_people)
	for id in old_people:
		var row: Dictionary = old_people[id].duplicate()
		if id in dormant:
			row["dormant"] = true
		out[id] = row
	out.merge(cast_rows(), true)
	return out

## Game.FACTIONS for a perro game: the five crews overlaid by code id; others (santos, pastel, dixon) stay.
static func factions_table(old_factions: Dictionary) -> Dictionary:
	var out := old_factions.duplicate(true)
	var rows: Dictionary = load_json("factions").get("factions", {})
	for id in rows:
		var r: Dictionary = out.get(id, {}).duplicate()
		r.merge(rows[id], true)
		out[id] = r
	return out

## Game.RANK_NAMES for a perro game.
static func rank_names_table(old_ranks: Dictionary) -> Dictionary:
	var out := old_ranks.duplicate(true)
	var rows: Dictionary = load_json("factions").get("ranks", {})
	for id in rows:
		out[id] = rows[id]
	return out

## City.DISTRICTS with new names and owners.
static func districts_table(old: Dictionary) -> Dictionary:
	var out := old.duplicate(true)
	var rows: Dictionary = load_json("places").get("districts", {})
	for k in rows:
		if out.has(k):
			out[k].merge(rows[k], true)
	return out

## City.PLACE_DEFS with renames, then the new places on free lots. Nothing moves.
static func places_table(old: Dictionary) -> Dictionary:
	var out := old.duplicate(true)
	var pl: Dictionary = load_json("places")
	var ren: Dictionary = pl.get("rename", {})
	for id in ren:
		if out.has(id):
			var r: Dictionary = ren[id].duplicate()
			if r.has("block"):
				r["block"] = Vector2i(int(r.block[0]), int(r.block[1]))
			out[id].merge(r, true)
	var add: Dictionary = pl.get("add", {})
	for id in add:
		var r: Dictionary = add[id].duplicate()
		var b: Array = r.block
		r["block"] = Vector2i(int(b[0]), int(b[1]))
		out[id] = r
	return out

## Interiors.ROOMS with the walk-in room names changed.
static func rooms_table(old: Dictionary) -> Dictionary:
	var out := old.duplicate(true)
	var rows: Dictionary = load_json("places").get("rooms", {})
	for k in rows:
		if out.has(k):
			out[k]["name"] = rows[k]
	return out

## City.STREET_PEOPLE (old tile coords; the caller adds City.ORG).
static func street_people() -> Dictionary:
	var out := {}
	var rows: Dictionary = load_json("places").get("street_people", {})
	for id in rows:
		out[id] = Vector2i(int(rows[id][0]), int(rows[id][1]))
	return out

## content/voices.json with the perro rows added on top.
static func voices_table(old: Dictionary) -> Dictionary:
	var out := old.duplicate(true)
	var rows: Dictionary = load_json("voices")
	for id in rows:
		if not String(id).begins_with("_"):
			out[id] = rows[id]
	return out

## The side characters that live in every campaign (card shop, Rayven, Dooho Kim): they keep their own talks.
static func kept(id: String) -> bool:
	return id in load_json("cast").get("keep", [])


## The ending card offers Part 2 (A Saint, B King, C Ghost, D Bookkeeper). See perro_biz.gd.
## Business Empire: no story, the free-play business from a trailer hustle (PerroBiz ending "E").
static func start_empire() -> void:
	Game.new_game("jackson", "", false, "perro")
	PerroBiz.start("E")


static func start_part2(ending: String) -> void:
	PerroBiz.start(ending)


## True when text names the old family or town. Whole words only, so "Sally" is fine and "Sal" is not.
## Old-story words swapped for the Santo Perro ones, longest first. Part 2 text is written once, in the old words.
const SWAP := [
	["Detective Anne Brennan", "Detective Ike Vaughn"], ["Detective Brennan", "Detective Vaughn"], ["Brennan", "Vaughn"],
	["Rocco's Garage", "Dice's Garage"], ["Rocco", "Shawn"], ["Sal's ", "Dice's "], ["Nonna Lucia's", "Lisa's"], ["Nonna's", "Lisa's"], ["Nonna", "Lisa"],
	["Jackson's chair", "Moss's chair"], ["Little Harbor", "The Port"], ["Harbor Arms", "Mr. Fish's Bait & Tackle"], ["Santoro Tower", "Price Tower"], ["Santoro", "Price"],
]

## The text, with old-story names swapped in a perro game. Anything else comes back as it was.
static func t(text: String) -> String:
	if not Game.is_perro():
		return text
	var out := text
	for p in SWAP:
		out = out.replace(p[0], p[1])
	return out

## True when text names the old family or town.
static func leaks(text: String) -> Array:
	var found := []
	for w in BANNED:
		var re := RegEx.new()
		re.compile("(?<![A-Za-z])" + w + "(?![A-Za-z])")
		if re.search(text):
			found.append(w)
	return found
