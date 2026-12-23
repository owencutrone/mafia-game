class_name Campaign
extends RefCounted
## Part 2 campaign layer: rank ladder, long-term objectives, side goals, weekly goals.
## Nothing here changes the economy; it only reads state and pays small cash bonuses.
## State: biz.camp = {rank, done:[ids], cool_weeks, last_cash, week_gain, goal:{...}, goal_offer:{...}, goals_done, goals_missed}.
## Called weekly from Turf.week (before Endgame). Weekly goals arrive as phone texts you can accept or pass.

const RANKS := [
	{"id": "associate", "name": "Associate", "need": {}},
	{"id": "soldier", "name": "Soldier", "need": {"crew": 2, "cash": 30000}},
	{"id": "capo", "name": "Capo", "need": {"crew": 3, "turf": 1, "props": 1}},
	{"id": "underboss", "name": "Underboss", "need": {"crew": 4, "turf": 3, "cash": 200000}},
	{"id": "boss", "name": "Boss", "need": {"turf": 4, "props": 2, "place": 3}},
	{"id": "city_boss", "name": "Boss of the City", "need": {"turf": 5, "cash": 500000, "place": 1}},
]
const NEED_NAMES := {"clubs": "clubs owned", "tower_floors": "tower floors let", "tower_open": "tower open", "mayor_wins": "elections won", "mayor_office": "your mayor in office", "crew": "crew", "cash": "cash", "turf": "districts", "props": "properties", "place": "standing (top N)"}

## Long-term objectives. "path" ties an objective to one of the eight endings.
const OBJECTIVES := [
	{"id": "corner", "title": "First Corner", "desc": "Hold 1 district.", "need": {"turf": 1}, "reward": 5000},
	{"id": "four_walls", "title": "Four Walls", "desc": "Own a property.", "need": {"props": 1}, "reward": 3000},
	{"id": "full_table", "title": "A Full Table", "desc": "Have 5 crew alive.", "need": {"crew": 5}, "reward": 6000},
	{"id": "handshake", "title": "Handshakes", "desc": "Make a deal with a rival gang.", "need": {"deals": 1}, "reward": 4000},
	{"id": "fat_wallet", "title": "Fat Wallet", "desc": "Hold $250,000 in cash.", "need": {"cash": 250000}, "reward": 10000},
	{"id": "on_top", "title": "On Top", "desc": "Rank first among families for 4 weeks running.", "need": {"top_weeks": 4}, "reward": 0, "path": "top_family"},
	{"id": "six_corners", "title": "Six Corners", "desc": "Control 6 districts.", "need": {"turf": 6}, "reward": 0, "path": "kingpin"},
	{"id": "nest_egg", "title": "Nest Egg", "desc": "Have $1,000,000 and no open case.", "need": {"cash": 1000000, "clean": 1}, "reward": 0, "path": "retire"},
	{"id": "runaway", "title": "Runaway Fund", "desc": "Survive two raids and keep $400,000.", "need": {"raids": 2, "cash": 400000}, "reward": 0, "path": "escape"},
	{"id": "skyline", "title": "The Skyline", "desc": "Open your tower with 4 floors let.", "need": {"tower_floors": 4, "tower_open": 1}, "reward": 0, "path": "skyline"},
	{"id": "nightlife", "title": "Nightlife Empire", "desc": "Own all three clubs.", "need": {"clubs": 3}, "reward": 0, "path": "nightlife"},
	{"id": "city_hall", "title": "Own City Hall", "desc": "Get your candidate elected mayor twice.", "need": {"mayor_wins": 2, "mayor_office": 1}, "reward": 0, "path": "city_hall"},
]
## Side goals (not needed for any ending). Checked as streaks or one-week results.
const CHALLENGES := [
	{"id": "ghost", "title": "Ghost Month", "desc": "Keep heat under 25 for 4 weeks running.", "need": {"cool_weeks": 4}, "reward": 15000},
	{"id": "big_week", "title": "Big Week", "desc": "Gain $30,000 in cash in a single week.", "need": {"week_gain": 30000}, "reward": 8000},
	{"id": "iron_hand", "title": "Iron Hand", "desc": "Hold 3 districts with no open case.", "need": {"turf": 3, "clean": 1}, "reward": 12000},
]
## Weekly goals. contact = who texts you. kind: gain (cash up N), cool (heat under N at week end),
## turf (hold N+ districts), crew (N+ crew), calm (no raid this week). risk is the word shown.
const GOALS := [
	{"contact": "tony", "kind": "gain", "n": 15000, "risk": "Medium", "reward": 4000,
		"ask": "Numbers, kid. Put $15,000 more in the till by next Sunday. How you do it is up to you.",
		"win": "That's real money. The envelope's yours.", "lose": "Nothing? Next week then. Count better."},
	{"contact": "tony", "kind": "gain", "n": 40000, "risk": "High", "reward": 15000,
		"ask": "Big ask. $40,000 up this week. Hit the fence, run the contracts, whatever. The bigger the number, the louder the street.",
		"win": "Four grand. Now I'm nervous about you. Good nervous.", "lose": "Too big a swing. No shame. Some shame."},
	{"contact": "sal", "kind": "turf", "n": 2, "risk": "Medium", "reward": 6000,
		"ask": "I want to hear you hold 2 districts by Sunday. Buy a quiet corner or push in. Your call, but pick the cheap blood.",
		"win": "Two corners. Your mother would be proud. Mine would've asked about the cannoli.", "lose": "Still two short? Patience is also a weapon."},
	{"contact": "sal", "kind": "turf", "n": 4, "risk": "High", "reward": 20000,
		"ask": "Four districts by Sunday. Don't make me sound like a prophet and then miss.",
		"win": "Four. Say it out loud, it sounds like a country.", "lose": "Four was a lot. Try again when you've got the guys."},
	{"contact": "frankie", "kind": "crew", "n": 3, "risk": "Low", "reward": 3000,
		"ask": "Nephew, I know a guy who knows a guy. Get 3 on your crew by Sunday. Then we do a hearse ride. Don't ask.",
		"win": "THREE! I told everybody. Even the hearse is proud.", "lose": "Short a man? I volunteer. I'm very good at standing."},
	{"contact": "frankie", "kind": "crew", "n": 5, "risk": "Medium", "reward": 9000,
		"ask": "Five guys at your table. A real crew. I'll bring the folding chairs.",
		"win": "Five! That's a poker game and a funeral at the same time.", "lose": "Four's a good start. Five's a table. Hire carefully."},
	{"contact": "joey", "kind": "cool", "n": 30, "risk": "Low", "reward": 5000,
		"ask": "Phone one says keep the heat under 30 by Sunday. Phone two says the same. We never agree, so it must be right.",
		"win": "Cool as a freezer. I told both phones.", "lose": "Too hot. Go easy, or pay someone to lose a file."},
	{"contact": "joey", "kind": "calm", "n": 0, "risk": "Medium", "reward": 7000,
		"ask": "No raids this week. Not a one. I've got a bad feeling and a second phone that agrees.",
		"win": "Quiet week. Suspiciously quiet. Enjoy it.", "lose": "They raided. I'd say I told you, but I told the wrong phone."},
	{"contact": "angie", "kind": "gain", "n": 25000, "risk": "Medium", "reward": 7000,
		"ask": "Hey. Make 2,500 this week and I'll let you drive my car. That is not a joke. Hug incoming either way.",
		"win": "You did it! Brace yourself. (Hug.)", "lose": "Aww. Hug anyway?"},
]

## Santo Perro games: the same goals, same order, asked by the new cast in their own voices.
const PERRO_GOALS := [
	{"contact": "dice", "ask": "Numbers, Shawn. Put $15,000 more in the till by Sunday. How is your business.",
		"win": "That's real money. The envelope is yours.", "lose": "Nothing? Next week then. Count better."},
	{"contact": "dice", "ask": "Big ask. $40,000 up this week. Run the contracts, hit the fence, whatever. The bigger the number, the louder the street.",
		"win": "Forty. Now I'm nervous about you. Good nervous.", "lose": "Too big a swing. No shame. Some shame."},
	{"contact": "moss", "ask": "I want to hear you hold 2 districts by Sunday. Buy a quiet corner or push in. Pick the cheap blood.",
		"win": "Two corners. Mama Edie would be proud.", "lose": "Still two short? Patience is also a weapon."},
	{"contact": "moss", "ask": "Four districts by Sunday. Don't make me sound like a prophet and then miss.",
		"win": "Four. Say it out loud, it sounds like a country.", "lose": "Four was a lot. Try again when you've got the people."},
	{"contact": "aunt_dee", "ask": "Baby, get 3 on your crew by Sunday. I'll bring the food. Don't ask.",
		"win": "THREE! I told the whole block.", "lose": "Short a person? I volunteer. I'm very good at standing."},
	{"contact": "aunt_dee", "ask": "Five people at your table. A real crew. I'll bring the folding chairs.",
		"win": "Five! That's a card game and a church supper at once.", "lose": "Four is a start. Five is a table. Hire carefully."},
	{"contact": "pudge", "ask": "Keep the heat under 30 by Sunday. I looked it up. Twice.",
		"win": "Cool as a freezer. I knew it.", "lose": "Too hot. Go easy, or pay someone to lose a file."},
	{"contact": "pudge", "ask": "No raids this week. Not a one. I've got a bad feeling and a second opinion that agrees.",
		"win": "Quiet week. Suspiciously quiet. Enjoy it.", "lose": "They raided. I'd say I told you, but I said it quietly."},
	{"contact": "kee", "ask": "Make 2,500 this week and I'll let you buy me lunch. That is not a joke.",
		"win": "You did it! Lunch is on you.", "lose": "Aww. Lunch anyway?"},
]

## Goal i for this game: the Made Man row, or its Santo Perro voice.
static func _gd(game: Node, i: int) -> Dictionary:
	var gd: Dictionary = GOALS[i]
	if game.is_perro():
		gd = gd.duplicate()
		gd.merge(PERRO_GOALS[i], true)
	return gd


# ---------- state ----------
static func state(b: Dictionary) -> Dictionary:
	if not b.has("camp"):
		b.camp = {"rank": 0, "done": [], "cool_weeks": 0, "last_cash": -1, "week_gain": 0, "goal": {}, "goal_offer": {},
			"goals_done": 0, "goals_missed": 0, "base": {}}
	return b.camp

## Everything the rules read, in one place.
static func metrics(b: Dictionary, game: Node) -> Dictionary:
	var c := state(b)
	var place := 99
	var st := RivalAI.standings(b, game)
	for i in st.size():
		if st[i][0] == "you":
			place = i + 1
	return {"crew": game.crew.alive_ids().size() if game.crew != null else 0, "cash": game.money,
		"turf": Turf.yours(b).size(), "props": Property.owned(game).size(),
		"deals": Turf.state(b).deals.size(), "top_weeks": int(b.get("top_weeks", 0)),
		"raids": int(HeatCase.case(b).raids),
		"clubs": Nightclub.mine(b).size(), "tower_floors": Endgame.tower_floors(b), "tower_open": 1 if bool(Tower.tw(b).open) else 0,
		"mayor_wins": int(Politics.pol(b).wins), "mayor_office": 1 if bool(Politics.pol(b).office) else 0, "clean": 1 if HeatCase.stage(b) == 0 else 0,
		"place": place, "heat": float(b.heat), "cool_weeks": int(c.cool_weeks), "week_gain": int(c.week_gain)}

static func met(need: Dictionary, m: Dictionary) -> bool:
	for k in need:
		if k == "place":
			if int(m.place) > int(need.place):
				return false
		elif int(m.get(k, 0)) < int(need[k]):
			return false
	return true

## Short "have/need" text for one requirement list, e.g. ["crew 2/3", ...] (done ones marked).
static func progress_lines(need: Dictionary, m: Dictionary) -> Array:
	var out := []
	for k in need:
		var nm: String = NEED_NAMES.get(k, k.replace("_", " "))
		if k == "place":
			out.append("%s: #%d of top %d" % [nm, int(m.place), int(need.place)])
		elif k == "clean":
			out.append("no open case: %s" % ("yes" if int(m.clean) == 1 else "not yet"))
		else:
			out.append("%s: %d / %d" % [nm, mini(int(m.get(k, 0)), int(need[k])), int(need[k])])
	return out

static func rank_index(b: Dictionary) -> int:
	return int(state(b).rank)

static func rank_name(b: Dictionary) -> String:
	return RANKS[rank_index(b)].name

## The next rank's requirements, or {} at the top.
static func next_rank(b: Dictionary) -> Dictionary:
	var i := rank_index(b) + 1
	return RANKS[i] if i < RANKS.size() else {}


# ---------- weekly ----------
## Returns lines for the weekly report. rng picks next week's goal.
static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> Array:
	var out := []
	var c := state(b)
	var cash: int = game.money
	c.week_gain = 0 if int(c.last_cash) < 0 else cash - int(c.last_cash)
	c.last_cash = cash
	# Ghost Month needs a business that is actually earning: sitting idle at heat 0 must not pay $15k
	if float(b.heat) >= 25.0:
		c.cool_weeks = 0
	elif int(c.week_gain) >= 1000:
		c.cool_weeks = int(c.cool_weeks) + 1
	var m := metrics(b, game)
	# resolve this week's goal
	var g: Dictionary = c.goal
	if not g.is_empty():
		var gd: Dictionary = _gd(game, int(g.idx))
		if _goal_met(gd, g, m, b):
			game._cash(int(gd.reward), "Bonus from %s" % game.person_name(gd.contact))
			c.goals_done = int(c.goals_done) + 1
			game.send_text(gd.contact, gd.win + " (+$%s)" % Retro.fmt(int(gd.reward)))
			out.append("Goal met: %s paid $%s." % [game.person_name(gd.contact), Retro.fmt(int(gd.reward))])
		else:
			c.goals_missed = int(c.goals_missed) + 1
			game.send_text(gd.contact, gd.lose)
			out.append("Goal missed for %s. No penalty." % game.person_name(gd.contact))
		c.goal = {}
	# objectives and challenges
	for list in [OBJECTIVES, CHALLENGES]:
		for o in list:
			if o.id in c.done or not met(o.need, m):
				continue
			c.done.append(o.id)
			var tag := "Challenge" if list == CHALLENGES else "Objective"
			if int(o.reward) > 0:
				game._cash(int(o.reward), "%s: %s" % [tag, o.title])
			game.remember("%s done: %s." % [tag, o.title])
			out.append("%s done: %s%s." % [tag, o.title, " (+$%d)" % int(o.reward) if int(o.reward) > 0 else ""])
	# promotion (one step a week)
	var ni := rank_index(b) + 1
	if ni < RANKS.size() and met(RANKS[ni].need, metrics(b, game)):
		c.rank = ni
		game.remember("Promoted to %s." % RANKS[ni].name)
		game.send_text("sal", "I hear they call you %s now. Don't let it go to your head. Let it go to your wallet." % RANKS[ni].name)
		out.append("PROMOTED: %s." % RANKS[ni].name)
	# next goal offer (picked by rank so asks fit the player)
	_offer(b, game, rng)
	return out

static func _goal_met(gd: Dictionary, g: Dictionary, m: Dictionary, b: Dictionary) -> bool:
	match gd.kind:
		"gain": return int(m.cash) - int(g.base_cash) >= int(gd.n)
		"cool": return float(m.heat) < float(gd.n)
		"turf": return int(m.turf) >= int(gd.n)
		"crew": return int(m.crew) >= int(gd.n)
		"calm": return int(m.raids) == int(g.base_raids)
	return false

## Offer a goal that is not already satisfied and not far above the player's current level.
static func _offer(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> void:
	var c := state(b)
	var m := metrics(b, game)
	var pool := []
	for i in GOALS.size():
		var cand: Dictionary = _gd(game, i)
		var skip := false
		if cand.kind in ["turf", "crew"]:
			skip = int(m[cand.kind]) >= int(cand.n) or int(m[cand.kind]) + 2 < int(cand.n)
		elif cand.kind == "cool":
			skip = float(m.heat) < float(cand.n) - 10.0
		var who: Dictionary = game.people.get(cand.contact, {})
		if skip or not who.get("alive", true):
			continue
		pool.append(i)
	if pool.is_empty():
		c.goal_offer = {}
		return
	var idx: int = pool[rng.randi() % pool.size()]
	c.goal_offer = {"idx": idx}
	var gd: Dictionary = _gd(game, idx)
	game.send_text(gd.contact, "%s (Risk: %s, bonus $%s.)" % [gd.ask, gd.risk, Retro.fmt(int(gd.reward))], [
		{"key": "goal_yes", "label": "I'm in.", "reply": "Good. Sunday I check."},
		{"key": "goal_no", "label": "Not this week.", "reply": "Fine. The offer walks when I do."}])

## Phone reply hook: Game.text_replied(id, key).
static func replied(b: Dictionary, game: Node, key: String) -> void:
	var c := state(b)
	if key == "goal_yes" and not c.goal_offer.is_empty():
		var m := metrics(b, game)
		c.goal = {"idx": int(c.goal_offer.idx), "base_cash": int(m.cash), "base_raids": int(m.raids)}
		c.goal_offer = {}
	elif key == "goal_no":
		c.goal_offer = {}

## One-line text for the active or offered goal, for the dashboard.
static func goal_line(b: Dictionary, game: Node) -> String:
	var c := state(b)
	if not c.goal.is_empty():
		var gd: Dictionary = _gd(game, int(c.goal.idx))
		return "%s wants: %s (%s risk, +$%s)" % [game.person_name(gd.contact), gd.ask.split(".")[0] + ".", gd.risk, Retro.fmt(int(gd.reward))]
	if not c.goal_offer.is_empty():
		return "Open offer from %s. Answer the text on your phone." % game.person_name(_gd(game, int(c.goal_offer.idx)).contact)
	return "No goal this week. Next one comes Sunday."
