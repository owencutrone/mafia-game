extends Node
## Every person needs their own babble voice. Run as a Driver autoload in a copy of the repo (like test_hiring.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

## How different two voices sound: pitch in semitones + wave + length + rhythm. Must be >= 1.0.
func distance(a: Dictionary, b: Dictionary) -> float:
	var d: float = absf(12.0 * log(a.hz / b.hz) / log(2.0))
	if a.wave != b.wave: d += 3.0
	d += absf(a.ms - b.ms) / 25.0
	d += absf(a.glide - b.glide) / 2.0 + absf(a.jitter - b.jitter) / 2.0
	d += absf(a.vib - b.vib) / 6.0 + absf(a.air - b.air) * 2.0 + absf(a.bright - b.bright)
	d += 1.0 * absf(a.skip - b.skip)
	if a.pattern != b.pattern: d += 0.5
	return d

func _ready() -> void:
	await get_tree().process_frame
	var ids := {}
	for id in Looks.CAST: ids[id] = true
	for id in Game.PEOPLE: ids[id] = true
	for id in Crew.STARTERS: ids[id] = true
	for c in Hiring.CANDIDATES: ids[c.id] = true
	var sp: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/street_people.json"))
	for p in sp.people: ids[p.id] = true
	for f in ["npcs", "characters"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/%s.json" % f))
		for k in d: if not str(k).begins_with("_"): ids[k] = true
	check(ids.size() >= 60, "found the whole cast (%d)" % ids.size())
	var list := []
	for id in ids:
		if not Voices.has(id):
			check(false, "no voice for " + id)
			continue
		var v: Dictionary = Voices.of(id)
		check(Voices.W.has(v.wave) and v.hz > 40 and v.ms >= 25 and v.skip >= 1 and v.pattern.size() > 0 and v.vol > 0, "sane voice " + id)
		list.append(id)
	for id in Voices.DATA:
		check(ids.has(id), "voice for unknown person " + id)
	for i in list.size():
		for j in range(i + 1, list.size()):
			var d := distance(Voices.of(list[i]), Voices.of(list[j]))
			check(d >= 1.0, "voices too alike: %s and %s (%.2f)" % [list[i], list[j], d])
	# synth works and is distinct per person
	var s := Babble.stream_for("sal")
	check(s.data.size() > 1000, "blip synthesized")
	check(Babble.stream_for("sal").data != Babble.stream_for("lemonade").data, "blips differ")
	# speaking schedules blips; mute works
	Settings.babble = true
	var b := Babble.new(); add_child(b)
	b.speak("lucia", "Eat something, you look thin.", 45.0)
	check(b._letters.size() > 5, "babble scheduled")
	b.speak("lucia", "Eat something.", 0.0)
	check(b._letters.size() > 3, "instant speed still gives a short burst")
	Settings.babble = false
	b.speak("lucia", "Eat something.", 45.0)
	check(b._letters.is_empty(), "muted babble is silent")
	Settings.babble = true
	print("voices: %d checked" % list.size())
	print("PASS" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
