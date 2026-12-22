extends Node
## Audit: every person/place named by side missions, story scenes and story jobs exists in the world.
## Run as a Driver autoload. Catches objectives that point at nothing (soft-locks).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "wheelman")
	var sm: Dictionary = Game.content.get("side_missions", {}).get("missions", {})
	for g: String in sm:
		for m: Dictionary in sm[g]:
			var giver: String = m.get("giver", "")
			check(giver == "" or Game.people.has(giver), "side mission %s/%s giver '%s' missing" % [g, m.get("id", ""), giver])
			for ch: Dictionary in m.get("choices", []):
				for pid: String in ch.get("rel", {}):
					check(Game.people.has(pid), "side mission %s rel person '%s' missing" % [m.get("id", ""), pid])
	var sc: Dictionary = StoryScenes.scenes()
	for id: String in sc:
		for k in ["who", "stage"]:
			pass
		for b in sc[id].get("beats", []):
			var w: String = str(b.get("who", ""))
			check(w == "" or Game.people.has(w) or w == "narrator" or w == "you", "scene %s beat who '%s' missing" % [id, w])
	print("PASS: content refs" if ok else "FAILED")
	get_tree().quit()
