class_name SideContent
extends RefCounted
## Santo Perro side content around the main story (rules only, data in content/perro/):
##   side missions   sNN.json ("side": true). Extra keys on top of the runner's format:
##                   giver (person id), after [ids that must be done first], closes {condition} (gone once it passes),
##                   if {condition}, ask (what you say to the giver), offer (the giver's text message when it opens)
##   offers          the giver adds "ask" to their talk options; picking it starts the mission (Missions.start parks the main one)
##   texts           texts.json: {from, kind: "text"|"voicemail", after: mission id, if, text}, sent once each when that mission is done
##                   Tre's are ALL CAPS on purpose. Voicemails are plain text with a header (the phone has no audio inbox).
## Payoff flags the main story reads with Missions.flag(): side_pudge + pudge_driver, side_card_game + edie_last_memory,
##   side_court + rec_open, side_dice + dice_loyal, side_soup + soup_restaurant, side_fish + sweetheart, side_jazz + club_vip,
##   side_foundation + dbo_generous, side_nellie + nellie_trust, side_vaughn + vaughn_file ("none"|"some"|"all"), side_tito + lowrider.

const TEXTS := "res://content/perro/texts.json"

static var _texts: Array = []


## Side mission ids that exist, sorted.
static func ids() -> Array:
	var out := []
	for id: String in Missions.all():
		if Missions.all()[id].get("side", false):
			out.append(id)
	out.sort()
	return out


static func available(id: String) -> bool:
	var m: Dictionary = Missions.all().get(id, {})
	if m.is_empty() or not m.get("side", false) or id in Missions.st().done or str(Missions.st().mission) == id:
		return false
	if not m.get("after", []).all(func(a): return a in Missions.st().done):
		return false
	if m.has("closes") and Missions.passes(m.closes):
		return false
	return Missions.passes(m.get("if", {}))


## True while a side mission runs or waits (one at a time, so a parked story step never gets parked twice).
static func busy() -> bool:
	var s := Missions.st()
	return not s.parked.is_empty() or Missions.all().get(str(s.mission), {}).get("side", false)


## Side missions this person would hand you right now.
static func offers(giver: String) -> Array:
	var out := []
	if busy() or Game.dormant(giver) or not Game.people.get(giver, {}).get("alive", false):
		return out
	for id in ids():
		if str(Missions.all()[id].get("giver", "")) == giver and available(id):
			out.append(id)
	return out


## Called from Missions.talk with the small-talk answer: adds what the giver can ask of you, or starts the mission you picked.
static func talk(id: String, choice: String, r: Dictionary) -> Dictionary:
	if choice.begins_with("side:"):
		var sid := choice.substr(5)
		if sid in offers(id) and Missions.start(sid):
			return {"name": Game.person_name(id), "text": str(Missions.all()[sid].get("offer", "Okay. Here's the thing.")), "options": []}
	var list := offers(id)
	if list.is_empty():
		return r
	var opts: Array = []
	for sid: String in list:
		opts.append([str(Missions.all()[sid].get("ask", Missions.title_of(sid))), "side:" + sid])
	opts.append(["Never mind.", "bye"])
	r["options"] = opts
	return r


# ---------- texts, voicemails, offers ----------
static func texts() -> Array:
	if _texts.is_empty():
		var f := FileAccess.open(TEXTS, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f else {}
		_texts = d.get("texts", []) if d is Dictionary else []
	return _texts


static func _sent() -> Array:
	var s := Missions.st()
	if not s.has("sent"):
		s["sent"] = []
	return s["sent"]


static func voicemail(words: String) -> String:
	return "VOICEMAIL\n" + words


## A mission just finished: send what it earned (texts, voicemails, Tre's messages), then tell the giver's side mission is open.
static func after_done(id: String) -> void:
	if not Game.is_perro():
		return
	var sent := _sent()
	for t: Dictionary in texts():
		var key := str(t.get("id", ""))
		if str(t.get("after", "")) != id or key in sent or not Missions.passes(t.get("if", {})):
			continue
		var from := str(t.get("from", ""))
		if not Game.people.has(from) or Game.dormant(from) or not Game.people[from].get("alive", false):
			continue
		sent.append(key)
		var body := str(t.text)
		Game.send_text(from, voicemail(body) if t.get("kind", "text") == "voicemail" else body)
	for sid in ids():
		var m: Dictionary = Missions.all()[sid]
		var key: String = "offer:" + str(sid)
		var giver := str(m.get("giver", ""))
		if key in sent or not available(sid) or str(m.get("offer", "")) == "" or not Game.people.get(giver, {}).get("alive", false):
			continue
		sent.append(key)
		Game.send_text(giver, str(m.offer))
