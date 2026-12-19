class_name Portraits
## Character portraits (256px PNG, Retro 70s). Ids: player, sal, tony, donna, vince, paulie, lucia, dom, walsh,
## gabriel, dooho, rosa, earl, rayven, tal, grunt_1..grunt_4. Moods: neutral, happy, angry.
## Usage: $TextureRect.texture = Portraits.get_portrait("sal", "angry")
## Source: tools/portraits/make_portraits.py (add cast entry), then node tools/portraits/render.js
const MOODS := ["neutral", "happy", "angry"]
static func get_portrait(id: String, mood: String = "neutral") -> Texture2D:
	if mood not in MOODS: mood = "neutral"
	var path := "res://assets/portraits/%s_%s.png" % [id, mood]
	if not ResourceLoader.exists(path): path = "res://assets/portraits/grunt_1_neutral.png"
	return load(path)
## Pick a generic grunt face deterministically from any name/id.
static func grunt_for(key: String, mood: String = "neutral") -> Texture2D:
	return get_portrait("grunt_%d" % (hash(key) % 4 + 1), mood)
