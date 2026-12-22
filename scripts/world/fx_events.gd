class_name FxEvents
extends RefCounted
## Event deck for the legit side: one decision at a time (biz.fx.pending), every option has a trade-off,
## and nothing punishes without a way out. Effects are data: cash, scr (scrutiny), heat, case, dirty, shut (days), rep, respect.
## An option with "p" succeeds with that chance, otherwise applies "f" with message "fm".

const EVENTS := [
	{"id": "audit", "need": "", "title": "The taxman cometh",
		"text": "An auditor from the revenue office sits in your front's office with a thermos and a bad attitude. He wants to see every receipt.",
		"opts": [
			{"t": "Hand over the books and pay the fine", "d": {"cash": -12000, "scr": -45}, "m": "He finds enough to fine you and not enough to charge you. Scrutiny drops."},
			{"t": "Bribe the auditor ($20000)", "d": {"cash": -20000, "scr": -55}, "p": 0.6, "f": {"scr": 5, "case": 8, "charge": 2}, "m": "He leaves with a thicker wallet and a thinner report.", "fm": "He writes down your offer. The bribe is now a charge."},
			{"t": "Let the lawyer handle it", "d": {"cash": -8000, "scr": -20}, "p": 0.55, "lawyer": true, "f": {"scr": -10, "charge": 2}, "m": "Your lawyer buries him in paperwork. He goes away tired.", "fm": "Your lawyer lost. Tax evasion charge."},
			{"t": "Cook the books overnight", "d": {"scr": -35}, "p": 0.5, "acct": true, "f": {"scr": 10, "charge": 3}, "m": "Your accountant works until dawn. The numbers sing.", "fm": "The cooked books don't match the bank. That's fraud."}]},
	{"id": "inspector", "need": "pizzeria", "title": "Health inspector at the pizzeria",
		"text": "A health inspector found a suspicious crate in the walk-in freezer. It's not pizza.",
		"opts": [
			{"t": "Offer free pizza for a year", "d": {"cash": -3000, "scr": -2}, "m": "He leaves with a stack of coupons and no report."},
			{"t": "Close for two days and scrub it", "d": {"shut": 2, "scr": -4, "heat": -3}, "m": "Two days of bleach and bad language. Spotless."},
			{"t": "Pay the fine and argue", "d": {"cash": -5000, "scr": 4}, "m": "He grins and writes a big number. Your name is in a file."}]},
	{"id": "celebrity", "need": "pizzeria", "title": "A famous winger eats at your pizzeria",
		"text": "Cousin Dario's pro hockey teammate walks in for a pie. Somebody asks for a photo.",
		"opts": [
			{"t": "Comp the table and take the photo", "d": {"cash": -1500, "rep": 6, "respect": 1}, "m": "The photo goes on the wall. Business booms for a week."},
			{"t": "Charge him double, he can afford it", "d": {"cash": 4000, "rep": -3}, "m": "He pays and tweets about it. Mixed reviews."}]},
	{"id": "laundromat_socks", "need": "laundromat", "title": "The Great Sock Theft",
		"text": "Someone has been stealing single socks from your laundromat. Customers are in an uproar. Mrs. Kowalczyk says it's a rival laundromat.",
		"opts": [
			{"t": "Put up cameras ($2500)", "d": {"cash": -2500, "rep": 3}, "m": "The thief is a raccoon. A very large raccoon. Customers love the story."},
			{"t": "Post a reward for the sock thief", "d": {"cash": -1000, "respect": 1}, "m": "Kids bring you 400 socks. You now sell socks. It's a thing."},
			{"t": "Ignore it", "d": {"rep": -5}, "m": "Mrs. Kowalczyk tells everyone. Tough crowd."}]},
	{"id": "vending_jackpot", "need": "vending", "title": "Vending machine jackpot",
		"text": "Somebody pried open one of your machines and left $6,000 in quarters. And a note: \"sorry, was just hungry\".",
		"opts": [
			{"t": "Keep the quarters (washes clean)", "d": {"cash": 6000, "dirty": -3000}, "m": "Quarters are quarters. Exactly the story you needed."},
			{"t": "Find the thief and offer a job", "d": {"respect": 2, "cash": -1000}, "m": "He's a decent kid. He'll fill machines now."}]},
	{"id": "carwash_cop", "need": "carwash", "title": "A cop's car, full of evidence",
		"text": "Your washers found something in a police cruiser's back seat that someone sure would want back.",
		"opts": [
			{"t": "Return it with a smile", "d": {"scr": -6, "heat": -6}, "m": "The officer is very grateful. Heat falls."},
			{"t": "Keep it, you never know", "d": {"case": 6, "dirty": 0, "cash": 5000}, "m": "It turns out to be worth $5000 to a collector. And one more reason for Detective Brennan to hate you."}]},
	{"id": "funeral_mixup", "need": "funeral", "title": "The wrong guest of honor",
		"text": "The funeral home has two services at once. One casket was meant for a bookie. The other, an old nun. The nun's family is mourning the bookie.",
		"opts": [
			{"t": "Quietly swap them", "d": {"cash": -2000, "rep": 2}, "p": 0.7, "f": {"rep": -8, "scr": 6}, "m": "Nobody noticed. The nun gets a proper send-off.", "fm": "They noticed. It's in the paper."},
			{"t": "Offer the family a free funeral", "d": {"cash": -6000, "rep": 4, "respect": 2}, "m": "They cry, forgive you and tell all their friends you're a class act."}]},
	{"id": "club_vip", "need": "nightclub", "title": "VIP night at the club",
		"text": "A city councilman wants a private room tonight. He brought friends. Nobody on the guest list seems to have names.",
		"opts": [
			{"t": "Roll out the red carpet ($4000)", "d": {"cash": -4000, "scr": -10, "rep": 4}, "m": "He leaves happy. He owes you one now."},
			{"t": "Take photos and be nice about it", "d": {"cash": -2000, "scr": -3, "dirty": 0, "rev": 0}, "m": "The photos sit in a safe, just in case."},
			{"t": "Turn him away, you don't need him", "d": {"scr": 5, "respect": 1}, "m": "Respect for the principle. He is now an enemy with a pen."}]},
	{"id": "club_karaoke", "need": "nightclub", "title": "Karaoke night gets out of hand",
		"text": "Uncle Frankie took the mic and refuses to give it back. He's on his seventh Sinatra song. Half the club is crying.",
		"opts": [
			{"t": "Let him sing (best night in months)", "d": {"cash": 3500, "rep": 3, "respect": 1}, "m": "The crowd goes wild. Tips overflow. Somebody proposes."},
			{"t": "Gently escort him out", "d": {"cash": -500}, "m": "He says he'll be back. Everyone knows he will."}]},
	{"id": "freight_customs", "need": "freight", "title": "Customs holds a container",
		"text": "One container at the port is held for \"routine inspection\". It's full of nothing illegal. This time.",
		"opts": [
			{"t": "Pay the dock foreman to look away ($7000)", "d": {"cash": -7000, "scr": -3}, "m": "The container rolls through. Everyone breathes."},
			{"t": "Wait it out", "d": {"shut": 3, "scr": -2}, "m": "Three slow days, spotless paperwork."},
			{"t": "Let the lawyer push", "d": {"cash": -5000}, "p": 0.6, "lawyer": true, "f": {"cash": -10000, "scr": 6}, "m": "Released by lunch.", "fm": "The container gets opened. It cost you."}]},
	{"id": "robbery", "need": "", "front": true, "title": "Somebody robbed the till",
		"text": "A teenager in a ski mask robbed one of your fronts. He got $4,000 and a free slice. Staff say he said \"thank you\".",
		"opts": [
			{"t": "Find the kid and scare him straight", "d": {"respect": 1, "heat": 2}, "m": "He returns the money and takes a job washing windows."},
			{"t": "Call the police", "d": {"scr": 3, "heat": 2}, "m": "Cops in your business. Mild panic."},
			{"t": "Eat the loss", "d": {"cash": -4000}, "m": "$4,000 is $4,000, but it's quiet."}]},
	{"id": "gala", "need": "", "front": true, "title": "The charity gala committee calls",
		"text": "The mayor's wife is throwing a gala for the library roof. Every business in town buys a table.",
		"opts": [
			{"t": "Buy a table ($8000)", "d": {"cash": -8000, "scr": -12, "respect": 2, "rep": 3}, "m": "You shake hands with the right people. Photos with the mayor."},
			{"t": "Send flowers", "d": {"cash": -2000, "scr": -2}, "m": "A little goodwill, a small cost."},
			{"t": "Skip it", "d": {"scr": 2}, "m": "People notice who didn't show up."}]},
	{"id": "rival_poach", "need": "", "front": true, "title": "A rival wants your cook",
		"text": "A rival gang is offering your best employee double to come work for them. He looks torn. It's a front, but he knows where the bodies are. Metaphorically.",
		"opts": [
			{"t": "Match the offer ($5000)", "d": {"cash": -5000}, "m": "He stays, and now owes you."},
			{"t": "Let him go and smile", "d": {"scr": 1}, "m": "He leaves and tells them nothing, because he knows nothing."},
			{"t": "Make him an offer he can't refuse", "d": {"heat": 4, "respect": -1}, "m": "He stays, but you feel a little dirty."}]},
	{"id": "tip_off", "need": "", "front": true, "title": "A friendly cop whispers",
		"text": "A cop you know stops by a front for coffee and says, quietly: they're looking at the books next week.",
		"opts": [
			{"t": "Scrub everything this week", "d": {"scr": -15, "cash": -3000}, "m": "Everything's immaculate. The fridge is too."},
			{"t": "Tip him $5000", "d": {"cash": -5000, "scr": -8, "heat": -4}, "m": "He doesn't say a word. He's practiced."},
			{"t": "Wing it", "d": {"scr": 8}, "m": "You hope for the best."}]},
	{"id": "fire", "need": "", "front": true, "title": "Fire in the kitchen",
		"text": "A grease fire at one of your fronts. Smoke everywhere. Nobody's hurt, but somebody's feelings are.",
		"opts": [
			{"t": "File an insurance claim", "d": {"cash": 7000, "scr": 8, "shut": 3}, "m": "The adjuster is thorough, but the fire really was an accident. You get a check."},
			{"t": "Pay the repairs yourself ($8000)", "d": {"cash": -8000, "shut": 2}, "m": "Paint, ceiling, new fryers. Back in 2 days."},
			{"t": "Quietly rebuild, tell nobody", "d": {"cash": -7000, "shut": 4}, "m": "Cheap contractors. It looks okay-ish."}]},
	{"id": "union", "need": "", "front": true, "title": "Waiters want a union",
		"text": "Three waiters showed up with a clipboard and a folding table. They want health insurance. It's the 70s.",
		"opts": [
			{"t": "Give them a small raise ($3000)", "d": {"cash": -3000, "rep": 2}, "m": "They love you. They'll cover for you on a busy night."},
			{"t": "Have a talk with the organizer", "d": {"heat": 3, "respect": -1, "rep": -2}, "m": "The clipboard disappeared. So did two waiters."},
			{"t": "Let them unionize", "d": {"cash": -1500, "respect": 1}, "m": "It's not so bad. Union cafeteria."}]},
	{"id": "tower_strike", "need": "", "tower": true, "title": "Strike at the tower site",
		"text": "The ironworkers walked off the Santoro Tower site. A man with a megaphone says it's about safety. Another man says it's about the sandwiches.",
		"opts": [
			{"t": "Pay them ($60,000)", "d": {"cash": -60000, "respect": 1}, "m": "Everyone gets a raise and a sandwich. Work starts again tomorrow."},
			{"t": "Send some men to talk", "d": {"heat": 6, "delay": 0}, "p": 0.6, "f": {"delay": 10, "heat": 8, "case": 6}, "m": "The picket line dissolves by lunch.", "fm": "The talk turned into a brawl. The site is shut ten more days and the cops took notes."},
			{"t": "Wait it out", "d": {"delay": 7}, "m": "A week of sitting on your hands and watching rain on steel."}]},
	{"id": "tower_gala", "need": "", "tower": "open", "title": "A gala in the penthouse",
		"text": "The mayor's wife wants to hold the library fundraiser in your penthouse. The caterers are nervous. Cousin Dario has already eaten the canapes.",
		"opts": [
			{"t": "Host it, spare no expense ($25,000)", "d": {"cash": -25000, "scr": -10, "respect": 2, "prestige": 10}, "m": "Champagne, a string quartet, photos with the right people. Prestige up."},
			{"t": "Host it on a budget ($6,000)", "d": {"cash": -6000, "prestige": 3}, "m": "Nobody notices the sparkling wine is domestic."},
			{"t": "Decline", "d": {"prestige": -2}, "m": "They find another venue. The mayor's wife remembers."}]},
	{"id": "debate_night", "need": "", "politics": true, "title": "Debate night",
		"text": "Your candidate is on stage with a glass of water and a trembling hand. Cousin Vinnie, in the third row, is already heckling the wrong man.",
		"opts": [
			{"t": "Hire a debate coach ($30,000)", "d": {"cash": -30000, "poll": 4}, "m": "He's polished. He finishes every sentence. Poll up."},
			{"t": "Sabotage the rival's microphone ($20,000)", "d": {"cash": -20000, "rival_poll": 5}, "p": 0.5, "f": {"scandal": 10, "poll": -3}, "m": "The rival's mic cuts out at the key moment. Nobody knows why.", "fm": "A technician finds the wire. It's in the paper by morning."},
			{"t": "Practice answers at home", "d": {"poll": 1}, "m": "He's fine. He mentions his mother twice."}]},
	{"id": "photos", "need": "", "politics": true, "title": "A reporter has photos",
		"text": "A reporter has photographs of your candidate leaving a motel with a woman who isn't his wife. He wants a very respectable price, or he runs them Sunday.",
		"opts": [
			{"t": "Buy the photos ($50,000)", "d": {"cash": -50000}, "m": "The negatives go into a safe. Gordon looks after the safe."},
			{"t": "Counter-leak the rival's mess", "d": {"rival_poll": 6, "scandal": 5}, "p": 0.6, "f": {"poll": -6, "scandal": 10}, "m": "Both papers run a story. Yours is smaller.", "fm": "Both stories run. Yours is bigger."},
			{"t": "Let him run it", "d": {"poll": -8}, "m": "Church ladies write angry letters. Poll falls."}]},
	{"id": "seized_source", "need": "", "source": true, "title": "Your supply source is raided",
		"text": "The cops hit one of your supply houses. The foreman calls from a payphone, sweating.",
		"opts": [
			{"t": "Pay the sergeant ($6000)", "d": {"cash": -6000}, "p": 0.7, "f": {"case": 12, "closeSource": 5}, "m": "He makes a call. It goes away.", "fm": "The sergeant is off today. The source is shut for 5 days."},
			{"t": "Shut it and wait", "d": {"closeSource": 4}, "m": "Quiet. The supply is gone for 4 days."},
			{"t": "Move the operation", "d": {"cash": -8000, "closeSource": 2}, "m": "New address, same crew. Back in 2 days."}]},
]


static func by_id(id: String) -> Dictionary:
	for e in EVENTS:
		if e.id == id:
			return e
	return {}


## Start a pending decision. front_id may be "" (picks one at random when the event is about a front).
static func start(b: Dictionary, game: Node, id: String, front_id: String) -> String:
	var s := Fronts.st(b)
	var e := by_id(id)
	var fid := front_id
	if e.get("front", false) and fid == "" and not s.fronts.is_empty():
		var ks: Array = s.fronts.keys()
		fid = ks[randi() % ks.size()]
	elif e.need != "" and fid == "":
		fid = e.need
	var fname: String = s.fronts.get(fid, {}).get("name", "your place") if fid != "" else "your place"
	s.pending = {"id": id, "front": fid}
	s.done[id] = game.day
	return "%s: %s" % [e.title, e.text.replace("the pizzeria", fname) if fid == e.need else e.text]


static func pending(b: Dictionary) -> Dictionary:
	var s := Fronts.st(b)
	if s.pending.is_empty():
		return {}
	return by_id(str(s.pending.id))


static func roll(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := Fronts.st(b)
	if not s.pending.is_empty():
		return ""
	if s.fronts.is_empty() and s.sources.is_empty() and not Tower.building(b) and not Tower.is_open(b) and not bool(Politics.pol(b).active):
		return ""
	if rng.randf() > 0.2:
		return ""
	var pool: Array = []
	for e in EVENTS:
		if e.id == "audit":
			continue
		if int(s.done.get(e.id, -99)) > game.day - 12:
			continue
		if e.need != "" and not s.fronts.has(e.need):
			continue
		if e.get("front", false) and s.fronts.is_empty():
			continue
		if e.get("politics", false) and not bool(Politics.pol(b).active):
			continue
		if e.get("source", false) and s.sources.is_empty():
			continue
		if typeof(e.get("tower", false)) == TYPE_BOOL and e.get("tower", false) and not Tower.building(b):
			continue
		if typeof(e.get("tower", false)) == TYPE_STRING and not Tower.is_open(b):
			continue
		pool.append(e)
	if pool.is_empty():
		return ""
	var e: Dictionary = pool[rng.randi() % pool.size()]
	return start(b, game, e.id, "")


static func decide(b: Dictionary, game: Node, i: int, rng: RandomNumberGenerator) -> String:
	var s := Fronts.st(b)
	var e := pending(b)
	if e.is_empty():
		return ""
	var o: Dictionary = e.opts[i]
	var d: Dictionary = o.get("d", {})
	var cash: int = int(d.get("cash", 0))
	if cash < 0 and game.money < -cash:
		return "You can't cover that ($%d)." % -cash
	var ok := true
	if o.has("p"):
		var p: float = float(o.p)
		if o.get("lawyer", false):
			p += float(Legal.lawyer(b).win)
		if o.get("acct", false):
			p += 0.12 * int(s.acct)
		ok = rng.randf() < clampf(p, 0.05, 0.95)
	var eff: Dictionary = d if ok else o.get("f", {})
	var fid: String = str(s.pending.get("front", ""))
	if not ok and cash < 0:
		game._cash(cash, e.title) # the money is gone even when the plan failed
	_apply(b, game, eff if ok else eff, fid, e.title, rng, ok, cash)
	s.pending = {}
	return str(o.m if ok else o.get("fm", o.m))


static func _apply(b: Dictionary, game: Node, eff: Dictionary, fid: String, title: String, rng: RandomNumberGenerator, ok: bool, paid: int) -> void:
	var s := Fronts.st(b)
	if ok and int(eff.get("cash", 0)) != 0:
		game._cash(int(eff.cash), title)
	elif not ok and int(eff.get("cash", 0)) != 0:
		game._cash(int(eff.cash), title)
	s.scr = clampf(float(s.scr) + float(eff.get("scr", 0.0)), 0.0, 100.0)
	b.heat = maxf(0.0, float(b.heat) + float(eff.get("heat", 0.0)))
	if eff.has("case"):
		HeatCase.add(b, float(eff.case))
	if eff.has("dirty"):
		s.dirty = maxi(0, int(s.dirty) + int(eff.dirty))
	if eff.has("rep"):
		for d in Business.MARKETS:
			b.rep[d] = clampf(float(b.rep[d]) + float(eff.rep), 0.0, 100.0)
	if eff.has("respect"):
		game.respect = maxi(0, game.respect + int(eff.respect))
	if eff.has("shut") and fid != "" and s.fronts.has(fid):
		s.fronts[fid].shut = game.day + int(eff.shut)
	if eff.has("poll") or eff.has("rival_poll") or eff.has("scandal"):
		var pp := Politics.pol(b)
		if bool(pp.active):
			var pl: Array = pp.polls
			var me: int = int(pp.patron)
			pl[me] = clampf(float(pl[me]) + float(eff.get("poll", 0)), 0.0, 100.0)
			pl[1 - me] = clampf(float(pl[1 - me]) - float(eff.get("rival_poll", 0)), 0.0, 100.0)
			pp.polls = pl
			pp.scandal = maxf(0.0, float(pp.scandal) + float(eff.get("scandal", 0)))
	if eff.has("delay"):
		Tower.delay(b, int(eff.delay))
	if eff.has("prestige"):
		Tower.tw(b).prestige = clampf(float(Tower.tw(b).prestige) + float(eff.prestige), 0.0, 100.0)
	if eff.has("closeSource") and not s.sources.is_empty():
		s.cd[s.sources[rng.randi() % s.sources.size()]] = int(eff.closeSource)
	if eff.has("charge"):
		Legal.open_case(b, game, "tax fraud" if title.begins_with("The tax") else "bribery", int(eff.charge))
