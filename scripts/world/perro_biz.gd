class_name PerroBiz
extends RefCounted
## Santo Perro business: how the Made Man business game is let in during the story (biz.campaign) and how Part 2
## starts after each of the four endings. Live only when Game.campaign == "perro". Owner: Business and Part 2 thread.
##
## STORY PERIOD: a mission "biz" step opens a feature (Missions.unlocked). Only the tabs of opened features show.
##   Weekly bills, police raids, rival attacks, random trouble and loan sharks are OFF (quiet), and the day's business
##   income is capped per chapter, so $100 still matters in Chapter 1.
## PART 2: start_part2(ending) swaps to the free-play business. Everything is open, hazards are on, with the ending's own rules:
##   A The Terrace Saint (the Foundation costs money every week), B The King (weekly cut from the four crews, heat),
##   C The Ghost (nothing, hard mode), D The Bookkeeper (peace: nobody attacks you until you attack someone).
## State: biz.campaign, biz.cap_used, biz.p2 = {ending, week, peace, rebel, foundation_owed, ...}; facts.perro.part2 = ending.

const CAPS := [150, 600, 2500, 6000] ## most the business may pay in one day, by chapter 1 to 4. Ch1 is a trailer side hustle (about a mission's pay a day);
## the whole story (about 66 days) cannot earn more than about $150k from it, far under the mansion ($4.5M), yacht ($6.5M) or tower (~$3.6M): a money paywall, not a lock.
## Schedule and reasoning: /mnt/project-files/design/story-business-pacing.md
const ENDINGS := ["A", "B", "C", "D", "E"] ## E = Business Empire: no story, a trailer hustle that grows

## Feature (a Missions "biz" unlock) -> the Business panel tabs it opens.
const TABS := {
	"goods": ["sell", "buy", "report"],
	"hire": ["hire"],
	"fronts": ["fronts"],
	"deliveries": ["van"],
	"club": ["nightlife", "house"],
	"hideout": ["home", "make", "cutaway"],
	"turf": ["turf", "shake"],
	"heat": ["heat", "empire"],
}
## Other names the story files may use for the same feature.
const ALIAS := {"goods": "goods", "sell": "goods", "buy": "goods", "wash": "fronts", "laundering": "fronts", "law": "fronts",
	"vans": "deliveries", "delivery": "deliveries", "nightlife": "club", "casino_back_room": "club", "production": "hideout",
	"crew": "hideout", "carwash": "fronts", "supply": "fronts", "betting": "club", "casino": "casino", "turf_tab": "turf", "heat_page": "heat", "hiring": "hire"}

## First-use lines: who says it, when the feature opens. Texts from the story cast.
const FIRST_USE := {
	"goods": ["kee", "Cigarettes, watches, stereos. That's what the Kings sell. Nothing harder, Moss's rule. Buy low in one block, sell high in the next. I'll check your numbers."],
	"fronts": ["tre", "Money gotta come from somewhere. Dee's dryers take dirty quarters in and give clean ones out. That's laundering. Keep it small and nobody counts."],
	"hire": ["moss", "You can't do it all with two hands. Find people you'd trust with your mama's keys. Then check anyway."],
	"deliveries": ["moss", "Vans move more than your pockets do. Pick a route and a driver. Pick better than the last guy."],
	"club": ["copper", "The back room is where the Marquee actually earns. Come by after midnight. Bring cash and a good memory for names."],
	"hideout": ["moss", "The back of the shop is yours now. Stash it, cook it, count it. Mind who hears the door."],
	"turf": ["kee", "Every block has an owner. I wrote them down. Do not guess from the colours."],
	"heat": ["vaughn", "You are on a list. I wrote it. Keep your corner tidy and we can both go home."],
}


## Second beat per feature: a text a couple of days after it opens, naming the first thing to actually do.
const NUDGE_DAYS := 2
const NUDGE := {
	"goods": ["kee", "Two days and you haven't touched the corner. Open the business (B), Buy a few boxes in one block, Sell in the next. Small is fine."],
	"fronts": ["tre", "Dee's machines are idle. Put a few clean dollars through the Fronts tab so the books look boring."],
	"hire": ["moss", "You still run everything alone. Open Hire and put one kid on the corner so you can be somewhere else."],
	"deliveries": ["moss", "A van sitting still earns nothing. Pick a route in Vans and send it."],
	"club": ["copper", "The Marquee is open after midnight. Open Nightlife and see what the room needs."],
	"hideout": ["moss", "The back room is empty. Open Home or Make and put it to work."],
	"turf": ["kee", "Open Turf. The map shows what each block pays and who wants it."],
	"heat": ["vaughn", "Check the Heat page now and then. I would rather you see it before I do."],
}


static func perro() -> bool:
	return Game.is_perro()


## The ending the player is playing Part 2 from ("" = still in the story).
static func part2() -> String:
	return str(Missions.st().get("part2", "")) if perro() else ""


static func ending(b: Dictionary) -> String:
	return str(b.get("p2", {}).get("ending", part2()))


## True during the story: no bills, raids, rival attacks, trouble or loan sharks.
static func quiet(b: Dictionary) -> bool:
	return perro() and bool(b.get("campaign", false)) and part2() == ""


## Rivals leave you alone: the story, or the Bookkeeper's peace while you have attacked nobody.
static func calm(b: Dictionary) -> bool:
	return quiet(b) or (perro() and bool(b.get("p2", {}).get("peace", false)))


## The tab is held back until its feature opens. Only the story period hides tabs.
static func hidden(tab: String, b: Dictionary) -> bool:
	if not quiet(b):
		return false
	for f in TABS:
		if tab in TABS[f]:
			return not open_feature(f)
	return false


## A feature is open once the story opened it by its own name or by any name in ALIAS ("nightlife" opens the club tabs).
static func open_feature(f: String) -> bool:
	if Missions.unlocked(f):
		return true
	for k: String in ALIAS:
		if ALIAS[k] == f and Missions.unlocked(k):
			return true
	return false


## Money the business may still pay out today. Large when it is not capped.
static func room(b: Dictionary) -> int:
	if not quiet(b):
		return 1 << 40
	var ch := clampi(Game.chapter(), 1, CAPS.size())
	return maxi(0, int(CAPS[ch - 1]) - int(b.get("cap_used", 0)))


static func spend_room(b: Dictionary, amount: int) -> void:
	if quiet(b):
		b.cap_used = int(b.get("cap_used", 0)) + amount


const OVERFLOW := 0.2 ## share of an over-the-cap payout that still arrives (a tapped-out day is a bad day, not a dead one)
const OVERFLOW_MAX := 0.25 ## ...but a day's overflow never passes this share of the cap, so the story's income has a hard ceiling (1.25 x the cap sum)

## True from the first story day until an ending starts Part 2.
static func story() -> bool:
	return perro() and part2() == ""


## Whoever holds today's cap counter: the business once it exists, else a small record of its own (side money before the first hustle).
static func _pool() -> Dictionary:
	var b: Dictionary = Game.facts.get("biz", {})
	if not b.is_empty():
		return b
	if not Game.facts.has("cap0"):
		Game.facts.cap0 = {"cap_used": 0, "day": 0}
	var c: Dictionary = Game.facts.cap0
	if int(c.day) != Game.day:
		c.day = Game.day
		c.cap_used = 0
		c.over_used = 0
	return c


## Every non-mission, non-gambling payout (Game._gain) passes here during the story: side games, gigs, fares, vans, races, boats...
## all share the business's daily cap, so no pile of side hustles can outrun the chapter's pacing. Past the cap only OVERFLOW arrives.
static func limit(amount: int) -> int:
	if amount <= 0 or not story():
		return amount
	var p := _pool()
	var cap: int = int(CAPS[clampi(Game.chapter(), 1, CAPS.size()) - 1])
	var take := mini(amount, maxi(0, cap - int(p.get("cap_used", 0))))
	p.cap_used = int(p.get("cap_used", 0)) + take
	var extra := mini(roundi(float(amount - take) * OVERFLOW), maxi(0, roundi(cap * OVERFLOW_MAX) - int(p.get("over_used", 0))))
	p.over_used = int(p.get("over_used", 0)) + extra
	return take + extra


static func new_day(b: Dictionary) -> void:
	b.cap_used = 0
	b.over_used = 0


## A "biz" step opened a feature: make sure the business exists, and have the cast say how it works.
static func on_unlock(feature: String) -> void:
	if not perro():
		return
	var f: String = ALIAS.get(feature, feature)
	ensure(f)
	var line: Array = FIRST_USE.get(f, [])
	if Missions.flag("biz_closed"):
		return # the day of the fire: no texts, no pop-ups
	if not line.is_empty() and Game.people.has(line[0]):
		Game.send_text(str(line[0]), str(line[1]))


## The business starts with the first feature: biz.campaign = true, trailer, no bills.
static func ensure(_feature := "") -> void:
	if not Game.facts.has("biz"):
		var b := Business.start(false, Game.money)
		b.campaign = true
		b.guide = 4 # the story does the teaching, not the four-step banner
		Game.facts.biz = b
		Game.facts.hideout = "trailer"
		if not Game.text_replied.is_connected(Game._side_reply):
			Game.text_replied.connect(Game._side_reply)


# ---------- the four starts ----------
## Where the player wakes up, what they own, who stayed, what the city thinks. Called from the end card.
static func start(ending_id: String) -> bool:
	if not ending_id in ENDINGS or not perro():
		return false
	var e := ending_id
	var s := Missions.st()
	s.part2 = e
	s.ended = true
	var free := e == "C" or e == "E"
	var cash: int = {"A": 15000, "B": 60000, "C": 40, "D": 25000, "E": 300}[e]
	var store: int = {"A": 1, "B": 2, "C": 0, "D": 1, "E": 0}[e]
	Game.money = cash
	Game.owns_gang = true
	Game.facts.start_score = cash
	Game.facts.intro_seen = true
	# the business: kept from the story if it exists, else made fresh
	var old: Dictionary = Game.facts.get("biz", {})
	var b := Business.start(store >= 2, cash)
	if not old.is_empty():
		b = old
		b.storage = store
		b.debt = 0
		b.heat = 0.0
	b.storage = store
	b.campaign = true
	b.guide = 4
	b.cap_used = 0
	b.p2 = {"ending": e, "week": 0, "peace": e == "D", "rebel": "", "owed": 0, "paid_weeks": 0, "resent": 0}
	Game.facts.biz = b
	Game.facts.hideout = "warehouse" if store >= 2 else "trailer"
	Game.vehicle = "sedan" if e == "B" else "beater"
	if e == "E":
		b.p2.peace = true # a soft first fortnight: rivals ignore a trailer hustler until you are worth noticing
	if not Game.vehicle in Cars.garage(Game):
		Cars.garage(Game).append(Game.vehicle)
	# people: Dice and Kee come with A, B (cold) and D (Kee only). C is alone.
	Game.crew = Crew.new()
	var crew_ids: Array = {"A": ["dice", "kee"], "B": ["dice", "kee"], "C": [], "D": ["kee"], "E": ["kee"]}[e]
	if e == "A" and Missions.flag("pudge_ally"):
		crew_ids.append("pudge")
	for id in crew_ids:
		if Game.people.has(id) and Game.people[id].alive:
			Game.crew.hire_known(id)
	# the laundromat is yours in A, B and D
	if not free:
		var fx := Fronts.st(b)
		fx.fronts["laundromat"] = {"lvl": 1, "name": "Dee's Laundromat", "shut": -1, "bld": false, "guard": false, "bought": Game.day, "kind": "laundromat"}
		if e == "A" and Missions.flag("soup_restaurant"):
			fx.fronts["pizzeria"] = {"lvl": 1, "name": "Soup's Oxtail", "shut": -1, "bld": false, "guard": false, "bought": Game.day, "kind": "pizzeria"}
	_set_turf(b, e)
	Game._set_chapter(5)
	Game.remember(START_MEMORY[e])
	var spot: String = START_PLACE[e]
	Game.player_tile = City.new().places[spot].door
	Game.location = ""
	Game._set_job(START_JOB[e][0], START_JOB[e][1], "home", "")
	Game.save_game()
	return true


const START_PLACE := {"A": "rec", "B": "bank_mercantile", "C": "arms", "D": "bank_mercantile", "E": "home"}
const START_MEMORY := {
	"A": "Gave the $45 million to the blocks. The Rec Center back room is yours now.",
	"B": "Took the $45 million and held it. The Cistern Bank office, a white suit, four crews who pay.",
	"C": "Burned it and left. A year on, a bus, $40 and a bag.",
	"D": "Gave it back. Nobody won. The Cistern, alone, and a very quiet year.",
	"E": "A trailer, $300 and a plan. Nobody in the Terrace knows your name yet.",
}
const START_JOB := {
	"A": ["The Foundation", "Run the Terrace from the Rec Center back room. The Price Foundation needs money every week. Press B for the business."],
	"B": ["The King of the Perro", "Four crews pay you. They hate it. Keep them paid, keep them scared. Press B for the business."],
	"C": ["One more year", "El Triangulo holds the Terrace. You have $40 and a bag. Start with whatever is on the street. Press B for the business."],
	"E": ["Business Empire", "Build it from the trailer: buy low, sell high, hire a kid, wash the money, take blocks. Press B for the business."],
	"D": ["The Bookkeeper's peace", "The five crews keep the peace while nobody attacks anyone. Press B for the business."],
}


## Who owns the districts when Part 2 opens.
static func _set_turf(b: Dictionary, e: String) -> void:
	var t := Turf.state(b)
	for k in t.districts:
		var d: Dictionary = t.districts[k]
		match e:
			"C": # El Triangulo holds the Terrace
				if k == "J":
					d.owner = "hernandez"
					d.hold = 60
			"A": # the four crews lost their war chests: weak
				pass
	# crew strength after the ending
	var power: int = {"A": 20, "B": 55, "C": 55, "D": 40, "E": 30}[e]
	for g in RivalAI.gangs(Game):
		RivalAI._set_power(b, g, power)
	var g := Turf.rel(b)
	match e:
		"A":
			g.change("you", "ocampo", 30)
			g.change("you", "hernandez", -10)
		"B":
			for gid in ["romano", "hernandez", "kim", "ocampo"]:
				g.change("you", gid, -25)
			b.heat = 45.0
		"C":
			for gid in ["romano", "kim", "ocampo", "hernandez"]:
				g.change("you", gid, -10)
		"D":
			for gid in ["romano", "kim", "ocampo", "hernandez"]:
				g.change("you", gid, 10)
	Turf._save_rel(b, g)


# ---------- the weekly rules of each ending ----------
const B_CUT := 1000 ## each of the four crews pays this a week
const D_FEE := 800 ## the Bookkeeper's weekly fee
const FOUNDATION := 1500 ## what the Price Foundation needs each week in ending A
const GANGS := ["romano", "hernandez", "kim", "ocampo"]


## Ending C pays no one and owes no one: its weeks are quiet, in the Ghost's voice.
const GHOST_WEEKS := [
	"Nobody called this week. Nobody knows your number, and you are starting to like that.",
	"Dice waved from across the street and kept walking. You waved back. That was the whole conversation.",
	"A stranger asked if you were the guy from the Cistern. You said no. He believed you.",
	"Lisa's rent got paid by an envelope with no name on it. She knows. She never says.",
]
## One extra line in the first morning report of each ending.
const FIRST_WEEK := {
	"A": "First week: the Foundation's phone rang forty times. Lisa wrote the list on the back of a menu. It is a long list.",
	"B": "First week: four crews, four envelopes, and not one hello. Kee counted it twice and left without a word.",
	"C": "First week: forty dollars and a bag. The Terrace looks different when nobody is looking at you.",
	"E": "First week: a trailer, a cheap car and a corner. Everybody starts somewhere. Buy low, sell high, and put your first kid on the street.",
	"D": "First week: the book is open on your desk. Everybody is at peace. Nobody is sure for how long.",
}


## Called once a week from Business.end_day in Part 2. Returns lines for the morning report.
static func week(b: Dictionary, game: Node, _rng: RandomNumberGenerator) -> String:
	if part2() == "" or not b.has("p2"):
		return ""
	var p: Dictionary = b.p2
	p.week = int(p.week) + 1
	var out: Array = []
	match str(p.ending):
		"A":
			var need := FOUNDATION
			if game.money >= need:
				game._cash(-need, "The Price Foundation")
				p.paid_weeks = int(p.paid_weeks) + 1
				p.owed = 0
				game._gain(0, 1, "The Foundation feeds the block")
				out.append("The Price Foundation: $%s out this week. The block ate, the clinic opened. Respect up." % Retro.fmt(need))
			else:
				p.owed = int(p.owed) + 1
				out.append("The Foundation could not be paid. Lisa covers the rent and says nothing, which is worse. (%d weeks short)" % int(p.owed))
				if int(p.owed) >= 3:
					Turf._change(b, "jackson", -10)
					game._rep("jackson", -5)
					out.append("The Rec Center cut its hours. The Terrace is asking where the money went.")
		"B":
			var payers: Array = GANGS.filter(func(g): return g != str(p.rebel))
			var cut := B_CUT * payers.size()
			p.resent = int(p.resent) + 1
			if cut > 0:
				game._cash(cut, "Weekly cut from the four crews")
				out.append("The crews' weekly cut: $%s. Nobody smiled." % Retro.fmt(cut))
			b.heat = float(b.heat) + 2.0
			if int(p.resent) >= 6 and str(p.rebel) == "":
				p.rebel = "kim"
				var nm: String = game.FACTIONS[p.rebel].name if game.FACTIONS.has(p.rebel) else str(p.rebel)
				Turf._change(b, str(p.rebel), -40)
				out.append("REBELLION: %s stopped paying. The first war is theirs to start." % nm)
		"D":
			game._cash(D_FEE, "The Bookkeeper's fee")
			out.append("The Bookkeeper's fee: $%s. The peace is kept." % Retro.fmt(D_FEE))
			if not bool(p.peace):
				out.append("The peace is gone. All four crews are watching you.")
		"E":
			if bool(p.peace) and int(p.week) >= 3:
				p.peace = false
				out.append("Word got around. The four crews know your name now, and they are not sending flowers.")
			if game.money < 50 and not b.has("ending"):
				p.broke = int(p.get("broke", 0)) + 1
				out.append("Broke again. (%d of 3 weeks) Sell stock, call in a favour, do anything." % int(p.broke))
				if int(p.broke) >= 3:
					b.ending = "bankrupt"
					game.record_finish(Endgame.PATHS.bankrupt.title)
					out.append("ENDING: Bankrupt.")
			else:
				p.broke = 0
		"C":
			out.append(GHOST_WEEKS[(int(p.week) - 1) % GHOST_WEEKS.size()])
	if int(p.week) == 1 and FIRST_WEEK.has(str(p.ending)):
		out.append(FIRST_WEEK[str(p.ending)])
	return "\n".join(out)


## Every morning (all periods). The deal with Papa Copper (flag marquee_deal = "take") pays a small cut now and costs later.
static func daily(b: Dictionary, game: Node) -> String:
	if not perro():
		return ""
	_nudges(b, game)
	if Missions.flag("biz_closed") or str(Missions.flag("marquee_deal")) != "take":
		return ""
	var pay := mini(250, room(b))
	if pay > 0:
		spend_room(b, pay)
		game._cash(pay, "Papa Copper's cut")
	if part2() != "" and game.day % 7 == 0:
		game._cash(-mini(game.money, 1200), "Papa Copper wants a favour back")
		return "Papa Copper's collector came by. The favour is $1,200 this week."
	return ""


## The player attacked a rival crew: in D that ends the peace for good. All four turn on you.
static func attacked(b: Dictionary, gang: String) -> String:
	if not perro() or not b.has("p2") or not bool(b.p2.get("peace", false)):
		return ""
	b.p2.peace = false
	var g := Turf.rel(b)
	for gid in GANGS:
		g.change("you", gid, -30)
	Turf._save_rel(b, g)
	Game.remember("Broke the Bookkeeper's peace by going after %s. All four crews know it." % str(Game.FACTIONS.get(gang, {}).get("name", gang)))
	return "You broke the peace. Every crew in the city heard it before you hung up."


## A feature that opened NUDGE_DAYS ago and was never used gets one reminder text. b.opened = {feature: day}, b.nudged = [features].
static func _nudges(b: Dictionary, game: Node) -> void:
	if Missions.flag("biz_closed"):
		return
	var opened: Dictionary = b.get("opened", {})
	var done: Array = b.get("nudged", [])
	for f: String in NUDGE:
		if not open_feature(f) or f in done:
			continue
		if not opened.has(f):
			opened[f] = int(game.day)
			continue
		if int(game.day) - int(opened[f]) >= NUDGE_DAYS and not _used(b, f):
			done.append(f)
			if game.people.has(NUDGE[f][0]):
				game.send_text(str(NUDGE[f][0]), str(NUDGE[f][1]))
		elif _used(b, f):
			done.append(f)
	b.opened = opened
	b.nudged = done


## Has the player done anything with this feature yet? Goods: any sale or stock. Others: the story keeps its own record in b.used.
static func _used(b: Dictionary, f: String) -> bool:
	if f in b.get("used", []):
		return true
	if f == "goods":
		return int(b.get("sold_total", 0)) > 0 or not b.get("lots", []).is_empty()
	if f == "hire":
		return Game.crew != null and Game.crew.members.size() > 0
	return false


## Called by the panels when a tab's action is done once ("fronts", "deliveries" ...); stops that feature's nudge.
static func mark_used(b: Dictionary, f: String) -> void:
	var u: Array = b.get("used", [])
	if not f in u:
		u.append(f)
	b.used = u
