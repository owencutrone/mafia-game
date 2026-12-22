extends Node
## Run as an autoload (Driver) in a copy of the project: godot --headless
## Santo Perro world pack: the pack is whole, nothing names the old family, no building is moved, dormant people are hidden.
## The play-through leak test (every panel on screen) switches on once Game.campaign exists.
var ok := true

const CORE := ["shawn", "edie", "lisa", "marcus_jr", "tre", "dbo", "moss", "dice", "kee", "rayray", "pudge", "aunt_dee", "fish", "gianni",
	"aurelio", "sally", "elena", "gordo", "tito", "copper", "jazz", "soup", "finn", "nellie", "henry", "vaughn", "klein", "chef_bruno"]

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _strings(v, out: Array) -> void:
	if v is String:
		out.append(v)
	elif v is Dictionary:
		for k in v:
			if not String(k).begins_with("_"):
				_strings(v[k], out)
	elif v is Array:
		for x in v:
			_strings(x, out)

func _ready() -> void:
	await get_tree().process_frame
	# the leak finder itself
	check(Perro.leaks("Sally Two-Times").is_empty(), "Sally is not Sal")
	check(Perro.leaks("Sal Santoro, Nonna Lucia in Little Harbor").size() == 4, "leak finder sees old names: %s" % str(Perro.leaks("Sal Santoro, Nonna Lucia in Little Harbor")))

	# cast: every core id present, rows complete, notes present
	var cast := Perro.cast_rows()
	for id in CORE:
		check(cast.has(id), "core cast has " + id)
	for id in cast:
		var r: Dictionary = cast[id]
		check(r.name != "" and r.role != "" and r.suit.length() == 6 and r.skin.length() == 6, "complete row " + id)
		check(r.faction == "" or Game.FACTIONS.has(r.faction), "known faction for " + id)
	check(Perro.hero().name == "Shawn Price" and Perro.look_key("shawn") == "player", "hero is Shawn with the player look")

	# dormant: every old person is either dormant, kept or in the cast; the kept side characters stay visible
	var people := Perro.people_table(Game.PEOPLE)
	var dormant := Perro.dormant_ids(Game.PEOPLE)
	for keep in ["rayven", "dkim", "sascha"]:
		check(people.has(keep) and not keep in dormant, keep + " stays in every campaign")
	for old in ["sal", "vince", "tony", "lucia", "donna", "brennan"]:
		if Game.PEOPLE.has(old):
			check(old in dormant and people[old].get("dormant", false), old + " is dormant")
	for id in CORE:
		check(not people[id].get("dormant", false), id + " is not dormant")

	# factions: the five crews renamed, outside crews untouched
	var fac := Perro.factions_table(Game.FACTIONS)
	check(fac.jackson.name == "The Terrace Kings" and fac.jackson.boss == "moss", "Kings are jackson")
	check(fac.romano.boss == "aurelio" and fac.hernandez.boss == "elena" and fac.kim.boss == "copper" and fac.ocampo.boss == "finn", "bosses")
	for g in ["santos", "pastel", "dixon"]:
		check(fac[g] == Game.FACTIONS[g], g + " unchanged")
	for g in fac:
		var boss: String = fac[g].boss
		check(boss == "" or people.has(boss), "boss exists for " + g)
	var ranks := Perro.rank_names_table(Game.RANK_NAMES)
	for g in ["jackson", "romano", "hernandez", "kim", "ocampo"]:
		check(ranks[g].size() == 6, "six rank names for " + g)

	# places: nothing moves, new places sit on free lots in the right district, people exist and are visible
	var pd := Perro.places_table(City.PLACE_DEFS)
	var dist := Perro.districts_table(City.DISTRICTS)
	for id in City.PLACE_DEFS:
		if id != "home": # Lisa's apartment moves to the Terrace, the one exception
			check(pd[id].block == City.PLACE_DEFS[id].block and pd[id].lot == City.PLACE_DEFS[id].lot, "place stays put: " + id)
	var used := {}
	for id in City.PLACE_DEFS:
		if id != "home":
			used[[City.PLACE_DEFS[id].block, City.PLACE_DEFS[id].lot]] = id
	var hb: Vector2i = pd.home.block
	check(not used.has([hb, pd.home.lot]) and City.LAYOUT[hb.y + City.OYB][hb.x + City.OXB] == "J", "Lisa's apartment sits on a free Terrace lot")
	used[[hb, pd.home.lot]] = "home"
	var add: Dictionary = Perro.load_json("places").get("add", {})
	check(add.size() >= 12, "new places added")
	for id in add:
		var b: Vector2i = pd[id].block
		var key := [b, pd[id].lot]
		check(not City.PLACE_DEFS.has(id), "new id is new: " + id)
		check(not used.has(key) and not used.has([b, -1]), "free lot for " + id)
		used[key] = id
		var letter: String = City.LAYOUT[b.y + City.OYB][b.x + City.OXB]
		check(dist[letter].faction == pd[id].faction or pd[id].faction == "", "district owner matches %s (%s)" % [id, letter])
	for id in pd:
		for who in pd[id].people:
			check(people.has(who) and not people[who].get("dormant", false), "visible person %s at %s" % [who, id])
		check(pd[id].faction == "" or fac.has(pd[id].faction), "known faction at " + id)
	check(pd.barbershop.name == "Moss's Barbershop" and pd.bank_mercantile.name == "Cistern Bank" and pd.stadium.name == "The Reef", "key renames")
	for id in Perro.street_people():
		check(people.has(id), "street person exists: " + id)

	# voices: every cast person has a row
	var voices := Perro.voices_table(Perro.load_json("voices"))
	for id in CORE:
		check(voices.has(id), "voice row for " + id)

	# the leak test on data: nothing the player can read names the old family or town
	var texts := []
	_strings(Perro.load_json("cast").get("people", {}), texts)
	_strings(Perro.load_json("cast").get("hero", {}), texts)
	_strings(Perro.load_json("factions"), texts)
	_strings(Perro.load_json("places"), texts)
	_strings(Perro.load_json("voices"), texts)
	check(texts.size() > 300, "enough text checked: %d" % texts.size())
	for t in texts:
		var hit := Perro.leaks(t)
		check(hit.is_empty(), "old name %s in: %s" % [str(hit), t])

	# the play-through version (every panel, phone app and Part 2 tab) arrives with the campaign switch
	if "campaign" in Game:
		print("note: campaign switch present; add the on-screen leak walk here")
	print("PASS: perro names" if ok else "FAILED: perro names")
	get_tree().quit(0 if ok else 1)
