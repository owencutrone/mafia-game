class_name Cameos
extends RefCounted
## Three open-world people who are not tied to any story: Sascha Akabane (Paper Tiger Cards, a trading card
## shop with a collect-the-set / flip-for-profit side game), Dooho Kim (id dkim, a rich nepo kid who throws money
## around and offers bad-idea investments) and Rayven Ocampo's errand (a parrot run). Pure rules, JSON-safe state.
## game.gd's _talk_sascha / _talk_dkim / _talk_rayven just call talk() below. Writing is pronoun-neutral on purpose.
## State: facts.cards = {own {card id: count}, packs, spent, earned, set_bonus}; facts.dk = {deals [..], tip_day, last_deal_day}.

# ---------- Sascha's cards: "Back Alley Legends", 20 cards ----------
const SET := [
	["pigeon", "Tiny Fist Pigeon", "C"], ["goblin", "Parking Ticket Goblin", "C"], ["noodle", "Midnight Noodle Cart", "C"],
	["knight", "Rusty Toolbox Knight", "C"], ["penny", "Lucky Penny Imp", "C"], ["cat", "Stoop Cat", "C"],
	["umbrella", "Forgotten Umbrella", "C"], ["troll", "Pothole Troll", "C"], ["bard", "Pawn Shop Bard", "C"],
	["sparrow", "Fire Escape Sparrow", "C"], ["wizard", "Neon Sign Wizard", "U"], ["titan", "Tow Truck Titan", "U"],
	["oracle", "Corner Store Oracle", "U"], ["sphinx", "Subway Sphinx", "U"], ["rooster", "Rooftop Rooster", "U"],
	["djinn", "Vending Machine Djinn", "U"], ["landlord", "The Landlord", "R"], ["raccoon", "Sir Reginald Raccoon", "R"],
	["mayor", "Mayor of Midnight", "R"], ["koi", "Holo Golden Koi Emperor", "H"],
]
const BASE := {"C": 2, "U": 8, "R": 45, "H": 400}
const RARITY := {"C": "common", "U": "uncommon", "R": "rare", "H": "HOLO"}
const PACK_PRICE := 25
const PACK_SIZE := 3
const SET_BONUS := 400
const BUY_RATE := 0.55 # Sascha buys at this share of today's market
const SELL_RATE := 1.35 # Sascha sells singles at this multiple of today's market


static func cards(game) -> Dictionary:
	if not game.facts.has("cards"):
		game.facts["cards"] = {"own": {}, "packs": 0, "spent": 0, "earned": 0, "set_bonus": false}
	return game.facts["cards"]


static func card(id: String) -> Array:
	for c in SET:
		if c[0] == id:
			return c
	return []


static func count(game, id: String) -> int:
	return int(cards(game).own.get(id, 0))


static func distinct(game) -> int:
	var n := 0
	for c in SET:
		if count(game, c[0]) > 0:
			n += 1
	return n


## Today's market price of a card: base price times a swing that is different for each card every day (0.5x to 1.9x).
static func market(id: String, day: int) -> int:
	var c: Array = card(id)
	var swing: float = 0.5 + float(hash("%s/%d" % [id, day]) % 141) / 100.0
	return maxi(1, int(round(int(BASE[c[2]]) * swing)))


## The three singles on Sascha's shelf today.
static func shelf(day: int) -> Array:
	var out: Array = []
	var k := 0
	while out.size() < 3 and k < 60:
		var c: Array = SET[hash("shelf/%d/%d" % [day, k]) % SET.size()]
		if not c[0] in out:
			out.append(c[0])
		k += 1
	return out


static func pull(day: int, salt: int) -> String:
	var roll: int = hash("pull/%d/%d/%d" % [day, salt, randi()]) % 1000
	var rar := "C"
	if roll < 5:
		rar = "H"
	elif roll < 65:
		rar = "R"
	elif roll < 300:
		rar = "U"
	var pool: Array = SET.filter(func(c): return c[2] == rar)
	return str(pool[randi() % pool.size()][0])


static func _add(game, id: String, n: int) -> void:
	var own: Dictionary = cards(game).own
	own[id] = int(own.get(id, 0)) + n
	if int(own[id]) <= 0:
		own.erase(id)


static func binder_text(game) -> String:
	var lines: Array = []
	for c in SET:
		var n := count(game, c[0])
		if n > 0:
			lines.append("%s%s (%s) x%d, market $%d" % ["* " if c[2] == "H" else "", c[1], RARITY[c[2]], n, market(c[0], game.day)])
	if lines.is_empty():
		return "Your binder is empty."
	return "Binder: %d of %d cards.\n%s" % [distinct(game), SET.size(), "\n".join(lines)]


static func _check_set(game, r: Dictionary) -> void:
	var st: Dictionary = cards(game)
	if distinct(game) == SET.size() and not bool(st.set_bonus):
		st.set_bonus = true
		game._gain(SET_BONUS, 3, "Card set complete")
		game._rel("sascha", 10)
		game.remember("Completed the Back Alley Legends set at Paper Tiger Cards.")
		r.text += "\n\nSascha goes very still. \"That's all twenty. Every one. Nobody finishes the set.\" Slides an envelope across: $%d and a handshake that lasts a bit too long. (+3 respect)" % SET_BONUS


## Sascha's counter. choice: "" | pack | shelf | buy:<id> | sell | sell:<id> | dupes | binder.
static func talk_sascha(game, r: Dictionary, choice: String, first: bool) -> void:
	var st: Dictionary = cards(game)
	var d: int = game.day
	r.options = []
	if choice == "pack":
		if game.money < PACK_PRICE:
			r.text = "Pack is $%d. Sealed product only, no credit, no sad faces." % PACK_PRICE
		else:
			game._cash(-PACK_PRICE, "Paper Tiger Cards: booster pack")
			st.packs = int(st.packs) + 1
			st.spent = int(st.spent) + PACK_PRICE
			var names: Array = []
			for i in PACK_SIZE:
				var id: String = pull(d, int(st.packs) * 10 + i)
				_add(game, id, 1)
				var c: Array = card(id)
				names.append("%s (%s)" % [c[1], RARITY[c[2]]])
			game.changed.emit()
			r.text = "You tear the foil. Inside: %s." % ", ".join(names)
			if "HOLO" in ", ".join(names):
				r.text += "\n\nSascha, flatly: \"That is a holo. Do not breathe on it.\""
			_check_set(game, r)
	elif choice == "shelf":
		r.text = "Today's shelf. Prices move every day, so buy low and hold:"
		for id in shelf(d):
			var c: Array = card(id)
			var price := int(round(market(id, d) * SELL_RATE))
			r.options.append(["%s (%s): $%d (market $%d)" % [c[1], RARITY[c[2]], price, market(id, d)], "buy:" + id])
	elif choice.begins_with("buy:"):
		var id: String = choice.substr(4)
		var c: Array = card(id)
		if c.is_empty() or not id in shelf(d):
			r.text = "Not on the shelf today."
		else:
			var price := int(round(market(id, d) * SELL_RATE))
			if game.money < price:
				r.text = "$%d. You have less than that. Sascha adjusts a sleeve and says nothing." % price
			else:
				game._cash(-price, "Paper Tiger Cards: " + str(c[1]))
				st.spent = int(st.spent) + price
				_add(game, id, 1)
				game.changed.emit()
				r.text = "Bought %s for $%d. In a sleeve, naturally." % [c[1], price]
				_check_set(game, r)
	elif choice == "sell":
		var owned: Array = []
		for c in SET:
			if count(game, c[0]) > 0:
				owned.append(c)
		owned.sort_custom(func(a, b): return market(a[0], d) > market(b[0], d))
		if owned.is_empty():
			r.text = "Binder's empty. Buy a pack first."
		else:
			r.text = "Sascha buys at %d%% of market. The market changes daily, so you can wait for a good day. Your best cards:" % int(BUY_RATE * 100)
			for i in mini(4, owned.size()):
				var c: Array = owned[i]
				r.options.append(["Sell %s: $%d" % [c[1], int(round(market(c[0], d) * BUY_RATE))], "sell:" + str(c[0])])
	elif choice.begins_with("sell:"):
		var id: String = choice.substr(5)
		var c: Array = card(id)
		if c.is_empty() or count(game, id) <= 0:
			r.text = "You don't have that one."
		else:
			var price := int(round(market(id, d) * BUY_RATE))
			_add(game, id, -1)
			st.earned = int(st.earned) + price
			game._gain(price, 0, "Paper Tiger Cards: sold " + str(c[1]))
			r.text = "Sascha squints at the corners, nods. $%d." % price
	elif choice == "dupes":
		var total := 0
		var sold := 0
		for c in SET:
			var extra := count(game, c[0]) - 1
			if extra > 0:
				total += int(round(market(c[0], d) * BUY_RATE)) * extra
				sold += extra
				_add(game, c[0], -extra)
		if sold == 0:
			r.text = "No duplicates. Every card in your binder is a single."
		else:
			st.earned = int(st.earned) + total
			game._gain(total, 0, "Paper Tiger Cards: duplicates")
			r.text = "%d duplicates, $%d. Sascha counts it out in quarters, then in bills, apologizing for neither." % [sold, total]
	elif choice == "binder":
		r.text = binder_text(game)
		var net := int(st.earned) - int(st.spent)
		r.text += "\n\nLifetime: %d packs, %s$%d." % [int(st.packs), "up " if net >= 0 else "down ", absi(net)]
	else:
		var lines: Array = ["Paper Tiger Cards. Don't touch the glass. Do touch the glass if you're buying.",
			"Back Alley Legends is the only game worth collecting. Twenty cards. One holo. Someone has to finish the set.",
			"Prices move daily. I don't set them. I just stand here being right about them."]
		r.text = first_line(first, "Welcome to Paper Tiger Cards. Twenty cards make a set. Packs are $%d. Sealed product only." % PACK_PRICE, lines)
	if r.options.is_empty() or choice == "":
		r.options = [["Buy a booster pack ($%d)" % PACK_PRICE, "pack"], ["Browse today's shelf", "shelf"], ["Sell a card", "sell"],
			["Sell all duplicates", "dupes"], ["Check my binder", "binder"]]
	r.options.append(["Goodbye", "bye"]) # the menu comes back after every answer, so there must always be a way out


static func first_line(first: bool, intro: String, lines: Array) -> String:
	return intro if first else str(lines[randi() % lines.size()])


# ---------- Dooho Kim ----------
const DEALS := [
	["Dooho Coin", "his own cryptocurrency, backed by 'vibes and a Lamborghini'"],
	["a yacht timeshare", "one-fourteenth of a yacht that is, for legal reasons, 'floating'"],
	["a karaoke-robot startup", "robots that sing, badly, for $40 a song"],
	["a parrot hedge fund", "parrots watch the market. Parrots repeat what they hear. That's the whole model"],
	["a sneaker vault", "he buys sneakers and never wears them, and a vault is involved"],
	["a rooftop pizza lounge", "a pizzeria on a roof with no elevator and one oven"],
]
const AMOUNTS := [20, 100, 500, 2500]


static func dk(game) -> Dictionary:
	if not game.facts.has("dk"):
		game.facts["dk"] = {"deals": [], "tip_day": -1, "last_deal_day": -1}
	return game.facts["dk"]


static func _resolve_deals(game, r: Dictionary) -> void:
	var st: Dictionary = dk(game)
	var still: Array = []
	for dl in st.deals:
		if int(dl.due) > game.day:
			still.append(dl)
			continue
		var amt: int = int(dl.amt)
		var roll: float = float(hash("dk/%s/%d" % [str(dl.name), int(dl.due)]) % 100) / 100.0
		if roll < 0.22:
			game._gain(amt * 3, 1, "Dooho deal: %s" % str(dl.name))
			r.text += "\n\n\"%s! You will not BELIEVE it. Tripled!\" He hands you $%d like it is lunch money. (Genuinely lucky.)" % [str(dl.name).capitalize(), amt * 3]
		elif roll < 0.45:
			game._gain(amt, 0, "Dooho deal: %s (refund)" % str(dl.name))
			r.text += "\n\n\"%s did... a flat. I am calling it a win. Here is your $%d back.\"" % [str(dl.name).capitalize(), amt]
		else:
			r.text += "\n\n\"So %s... did not work out. Actually it does not exist anymore. My accountant says that is normal.\" He pats your shoulder. Your $%d is gone." % [str(dl.name), amt]
			game.remember("Lost $%d on Dooho Kim's %s." % [amt, str(dl.name)])
	st.deals = still


static func talk_dk(game, r: Dictionary, choice: String, first: bool) -> void:
	var st: Dictionary = dk(game)
	r.options = []
	if choice.begins_with("invest:"):
		var amt: int = int(choice.substr(7))
		if not amt in AMOUNTS or game.money < amt:
			r.text = "He looks at your wallet like it is a tiny sad animal. \"Come back with more money. I mean that kindly.\""
		elif st.deals.size() >= 2:
			r.text = "\"I already have two of your investments running. That is plenty. Diversify. Of what? Of whatever.\""
		else:
			var deal: Array = DEALS[hash("dkdeal/%d" % game.day) % DEALS.size()]
			game._cash(-amt, "Dooho deal: " + str(deal[0]))
			st.deals.append({"name": deal[0], "amt": amt, "due": game.day + 2})
			st.last_deal_day = game.day
			game.remember("Gave Dooho Kim $%d for %s." % [amt, str(deal[0])])
			r.text = "\"Brilliant. You have taste.\" He texts someone a thumbs-up. \"Check back in two days. Do not call my accountant.\""
		return
	if choice == "deal":
		var deal: Array = DEALS[hash("dkdeal/%d" % game.day) % DEALS.size()]
		r.text = "\"Okay, so. %s. It is %s. It cannot lose.\" (It can lose. It mostly loses. It has paid out before.)" % [str(deal[0]).capitalize(), str(deal[1])]
		for a in AMOUNTS:
			if game.money >= a:
				r.options.append(["Put in $%d" % a, "invest:%d" % a])
		r.options.append(["Pass", "pass"])
		return
	if choice == "pass":
		r.text = "\"Your loss. Statistically, probably my gain. Anyway.\""
		return
	if choice == "tip":
		if st.tip_day == game.day:
			r.text = "\"I already gave you money today. I do not give twice. That is, like, a rule I just made.\""
		else:
			st.tip_day = game.day
			var amt: int = 20 + int(hash("tip/%d" % game.day) % 6) * 20
			game._gain(amt, 0, "Dooho: tossed you cash")
			game._rel("dkim", 2)
			r.text = "He peels $%d off a roll without looking. \"For being nice to me. It is rare. Do not make it weird.\"" % amt
		return
	var lines: Array = ["Do you know how much I paid for this jacket? Neither do I. Someone does. It is on a card.",
		"My accountant says patience is a business plan. I say a business plan is a thing you send in an email.",
		"I have never been early to anything. Early is for people who are not already there.",
		"Everyone here is my friend. I pay them, but still."]
	r.text = "\"Hi! Hi. Dooho Kim. Yes, THE Kim. Well, a Kim. The fun one, financially.\" He shakes your hand with both of his." if first else str(lines[randi() % lines.size()])
	_resolve_deals(game, r)
	r.options = [["Hear about his latest deal", "deal"], ["Ask for a little money", "tip"]]


# ---------- Rayven's parrot run ----------
const PARROT_PLACES := [["pizzeria", "gino", "Gino's Pizzeria"], ["diner", "ray", "Rosie's Diner"], ["barbershop", "walter", "Jackson's Barbershop"]]


static func talk_rayven(game, r: Dictionary, choice: String, first: bool) -> void:
	r.options = []
	if choice == "parrot":
		if game.job.get("run", false):
			r.text = "You are already carrying something. A parrot would take it personally."
			return
		var rf: Dictionary = game.facts
		if int(rf.get("parrot_day", -1)) == game.day:
			r.text = "One parrot a day. The others are in a mood."
			return
		var dest: Array = PARROT_PLACES[hash("parrot/%d" % game.day) % PARROT_PLACES.size()]
		var pay: int = 18 + int(hash("pp/%d" % game.day) % 4) * 6
		rf.parrot_day = game.day
		game.item = "a parrot named Salvatore"
		game._set_job("Parrot run", "Take Salvatore the parrot to %s (%s). Pays $%d." % [dest[2], game.person_name(dest[1]), pay],
			dest[0], dest[1], {"run": true, "pay": pay, "item": "a parrot named Salvatore", "boss": "rayven"})
		r.text = "\"This is Salvatore! Salvatore, say hello.\" The parrot says something unrepeatable. \"Take him to %s. Gift! From me! Do not let him near the radio, he DJs.\"" % dest[2]
		return
	if choice == "ube":
		if game.money < 8:
			r.text = "\"Eight dollars, my friend. Ube is life, but life costs eight dollars.\""
		else:
			game._cash(-8, "Ocampo Grocery: ube jar")
			game._rel("rayven", 2)
			r.text = "A jar of ube jam, wrapped in a pink ribbon. \"It's purple. It's a miracle. Give it to someone you like!\" (+2 with Rayven)"
		return
	var lines: Array = ["Karaoke machines, parrots, ube. If you need anything else, I will find a cousin who sells it.",
		"Ask anybody on Harbor Street. They will say, 'Oh, Rayven.' Then they will sigh. Fondly.",
		"I sang at four weddings last month. Two were not invited. Everything is fine."]
	r.text = "\"Welcome! Ocampo Grocery! We sell everything, and some of it is legal!\"" if first else str(lines[randi() % lines.size()])
	r.options = [["Got any errands?", "parrot"], ["Buy a jar of ube ($8)", "ube"]]
