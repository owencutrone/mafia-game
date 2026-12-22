class_name Gossip
extends RefCounted
## The city talks. Facts (deaths, betrayals, your money, your heat, a cop on the take, who is courting whom)
## are objects that hop from person to person along relationships, a little each day, and people repeat what
## they heard in their own voice and mood. Nothing here needs a hook in the game loop: tick() catches up
## to the current day whenever someone is asked what they know. State lives in game.facts.gossip (saved).
##   Gossip.record(game, kind, about, source)  start a rumor (kinds: see TEMPLATES)
##   Gossip.line(id, game)                      what this person has heard lately, in their voice, or ""
##   Gossip.mood(id, game) / Gossip.mood_tag    how they are today, and a one-line stage direction

const MAX_AGE := 12            # days a rumor stays worth repeating
const LINK_CHANCE := {"spouse": 0.9, "family": 0.6, "friend": 0.55, "feud": 0.6, "crush": 0.5, "dating": 0.7, "faction": 0.25}
const ROMANCE := ["crush", "dating", "engaged", "married"]

## [a, b, status]. Statuses move over time (see _drift), which makes new rumors.
const RELS := [
	["sal", "lucia", "family"], ["sal", "donna", "family"], ["sal", "frankie", "family"], ["frankie", "joey", "feud"],
	["joey", "dario", "family"], ["angie", "dario", "family"], ["paulie", "vince", "friend"], ["tony", "sal", "friend"],
	["lucia", "gino", "feud"], ["danny", "sujin", "crush"], ["han", "minjun", "friend"], ["joon", "han", "friend"],
	["carmen", "lalo", "friend"], ["hector", "carmen", "friend"], ["ernesto", "carmen", "crush"], ["sarge", "ray", "feud"],
	["nicky", "ray", "feud"], ["park", "dom", "friend"], ["rosa", "walter", "friend"], ["tal", "gabriel", "feud"],
	["dkim", "dooho", "family"], ["dkim", "joon", "friend"], ["dkim", "sascha", "feud"], ["rayven", "sascha", "friend"],
]

## Voice: how a person passes gossip on. Unlisted people are "wry".
const VOICE := {
	"lucia": "gossip", "nicky": "gossip", "han": "gossip", "sal": "stoic", "tony": "stoic", "dom": "stoic", "park": "stoic",
	"minjun": "stoic", "sujin": "stoic", "rosa": "stoic", "walter": "stoic", "tal": "stoic", "gabriel": "stoic", "dooho": "stoic", "dkim": "gossip",
	"joey": "nervous", "danny": "nervous", "lalo": "nervous", "angie": "hothead", "sarge": "hothead", "mateo": "hothead",
	"hector": "hothead", "vince": "warm", "dario": "warm", "gino": "warm", "carmen": "warm", "rayven": "warm", "ernesto": "warm",
}
const WRAP := {
	"gossip": {"open": ["Between us, ", "You didn't hear it from me, but ", "Oh, honey, have you heard? "], "close": [" Everybody knows.", " I know people.", " Ask anyone."]},
	"stoic": {"open": ["", "I hear ", "Word is "], "close": [".", " That is all.", " Make of it what you will."]},
	"nervous": {"open": ["Okay, so, ", "Don't tell anyone I said this, but ", "Is it safe to talk? "], "close": [" Please don't repeat that.", " I need to sit down.", " Why am I telling you this?"]},
	"hothead": {"open": ["You hear this? ", "Can you believe it? ", "Listen: "], "close": [" Unbelievable!", " I swear.", " Somebody should do something."]},
	"warm": {"open": ["Oh, you should know, ", "I worry, so: ", "Hey, friend. "], "close": [" Poor soul.", " Life, huh?", " Take care of yourself."]},
	"wry": {"open": ["So apparently ", "Not my business, but ", "Free information: "], "close": [" Anyway.", " Shocking, I know.", " Pay it no mind."]},
}
## kind -> sentence. {a} = who it is about, {b} = the other party,
const TEMPLATES := {
	"death": "{a} is dead.", "betrayal": "{a} sold somebody out.", "favor_repaid": "{a} actually paid a debt back.",
	"job_botched": "{a}'s job went sideways.", "big_win": "{a} had a very good night.",
	"rich": "you have been throwing money around.", "hot": "the cops keep circling your block.",
	"beat_up": "you beat up {a}.", "paid_cop": "{a} the cop is taking envelopes from you.", "witnessed_crime": "somebody saw you on the job.",
	"crush": "{a} and {b} keep finding reasons to be in the same room.", "dating": "{a} and {b} are officially seeing each other.",
	"engaged": "{a} and {b} got engaged!", "married": "{a} and {b} got married. Quietly. Tell no one.",
	"feud": "{a} and {b} are not speaking again.", "truce": "{a} and {b} finally buried it, over a plate of food.",
}
const NEGATIVE := ["death", "betrayal", "job_botched", "beat_up", "paid_cop", "witnessed_crime", "hot", "feud"]
const MOODS := {
	"grieving": "(%s is quiet today. Someone close is gone.)", "scared": "(%s keeps glancing at the door.)",
	"impressed": "(%s looks you up and down, pricing the suit.)", "sore": "(%s won't quite meet your eye.)",
	"cheerful": "(%s is in a good mood and it shows.)", "plain": "",
}


static func _st(game) -> Dictionary:
	if not game.facts.has("gossip"):
		game.facts["gossip"] = {"facts": [], "rels": {}, "last_day": game.day, "told": {}, "seq": 0, "imported": 0}
		for r in RELS:
			game.facts["gossip"]["rels"]["%s|%s" % [r[0], r[1]]] = r[2]
	return game.facts["gossip"]

## Start a rumor. source = the first person who knows (default: someone near the event).
static func record(game, kind: String, about: String, source := "", other := "") -> void:
	var st := _st(game)
	st["seq"] += 1
	var known := {}
	known[source if source != "" else ("nicky" if about == "rocco" else about)] = {"day": game.day, "from": ""}
	st["facts"].append({"id": st["seq"], "kind": kind, "about": about, "other": other, "day": game.day, "known": known})
	if st["facts"].size() > 60:
		st["facts"].pop_front()


static var _link_cache := {}   # id -> links, valid only inside one tick() (relationships can change between ticks)

static func links(game, id: String) -> Array:
	if _link_cache.has(id):
		return _link_cache[id]
	var out := _links_build(game, id)
	if _caching:
		_link_cache[id] = out
	return out

static var _caching := false

static func _links_build(game, id: String) -> Array:
	var out: Array = []
	for key in _st(game)["rels"]:
		var p: PackedStringArray = key.split("|")
		var status: String = _st(game)["rels"][key]
		if p[0] == id: out.append([p[1], status])
		elif p[1] == id: out.append([p[0], status])
	var f: String = game.PEOPLE.get(id, {}).get("faction", "")
	if f != "":
		for o in game.PEOPLE:
			if o != id and game.PEOPLE[o].get("faction", "") == f and not _linked(out, o):
				out.append([o, "faction"])
	return out

static func _linked(out: Array, o: String) -> bool:
	for l in out:
		if l[0] == o: return true
	return false

static func status(game, a: String, b: String) -> String:
	var r: Dictionary = _st(game)["rels"]
	return r.get("%s|%s" % [a, b], r.get("%s|%s" % [b, a], ""))


## Catch up on every day since last time: import new events, drift relationships, spread rumors.
static func tick(game) -> void:
	var st := _st(game)
	_import(game, st)
	if int(st["last_day"]) >= game.day:
		return   # already caught up: the common case, every frame a bubble asks
	var d: int = maxi(int(st["last_day"]), game.day - 14)
	_caching = true
	while d < game.day:
		d += 1
		_link_cache.clear()   # drift may change a relationship
		_drift(game, st, d)
		_spread(game, st, d)
	_caching = false
	_link_cache.clear()
	st["last_day"] = game.day

## Chatter events (deaths, betrayals, wins...) become rumors once; your wealth and heat start rumors too.
static func _import(game, st: Dictionary) -> void:
	var ev: Array = Chatter._state(game).get("events", [])
	while st["imported"] < ev.size():
		var e: Dictionary = ev[st["imported"]]
		st["imported"] += 1
		var before: int = game.day
		game.day = e.get("day", before)
		record(game, e["type"], e["who"])
		game.day = before
	for kind in ["rich", "hot"]:
		var recent := false
		for f in st["facts"]:
			if f["kind"] == kind and game.day - f["day"] < 8: recent = true
		var on: bool = game.money >= 200000 if kind == "rich" else (game.facts.has("biz") and float(game.facts.biz.heat) >= 40.0)
		if on and not recent:
			record(game, kind, "rocco")

static func _roll(game, a: String, b: String, d: int, salt: int) -> float:
	return float(hash("%s/%s/%d/%d" % [a, b, d, salt]) % 1000) / 1000.0

static func _drift(game, st: Dictionary, d: int) -> void:
	for key in st["rels"].keys():
		var p: PackedStringArray = key.split("|")
		var s: String = st["rels"][key]
		if _roll(game, p[0], p[1], d, 7) > 0.05:
			continue
		var nxt := ""
		if s in ROMANCE and s != "married": nxt = ROMANCE[ROMANCE.find(s) + 1]
		elif s == "feud": nxt = "truce"
		elif s == "truce" or s == "friend": nxt = "feud" if _roll(game, p[0], p[1], d, 9) < 0.5 else ""
		if nxt == "":
			continue
		st["rels"][key] = nxt
		var before: int = game.day
		game.day = d
		record(game, "feud" if nxt == "feud" else nxt, p[0], p[0], p[1])
		game.day = before

static func _spread(game, st: Dictionary, d: int) -> void:
	for f in st["facts"]:
		if d - f["day"] > MAX_AGE:
			continue
		for h in f["known"].keys():
			for l in links(game, h):
				var o: String = l[0]
				if f["known"].has(o) or not game.PEOPLE.has(o) or not game.people.get(o, {"alive": true}).get("alive", true):
					continue
				if _roll(game, h, o, d, int(f["id"])) < float(LINK_CHANCE.get(l[1], 0.2)):
					f["known"][o] = {"day": d, "from": h}


static func mood(id: String, game) -> String:
	var heat: float = float(game.facts.biz.heat) if game.facts.has("biz") else 0.0
	for e in Chatter._state(game).get("events", []):
		if e["type"] == "death" and game.day - e["day"] <= 6 and Chatter._cares(game, id, e["who"]) and id != "nicky":
			return "grieving"
	if heat >= 50.0 and VOICE.get(id, "wry") in ["nervous", "gossip"]:
		return "scared"
	var rel: int = game.people.get(id, {}).get("rel", 0)
	if rel <= -10: return "sore"
	if game.money >= 200000 and rel < 40: return "impressed"
	if rel >= 40: return "cheerful"
	return "plain"

static func mood_tag(id: String, game) -> String:
	var m := mood(id, game)
	return MOODS[m] % game.person_name(id).split(" ")[0] if m != "plain" else ""


## What this person has heard and not yet told you, in their voice. Marks it told. "" if nothing new.
static func line(id: String, game, rng: RandomNumberGenerator = null) -> String:
	tick(game)
	var st := _st(game)
	var told: Array = st["told"].get(id, [])
	var best := {}
	for f in st["facts"]:
		if not f["known"].has(id) or f["id"] in told or f["about"] == id or f["other"] == id:
			continue
		if game.day - f["known"][id]["day"] > 6 or not TEMPLATES.has(f["kind"]):
			continue
		if best.is_empty() or f["known"][id]["day"] >= best["known"][id]["day"]:
			best = f
	if best.is_empty():
		return ""
	told.append(best["id"])
	st["told"][id] = told
	var w: Dictionary = WRAP[VOICE.get(id, "wry")]
	var r := rng if rng else RandomNumberGenerator.new()
	var a: String = "you" if best["about"] == "rocco" else game.person_name(best["about"])
	var txt: String = TEMPLATES[best["kind"]].replace("{a}", a).replace("{b}", game.person_name(best["other"]) if best["other"] != "" else "someone")
	var open: String = w["open"][r.randi() % w["open"].size()]
	var close: String = w["close"][r.randi() % w["close"].size()]
	var from: String = best["known"][id]["from"]
	var src := "" if from == "" else " (%s told me.)" % game.person_name(from).split(" ")[0]
	var mt := mood_tag(id, game)
	return ((mt + "\n") if mt != "" else "") + open + txt + close + src


## One-line opinion a passer-by mutters as you walk past, from your rumors, money, heat and reputation.
## Deterministic per walker and day, so it doesn't flicker. "" = says nothing (most do not).
static var _bub_day := -1
static var _bub := {}

static func bubble(game, walker: int) -> String:
	if _bub_day != game.day or game.facts.get("gossip", {}).get("seq", 0) != _bub.get("seq", 0):
		_bub = {"seq": game.facts.get("gossip", {}).get("seq", 0)}
		_bub_day = game.day
	if _bub.has(walker):
		return _bub[walker]
	_bub[walker] = _bubble_calc(game, walker)
	return _bub[walker]

static func _bubble_calc(game, walker: int) -> String:
	var h := hash("%d/%d" % [walker, game.day])
	if h % 100 >= 35:
		return ""
	tick(game)
	var pool: Array = []
	for f in _st(game)["facts"]:
		if f["about"] != "rocco" or game.day - f["day"] > MAX_AGE:
			continue
		match f["kind"]:
			"rich": pool += ["Nice suit. Whose money is it?", "That's the guy with all the cash.", "Spare a dollar, Mr. Big?"]
			"hot": pool += ["Cops again on your street, huh?", "Keep walking. Don't look at me.", "That's the guy the cops watch."]
			"beat_up": pool += ["Hey, that's him! The one who beat up Nicky.", "Don't make eye contact."]
			"witnessed_crime": pool += ["I saw nothing. Nothing!", "That's him from the job. Shh."]
			"paid_cop": pool += ["He pays the cops, you know.", "Careful, he owns a detective."]
	var rep := 0.0
	for k in game.reps:
		rep += float(game.reps[k])
	rep /= maxf(1.0, float(game.reps.size()))
	if rep >= 25.0: pool += ["Good morning, sir.", "Respect.", "He's a made man, shh."]
	elif rep <= -15.0: pool += ["There goes trouble.", "I don't like him.", "Hold your wallet."]
	if pool.is_empty():
		return ""
	return pool[(h / 100) % pool.size()]
