extends Node
## Every Santo Perro cast person has a look and three portrait moods; Duque has six poses.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/perro/cast.json"))
	for id in d.people:
		var look: String = str(d.people[id].get("look", id))
		if look == "player": look = "shawn"
		check(Looks.has(look) or Game.PEOPLE.has(id), "look for " + id)
		for mood in ["neutral", "happy", "angry"]:
			check(ResourceLoader.exists("res://assets/portraits/%s_%s.png" % [look, mood]), "portrait %s_%s" % [look, mood])
		check(Looks.entry(look).is_empty() or Looks.SKIN.has(Looks.entry(look).skin), "known skin for " + look)
	for p in ["sit", "lie", "hackles", "front", "back", "curled"]:
		check(ResourceLoader.exists("res://assets/duque/duque_%s.png" % p), "duque_" + p)
	print("PASS" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
