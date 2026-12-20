class_name Gigs
## Street side activities (street race, taxi fare, tail a car). They ride on the random encounter queue:
## Game.start_encounter sometimes picks one, and a gig never repeats (facts.gig_seen).
## Each choice: [label, cash, respect, rep, kind, win text, lose text]. kind: "speed" (car speed helps),
## "nerve" (flat odds), "safe" (always wins). Cash is the win payout; losing costs a smaller amount.

const GIGS := [
	{"id": "race_bridge", "kind": "race", "d": ["E", "D", ""], "who": "A kid in a primer-grey coupe",
		"text": "A kid pulls alongside at the light and revs. \"Bridge to the grain silo. Fifty bucks. Winner buys nothing, loser buys silence.\"",
		"choices": [["Race him ($50 on the line)", 50, 2, 2, "speed", "You hit the silo a full car length ahead. He hands over the cash and asks, politely, what you put in the engine.", "He wins by a bumper. You pay, and he honks the whole way home."],
			["Wave him off", 0, 0, 0, "safe", "He shrugs and screeches off alone. Some people just need the road."]]},
	{"id": "race_docks", "kind": "race", "d": ["H", "E", ""], "who": "Dockhands with a stopwatch",
		"text": "Three dockhands wave you down by the cranes. They're timing laps around the container yard, a dollar a head in the pot, and you look fast.",
		"choices": [["Take the fast lap", 40, 2, 2, "speed", "You beat the record. They carry the stopwatch around like a trophy and you get the pot.", "You clip a pallet and slide the last corner. They keep the pot and your dignity."],
			["Time the others", 5, 1, 1, "safe", "You hold the stopwatch. Everyone lies about their time except you. They tip you for being honest."]]},
	{"id": "race_hill", "kind": "race", "d": ["S", "J", "O"], "who": "A teenager with his dad's convertible",
		"text": "A teenager in a convertible two sizes too big for him challenges you to the top of the hill. His friends are filming with their eyes.",
		"choices": [["Beat him up the hill ($30)", 30, 1, 2, "speed", "You win. The kids stare. His dad's convertible has never been so ashamed.", "He wins. He will tell this story at his wedding."],
			["Let him win", 0, 0, 3, "safe", "You let him win. The friends cheer. He floats off, and somebody's mother thanks you later."]]},
	{"id": "taxi_wedding", "kind": "taxi", "d": ["D", "M", "U", "O"], "who": "A bride in a hurry",
		"text": "A bride in full dress is running down the street waving a shoe. \"My cab died. The church is across town. Please.\"",
		"choices": [["Drive her ($45)", 45, 1, 3, "speed", "You make it with a minute to spare. She kisses your cheek, the groom shakes your hand, and the priest blesses your tires.", "You hit every red light. She walks the last block in tears. She still tips, a little."],
			["Say you're busy", 0, 0, -2, "safe", "She finds another ride. The block remembers."]]},
	{"id": "taxi_priest", "kind": "taxi", "d": ["H", "O", "X", ""], "who": "A priest with a heavy bag",
		"text": "A priest asks for a lift to the other side of town. His bag clinks. He says it's candlesticks. It is not candlesticks.",
		"choices": [["Drive him, ask nothing ($35)", 35, 1, 2, "nerve", "He pays in small bills and blesses you twice. You feel about as clean as you can in this line of work.", "A patrol car trails you for six blocks. The priest prays. You both sweat."],
			["Ask what's in the bag", 0, 0, 0, "safe", "\"Candlesticks.\" He smiles. The clinking is the loudest candlesticks you ever heard. You drop him off in a thoughtful silence."]]},
	{"id": "taxi_chef", "kind": "taxi", "d": ["Y", "X", "C", "F", ""], "who": "A chef carrying a soup pot",
		"text": "A chef flags you down holding a huge soup pot. \"Restaurant opening in nine minutes. If the soup is late, I am dead. Go.\"",
		"choices": [["Drive carefully ($40)", 40, 1, 3, "nerve", "Not a drop spilled. The restaurant fills with applause and soup steam. You eat free for life.", "You take a corner too fast. Half the soup is on the seat. He pays anyway, quietly, with a look."],
			["Floor it", 60, 1, 3, "speed", "You make it in six minutes with a pot full of soup. He cries and you're a legend.", "The pot flips. Soup everywhere. You both laugh, then stop laughing."]]},
	{"id": "tail_cheater", "kind": "tail", "d": ["U", "M", "D", ""], "who": "A woman in dark glasses",
		"text": "A woman slips into your passenger seat. \"Follow the grey sedan. Not too close. My husband says he's at the dentist.\"",
		"choices": [["Tail the sedan ($60)", 60, 2, 2, "nerve", "He pulls up to a flower shop, then a jeweler. It's her anniversary gift. She cries, you leave, nobody dies.", "You get spotted at a light. The sedan loses you. She still pays, but sighs for a full minute."],
			["Refuse", 0, 0, 0, "safe", "She gets out and walks. You never learn which kind of ending it was."]]},
	{"id": "tail_courier", "kind": "tail", "d": ["R", "E", "H", ""], "who": "A bartender with a hunch",
		"text": "A bartender nods at a delivery truck. \"That truck goes somewhere before it goes anywhere. Find out where, and the next round's on me for a year.\"",
		"choices": [["Follow the truck ($50)", 50, 3, 2, "nerve", "It stops at a back door, three men carry out nothing, and you write it down. The bartender pays and calls you 'sharp'.", "You lose the truck at a railway crossing. He shrugs, buys you one drink, and looks away."],
			["Stay out of it", 0, 0, 0, "safe", "Whatever the truck was doing, it's still doing it. Sometimes ignorance is a pension."]]},
	{"id": "tail_kid", "kind": "tail", "d": ["S", "B", "C", "F"], "who": "A worried mother",
		"text": "A mother grabs your window. \"My son skips school every Thursday and won't say where. Please, follow him. I'll pay.\"",
		"choices": [["Follow him ($30)", 30, 1, 3, "nerve", "He's feeding a three-legged stray in a lot. You tell her he's in trouble only for kindness. She cries and pays.", "He spots you. He glares, runs, and the dog watches you leave. She pays anyway, but you feel bad."],
			["Decline", 0, 0, -1, "safe", "She watches you drive away. The block hears about it by dinner."]]},
]

## Pick a gig that fits this district and hasn't happened yet. Returns its index in GIGS or -1.
static func pick(game, district: String) -> int:
	var seen: Array = game.facts.get("gig_seen", [])
	var pool := []
	for i in GIGS.size():
		if not i in seen and (district in GIGS[i].d or "" in GIGS[i].d):
			pool.append(i)
	return -1 if pool.is_empty() else pool[randi() % pool.size()]

static func mark_seen(game, i: int) -> void:
	var seen: Array = game.facts.get("gig_seen", [])
	seen.append(i)
	game.facts["gig_seen"] = seen

## Odds of winning a choice. Faster cars and a good name in the district help.
static func odds(game, kind: String, district: String) -> float:
	if kind == "safe":
		return 1.0
	var s: float = Cars.speed(game, game.vehicle) if game.vehicle != "" else 1.0
	var base := 0.5 + 0.12 * (s - 2.0) if kind == "speed" else 0.65 + 0.04 * (s - 2.0)
	return clampf(base + 0.02 * Reputation.get_rep(game, district), 0.15, 0.95)

## Resolve choice k of gig i with a roll in [0,1). Returns {text, won, cash}. Applies cash, respect and reputation.
static func resolve(game, i: int, k: int, roll: float) -> Dictionary:
	var g: Dictionary = GIGS[i]
	var c: Array = g.choices[k]
	var d: String = game.facts.get("gig_dist", "")
	var won: bool = roll < odds(game, c[4], d)
	var cash := 0
	var text: String = c[5]
	if won:
		cash = int(round(c[1] * Reputation.pay_mult(game, d)))
		game._gain(cash, c[2], g.who)
		var note: String = Reputation.add(game, d, c[3])
		if note != "":
			game.news.emit(note)
	else:
		text = c[6] if c.size() > 6 else c[5]
		var loss := mini(int(c[1] / 2), game.money)
		game._gain(-loss, 0, g.who)
		var note2: String = Reputation.add(game, d, -1)
		if note2 != "":
			game.news.emit(note2)
	game.remember("%s: %s." % [g.kind.capitalize(), g.who.to_lower()])
	return {"text": text, "won": won, "cash": cash}
