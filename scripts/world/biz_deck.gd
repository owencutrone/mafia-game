class_name BizDeck
extends RefCounted
## Daily event and opportunity deck for the Business Empire (and Part 2): one decision at a time, scaled to your growth stage.
## Money is in "pct": a share of BASE, your recent daily takings (floored per stage), so a $40 trailer day and a $9,000 warehouse day
## both get deals that matter and neither can be farmed: one card at a time, per-card cooldown, a gap after each, gambles near fair odds.
## State (JSON-safe): biz.deck = {pending {id, day, good, town}, done {id: day}, gap_until, buff {mult, until}, seen, took}.
## Effects: cash (pct), rep (all markets), heat, stockv (goods worth pct of BASE), lose (share of stock), morale (depots), buff [mult, days].
## Rolled from Business.end_day; the card shows on every business tab (business_panel.gd); Business.price reads price_mult.
## More cards for the fronts side (audit, gala, fire...) live in fx_events.gd; this deck is the street/warehouse side.

const CHANCE := 0.4 ## a card turns up on 40% of days
const GAP := 1 ## quiet days after a card is settled
const EXPIRE := 3 ## days a card waits before the chance passes
const COOL := 9 ## days before the same card can return
const FLOOR := [60, 90, 160, 450, 1100, 2600, 6000, 12000] ## BASE floor by Warehouses.stage
const GOODS_BY_STAGE := [["cigarettes", "fakes"], ["cigarettes", "fakes", "booze"], ["fakes", "booze", "stereos"], ["booze", "stereos"], ["booze", "stereos"], ["stereos"], ["stereos"], ["stereos"]]
const MAX_BOXES := 40

## min/max = growth stage range (Warehouses.stage 0..7). opts: t text, cost pct (always paid), p chance of "ok" (else "f"), ok/f effects, m/fm messages.
const CARDS := [
	{"id": "tip", "min": 0, "max": 7, "title": "A big tipper", "text": "A regular drops by with his whole family and the nicest thing anyone has said about your stuff all week.",
		"opts": [
			{"t": "Take the tip", "ok": {"cash": 0.25}, "m": "He presses a roll of bills into your hand. Your day is made."},
			{"t": "Offer him a family discount", "ok": {"rep": 4}, "m": "He tells the whole block. Word of mouth is worth more than a tip."}]},
	{"id": "lucky", "min": 0, "max": 7, "title": "Lucky break", "text": "You find an envelope of cash under the van seat. It has a name on it, and the name is a customer's.",
		"opts": [
			{"t": "Keep it", "ok": {"cash": 0.3}, "m": "Finders keepers. The guy never asks."},
			{"t": "Return it with a smile", "ok": {"rep": 6, "buff": [1.08, 4]}, "m": "He is so grateful he tells everyone. Your prices hold up better for a few days."}]},
	{"id": "bulk_deal", "min": 0, "max": 4, "title": "A man with too many cartons", "text": "A guy at the back door has a van full of {good} and a landlord on the phone. He wants cash now.",
		"opts": [
			{"t": "Buy it all", "cost": 0.5, "ok": {"stockv": 1.0}, "m": "A fair price for you, a rescue for him. The back room smells like new stock."},
			{"t": "Haggle him down", "cost": 0.4, "p": 0.55, "ok": {"stockv": 1.0}, "f": {}, "m": "He sighs and takes it. Stock is stock.", "fm": "He storms off. The other buyer paid more."},
			{"t": "Pass", "ok": {}, "m": "Not today."}]},
	{"id": "shipment", "min": 1, "max": 7, "title": "A sealed crate, no questions", "text": "A trucker offers a sealed crate of {good}, no paperwork, half price. Could be gold. Could be bricks.",
		"opts": [
			{"t": "Buy it blind", "cost": 0.8, "p": 0.58, "ok": {"stockv": 2.0}, "f": {"stockv": 0.15}, "m": "The crate is packed solid with the real thing.", "fm": "Bricks, mostly. A couple of decent boxes on top."},
			{"t": "Open it first (costs more)", "cost": 1.1, "ok": {"stockv": 1.7}, "m": "He lets you check one. You buy what you saw."},
			{"t": "Wave him off", "ok": {}, "m": "He shrugs and drives away."}]},
	{"id": "cop_envelope", "min": 0, "max": 7, "title": "Officer Dunne wants a coffee", "text": "A patrolman leans on your counter and says he sure is thirsty. His hand is out.",
		"opts": [
			{"t": "Buy him a coffee (envelope)", "cost": 0.2, "ok": {"heat": -4}, "m": "He leaves happy. Your corner cools off."},
			{"t": "Refuse and smile", "p": 0.5, "ok": {"rep": 3}, "f": {"heat": 6, "lose": 0.1}, "m": "He grunts and walks. The neighbours saw you stand up to him.", "fm": "He finds a reason to inspect the back. Some boxes did not come out."},
			{"t": "Slip him a few boxes", "ok": {"lose": 0.08, "heat": -5}, "m": "He takes the bag and forgets your address."}]},
	{"id": "supplier_betrays", "min": 1, "max": 6, "title": "Old Marco sold your route", "text": "Your supplier told a rival where you stash and what you pay. A friendly face warns you before it costs you.",
		"opts": [
			{"t": "Pay him to stay loyal", "cost": 0.35, "ok": {"heat": -2}, "m": "He swears on his mother. You count the cash twice."},
			{"t": "Lean on him hard", "p": 0.5, "ok": {"stockv": 0.5, "heat": 3}, "f": {"lose": 0.2, "rep": -4}, "m": "He pales and sends over free crates as an apology.", "fm": "He sent boys to answer your visit. You lost some stock and face."},
			{"t": "Switch suppliers", "cost": 0.15, "ok": {"rep": 1}, "m": "A cleaner, if dull, supplier. No more betrayals."}]},
	{"id": "cand_charmer", "min": 1, "max": 7, "title": "Silver-tongued Sal applies", "text": "He once sold a refrigerator to an Eskimo, he says. He is wearing three watches and one of them is yours.",
		"opts": [
			{"t": "Hire him (signing money)", "cost": 0.7, "ok": {"buff": [1.14, 7]}, "m": "Sal charms every corner he stands on. Your prices rise for a week."},
			{"t": "Test him on the street first", "cost": 0.3, "p": 0.5, "ok": {"buff": [1.14, 7]}, "f": {}, "m": "He sold your own mother a watch. You are impressed.", "fm": "He sold three watches and pocketed the cash. Gone by noon."},
			{"t": "Turn him down", "ok": {}, "m": "He leaves a business card. It says Sal Smooth. It is not his name."}]},
	{"id": "cand_cannon", "min": 2, "max": 7, "title": "Crazy Carla works for peanuts", "text": "She will move any box anywhere, she says, and has no fear of the cops, dogs or weather. Her last job ended 'with a misunderstanding'.",
		"opts": [
			{"t": "Take her on", "cost": 0.2, "ok": {"buff": [1.1, 6], "heat": 7}, "m": "She is fast and loud. The corner sells more, and so does gossip about you."},
			{"t": "Send her away politely", "ok": {}, "m": "She respects that. Probably."}]},
	{"id": "cand_veteran", "min": 3, "max": 7, "title": "Gus, forty years on the docks", "text": "He knows every foreman in the harbour and every trick of every pallet. He walks slowly and talks faster.",
		"opts": [
			{"t": "Make him floor boss", "cost": 1.0, "ok": {"morale": 8, "buff": [1.06, 10]}, "m": "The crews respect him. Morale and prices steady up."},
			{"t": "Hire him part time", "cost": 0.4, "ok": {"morale": 3}, "m": "He tells stories at lunch. Everyone loves it."}]},
	{"id": "celebrity", "min": 2, "max": 7, "title": "A famous face walks in", "text": "A soap opera star on a bad day ducks into your place. A phone comes out. Someone asks for a selfie.",
		"opts": [
			{"t": "Comp the visit, take the selfie", "cost": 0.3, "ok": {"rep": 8, "buff": [1.15, 4]}, "m": "The photo goes on the wall. Customers line up for days."},
			{"t": "Charge double, he can afford it", "ok": {"cash": 0.4, "rep": -3}, "m": "He pays, grumbles, and tweets about it. Mixed reviews."}]},
	{"id": "rival_offer", "min": 2, "max": 6, "title": "A rival trader makes an offer", "text": "A trader from across town offers to take your whole stock off your hands at a fair, if lowball, price. Cash. Today.",
		"opts": [
			{"t": "Sell everything (up to 30 boxes)", "ok": {"sellall": 0.8, "heat": 2}, "m": "The truck leaves full. Your shelves are bare but your pockets are not."},
			{"t": "Keep your stock", "ok": {}, "m": "He leaves his card on the counter. It is a nice card."}]},
	{"id": "breakdown", "min": 0, "max": 3, "title": "The van won't start", "text": "Smoke from the hood, a smell like a burnt shoe. The route's worth nothing sitting still.",
		"opts": [
			{"t": "Pay the mechanic to rush it", "cost": 0.3, "ok": {}, "m": "Back on the road by noon."},
			{"t": "Fix it yourself", "p": 0.6, "ok": {"rep": 1}, "f": {"buff": [0.9, 3]}, "m": "A bit of duct tape and a prayer. It works.", "fm": "It ran badly, so did sales. Customers noticed."}]},
	{"id": "street_fair", "min": 0, "max": 5, "title": "The street fair is on", "text": "A fair takes over your block this weekend. Set up a stall and you could clean up. Or rain could.",
		"opts": [
			{"t": "Set up a stall", "cost": 0.15, "p": 0.7, "ok": {"cash": 0.7, "rep": 3}, "f": {}, "m": "Crowds, laughter, a very good day.", "fm": "It poured all afternoon. The stall floated away."},
			{"t": "Stay in and count boxes", "ok": {}, "m": "Quiet, safe, boring."}]},
	{"id": "blackout", "min": 3, "max": 7, "title": "Power cut at the depot", "text": "The grid is out across the dock. Freezer goods are sweating. A generator rental is on offer, but only if you decide now.",
		"opts": [
			{"t": "Rent a generator", "cost": 0.4, "ok": {}, "m": "The lights hum all night. Nothing spoils."},
			{"t": "Gamble it comes back", "p": 0.5, "ok": {}, "f": {"lose": 0.2}, "m": "The power returns at 3 a.m. Whew.", "fm": "It stayed dark. A fifth of the stock went off."}]},
	{"id": "walkout", "min": 4, "max": 7, "title": "The night shift grumbles", "text": "Three foremen came to your office with a petition and a plate of cookies. Both are strongly worded.",
		"opts": [
			{"t": "Raise their pay", "cost": 0.5, "ok": {"morale": 10}, "m": "Grudging smiles. Lunch is on you."},
			{"t": "Throw a pizza party", "cost": 0.15, "ok": {"morale": 4}, "m": "Pizza is a temporary fix, but a delicious one."},
			{"t": "Tell them to get back to work", "ok": {"morale": -12, "cash": 0.1}, "m": "They go. Quietly. The petition is under your door the next day."}]},
	{"id": "big_buyer", "min": 3, "max": 7, "title": "A restaurant chain wants volume", "text": "A buyer for a chain of diners wants a steady order. He will sign today if you do.",
		"opts": [
			{"t": "Sign the standing order", "ok": {"buff": [1.12, 7]}, "m": "A week of steady, predictable orders."},
			{"t": "Counter with a better price", "p": 0.5, "ok": {"buff": [1.22, 5]}, "f": {}, "m": "He blinks and says yes. You earn more per box.", "fm": "He shakes your hand and leaves. Another supplier took the order."}]},
	{"id": "threat", "min": 2, "max": 7, "title": "A rival leaves a note", "text": "A dead fish on your counter. A note: 'pay or the next one is a person.' Clearly somebody has a flair for theatre.",
		"opts": [
			{"t": "Pay for protection", "cost": 0.4, "ok": {"heat": -2}, "m": "The notes stop. The fish does not."},
			{"t": "Ignore him", "p": 0.55, "ok": {"rep": 2}, "f": {"lose": 0.15, "heat": 4}, "m": "It was a bluff, and everyone knows.", "fm": "Windows broken, boxes taken. He was not bluffing."},
			{"t": "Hire a watchman", "cost": 0.25, "ok": {"heat": -1, "rep": 1}, "m": "A large, calm man now sits by the door."}]},
	{"id": "investor", "min": 5, "max": 7, "title": "A banker has a venture", "text": "A smooth banker invites you to lunch and slides over a prospectus for a friend's new venture. The numbers are pretty. They always are.",
		"opts": [
			{"t": "Invest", "cost": 1.5, "p": 0.47, "ok": {"cash": 3.4}, "f": {}, "m": "The venture pays like a slot machine in July.", "fm": "The venture vanishes. So does the banker."},
			{"t": "Decline politely", "ok": {"rep": 1}, "m": "He says another time. There will not be another time."}]},
	{"id": "charity", "min": 4, "max": 7, "title": "The orphanage roof leaks", "text": "A priest asks very quietly if your business could help. He has the kind of eyes that make you check your wallet.",
		"opts": [
			{"t": "Fix the roof", "cost": 0.8, "ok": {"rep": 10, "heat": -3}, "m": "The whole district hears. The roof is the best in town."},
			{"t": "Send a modest donation", "cost": 0.2, "ok": {"rep": 3}, "m": "He blesses you. It might help."},
			{"t": "Send him away", "ok": {"rep": -2}, "m": "He leaves without arguing, which is worse."}]},
	{"id": "reporter", "min": 3, "max": 7, "title": "A reporter wants a tour", "text": "A bright young reporter wants to write about the 'self-made king of the docks'. She has a camera and a notepad, and neither one blinks.",
		"opts": [
			{"t": "Give her the grand tour", "p": 0.65, "ok": {"rep": 10, "buff": [1.08, 5]}, "f": {"heat": 8, "rep": -4}, "m": "A glowing article. Customers arrive with the paper in hand.", "fm": "She asked the wrong question, found the wrong door. Heat spikes."},
			{"t": "Send her away", "ok": {}, "m": "She files a short paragraph about a 'private man'."}]},
	{"id": "donation", "min": 6, "max": 7, "title": "The mayor's aide has a hand out", "text": "The mayor's office is raising money for a bridge nobody asked for. They will remember who gave.",
		"opts": [
			{"t": "Donate generously", "cost": 3.0, "ok": {"rep": 10, "heat": -8}, "m": "Photos on the courthouse steps. Police patrols avoid your street."},
			{"t": "Send a modest cheque", "cost": 1.0, "ok": {"rep": 2, "heat": -2}, "m": "Polite thanks. Polite nothing."},
			{"t": "Decline", "ok": {"heat": 5}, "m": "The aide smiles. His eyes do not."}]},
	{"id": "nephew", "min": 0, "max": 7, "title": "The sergeant's nephew needs a job", "text": "A nervous kid in a clean shirt, sent by a cop who matters. He is excellent at sweeping and at being related to people.",
		"opts": [
			{"t": "Give him a job", "cost": 0.1, "ok": {"heat": -6}, "m": "The sergeant is delighted. Heat cools off."},
			{"t": "Politely refuse", "ok": {"heat": 2}, "m": "The sergeant is unimpressed."}]}
]


static func st(b: Dictionary) -> Dictionary:
	if not b.has("deck"):
		b["deck"] = {"pending": {}, "done": {}, "gap_until": 0, "buff": {}, "seen": 0, "took": 0}
	return b["deck"]


static func card(id: String) -> Dictionary:
	for c in CARDS:
		if c.id == id:
			return c
	return {}


static func active(b: Dictionary) -> bool:
	return not PerroBiz.quiet(b)


static func stage(b: Dictionary) -> int:
	return clampi(Warehouses.stage(b), 0, 7)


## What a day is worth to you right now: recent daily takings, never under the stage's floor.
static func base(b: Dictionary) -> int:
	var books: Array = b.get("books", [])
	var tot := 0
	var n := 0
	for e in books.slice(-7):
		tot += int(e["in"])
		n += 1
	var avg: int = tot / n if n > 0 else 0
	return maxi(int(FLOOR[stage(b)]), avg)


static func price_mult(b: Dictionary) -> float:
	if not b.has("deck"):
		return 1.0
	var bf: Dictionary = b["deck"].get("buff", {})
	if bf.is_empty() or int(b.get("day", 0)) > int(bf.get("until", 0)):
		return 1.0
	return float(bf.get("mult", 1.0))


static func pending(b: Dictionary) -> Dictionary:
	var s := st(b)
	if s.pending.is_empty():
		return {}
	var c := card(str(s.pending.id))
	if c.is_empty():
		s.pending = {}
		return {}
	return c


static func _fmt(t: String, p: Dictionary) -> String:
	return t.replace("{good}", str(Business.GOODS.get(str(p.get("good", "cigarettes")), {"name": "stock"}).name).to_lower()).replace("{town}", str(p.get("town", "town")))


static func text_of(b: Dictionary) -> String:
	var c := pending(b)
	return "" if c.is_empty() else _fmt(str(c.text), st(b).pending)


## Button label: the option plus what it costs or may pay, in dollars.
static func opt_label(b: Dictionary, i: int) -> String:
	var c := pending(b)
	var o: Dictionary = c.opts[i]
	var B := base(b)
	var tag := ""
	if float(o.get("cost", 0.0)) > 0.0:
		tag = " (-$%s)" % Retro.fmt(roundi(float(o.cost) * B))
	elif float(o.get("ok", {}).get("cash", 0.0)) > 0.0:
		tag = " (+$%s)" % Retro.fmt(roundi(float(o.ok.cash) * B))
	if o.has("p"):
		tag += " [risky]"
	return str(o.t) + tag


## Which card may be dealt today.
static func _eligible(b: Dictionary, game: Node) -> Array:
	var s := st(b)
	var stg := stage(b)
	var out: Array = []
	for c in CARDS:
		if stg < int(c.min) or stg > int(c.max):
			continue
		if int(s.done.get(c.id, -99)) > game.day - COOL:
			continue
		if c.id in ["blackout", "walkout"] and Warehouses.count(b) == 0:
			continue
		if c.id == "rival_offer" and Business.stock(b) < 5:
			continue
		out.append(c)
	return out


## Deal a card (or not). Returns the morning line or "".
static func roll(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	if not active(b):
		return ""
	var s := st(b)
	if not s.pending.is_empty():
		if game.day - int(s.pending.day) >= EXPIRE:
			var old := pending(b)
			s.pending = {}
			s.gap_until = game.day + GAP
			return "The chance passed: %s." % str(old.get("title", "a deal")).to_lower()
		return ""
	if game.day < int(s.gap_until) or rng.randf() > CHANCE:
		return ""
	var pool := _eligible(b, game)
	if pool.is_empty():
		return ""
	var c: Dictionary = pool[rng.randi() % pool.size()]
	var goods: Array = GOODS_BY_STAGE[stage(b)]
	var town: String = Business.mname(Business.MARKETS[rng.randi() % Business.MARKETS.size()])
	s.pending = {"id": c.id, "day": game.day, "good": goods[rng.randi() % goods.size()], "town": town}
	s.done[c.id] = game.day
	s.seen = int(s.seen) + 1
	return "OPPORTUNITY: %s. Open the business (B) to decide, it waits %d days." % [c.title, EXPIRE]


static func decide(b: Dictionary, game: Node, i: int, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	var c := pending(b)
	if c.is_empty() or i < 0 or i >= c.opts.size():
		return ""
	var o: Dictionary = c.opts[i]
	var B := base(b)
	var cost := roundi(float(o.get("cost", 0.0)) * B)
	if cost > 0 and game.money < cost:
		return "You can't cover that ($%s)." % Retro.fmt(cost)
	var ctx: Dictionary = s.pending
	var ok := true
	if o.has("p"):
		ok = rng.randf() < float(o.p)
	if cost > 0:
		game._cash(-cost, c.title)
	var eff: Dictionary = o.get("ok", {}) if ok else o.get("f", {})
	var extra := _apply(b, game, eff, c, ctx, B)
	s.pending = {}
	s.gap_until = game.day + GAP
	s.took = int(s.took) + 1
	var msg: String = str(o.get("m", "")) if ok else str(o.get("fm", o.get("m", "")))
	game.remember("%s: %s" % [c.title, o.t])
	if extra != "":
		msg += " " + extra
	return msg


static func _apply(b: Dictionary, game: Node, e: Dictionary, c: Dictionary, ctx: Dictionary, B: int) -> String:
	var out: Array = []
	if e.has("cash") and float(e.cash) != 0.0:
		var amt := roundi(float(e.cash) * B)
		if amt > 0:
			game.income_counted = true
			game._gain(amt, 0, c.title)
			game.income_counted = false
			out.append("+$%s." % Retro.fmt(amt))
		else:
			game._cash(amt, c.title)
	if e.has("rep"):
		for d in Business.MARKETS:
			b.rep[d] = clampf(float(b.rep[d]) + float(e.rep), 0.0, 100.0)
	if e.has("heat"):
		b.heat = maxf(0.0, float(b.heat) + float(e.heat))
	if e.has("stockv"):
		var g: String = str(ctx.get("good", "cigarettes"))
		var per: int = int(Business.GOODS[g].base)
		var room := Business.capacity(b) - Business.stock(b)
		var n := mini(mini(MAX_BOXES, room), maxi(1, roundi(float(e.stockv) * B / float(per))))
		if n > 0:
			b.lots.append({"good": g, "qty": n, "quality": 4, "bad": false, "sup": "solid"})
			out.append("+%d boxes of %s." % [n, str(Business.GOODS[g].name).to_lower()])
		else:
			out.append("No room to store it, so it went to somebody else.")
	if e.has("lose") and Business.stock(b) > 0:
		var gone := 0
		for l in b.lots:
			var n2 := ceili(float(l.qty) * float(e.lose))
			l.qty = int(l.qty) - n2
			gone += n2
		b.lots = b.lots.filter(func(l): return int(l.qty) > 0)
		if gone > 0:
			out.append("-%d boxes." % gone)
	if e.has("morale") and Warehouses.count(b) > 0:
		var w := Warehouses.st(b)
		w["morale"] = clampf(float(w["morale"]) + float(e.morale), 0.0, 100.0)
	if e.has("buff"):
		var d: Array = e.buff
		st(b).buff = {"mult": float(d[0]), "until": int(b.get("day", game.day)) + int(d[1])}
		out.append("Prices %s%d%% for %d days." % ["+" if float(d[0]) >= 1.0 else "-", roundi(absf(float(d[0]) - 1.0) * 100.0), int(d[1])])
	if e.has("sellall"):
		var got := 0
		var left := 30
		for l in b.lots:
			var k := mini(int(l.qty), left)
			left -= k
			l.qty = int(l.qty) - k
			got += roundi(k * float(Business.GOODS[l.good].base) * float(e.sellall))
		b.lots = b.lots.filter(func(l): return int(l.qty) > 0)
		if got > 0:
			game.income_counted = true
			game._gain(got, 0, c.title)
			game.income_counted = false
			out.append("+$%s." % Retro.fmt(got))
	return " ".join(out)
