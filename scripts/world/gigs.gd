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
	{"id": "prot_bakery", "kind": "collect", "d": ["H", "D", "B", ""], "who": "A nervous baker",
		"text": "The baker's hands shake on the till. He's two weeks behind on his 'neighborhood insurance'. Behind him a rival's matchbook sits by the oven.",
		"choices": [["Smile and collect ($70)", 70, 2, 2, "nerve", "He pays in coins and a loaf the size of a pillow. The matchbook goes in the oven.", "He pays half and swears the rival came first. You leave with bread and doubt."],
			["Lean on him ($110)", 110, 1, -2, "nerve", "He pays in full and never meets your eye. Word gets round that you aren't gentle.", "He sobs, you wince, a customer sees. You leave empty-handed and ashamed."],
			["Forgive the week", 0, 0, 3, "safe", "He cries, hugs you, and the whole street hears. Free bread for life, and loyalty money can't buy."]]},
	{"id": "loan_debtor", "kind": "debt", "d": ["R", "Y", "E", ""], "who": "A debtor with a new hat",
		"text": "You find the man who owes the family. He's wearing a very new hat. 'I can explain the hat,' he says, which is not what anyone asked.",
		"choices": [["Take the hat and the money ($80)", 80, 2, 1, "nerve", "The hat goes to the family. The money goes too. He looks naked without it.", "He bolts out the back. You get the hat only. It doesn't fit."],
			["Extend the loan, interest up", 25, 1, 0, "safe", "You write a bigger number in a smaller book. He thanks you, which is the worst part."]]},
	{"id": "cop_envelope", "kind": "bribe", "d": ["D", "H", "M", ""], "who": "Captain Doyle's bagman",
		"text": "A plain car idles beside you. 'Captain says the envelope is a day late,' the driver murmurs. 'Captain's kid wants a pony. Captain is not joking.'",
		"choices": [["Pay him and add a pony fund", 0, 0, 2, "safe", "The envelope is accepted. A small horse is mentioned in the next newspaper. Heat cools.", ""],
			["Short him, keep the cash ($50)", 50, 0, -3, "nerve", "He takes it, counts it, says nothing. Your tail light gets a ticket anyway.", "He counts it twice. The pony fund becomes your problem."]]},
	{"id": "witness_talk", "kind": "witness", "d": ["M", "U", "X", ""], "who": "A shaken witness",
		"text": "A woman saw something at Pier 9. She's folding the same towel for the fourth time. 'I don't want trouble,' she says. 'I want my cat back from the vet.'",
		"choices": [["Pay for the vet ($60)", 60, 1, 3, "nerve", "The cat comes home. So does her memory loss. She waves from the window.", "She takes the money but looks over your shoulder. A patrol car turns the corner."],
			["Scare her", 90, 0, -3, "nerve", "She remembers nothing, shaking. The block remembers you.", "She calls the cops anyway. You leave quicker than you came."],
			["Walk away", 0, 0, 0, "safe", "You leave her to the towel. Some witnesses fix themselves."]]},
	{"id": "wedding_crash", "kind": "crash", "d": ["U", "S", "D", ""], "who": "A wedding with the wrong rivals",
		"text": "A rival's cousin is getting married and the card box sits unwatched by the cake. A waiter winks. 'Only if you stay for the dancing.'",
		"choices": [["Lift the card box ($120)", 120, 2, 1, "nerve", "You exit via the cake truck with an envelope box and frosting on your sleeve. Best job all year.", "A bridesmaid screams, a tray flies, you leave covered in buttercream and no box."],
			["Dance with the bride's aunt", 15, 0, 3, "safe", "She leads. You lose, but you win the room. A brother-in-law tips you."]]},
	{"id": "stakeout_night", "kind": "stakeout", "d": ["E", "H", "F", ""], "who": "Your cousin with a thermos",
		"text": "Your cousin wants you to watch a warehouse door till dawn. He has a thermos, a sandwich, and a theory about the night shift.",
		"choices": [["Stay till dawn ($55)", 55, 2, 2, "nerve", "At 4 a.m. a van arrives, backs in, and unloads fish. Real, confusing fish. You report it. He is vindicated.", "You fall asleep at 2. He eats your sandwich. Nothing happens, loudly."],
			["Bring your own sandwich", 0, 0, 1, "safe", "You skip the work and keep the company. He says it's the best stakeout he's had."]]},
	{"id": "inspector_visit", "kind": "inspect", "d": ["D", "M", "H", ""], "who": "A city inspector with a clipboard",
		"text": "A man with a clipboard walks into your front like he owns the building. 'Fire exits,' he says. 'And whatever you've got behind the freezer.'",
		"choices": [["Offer a bottle", 40, 1, 1, "nerve", "He has 'found no violations' and a new favorite brand. The clipboard goes in the freezer.", "He recognizes the brand. He writes a lot. The front closes for a day."],
			["Offer a favor instead", 0, 0, 2, "safe", "He needs his nephew's car fixed. By Thursday, you have a friend at City Hall."]]},
	{"id": "dead_drop", "kind": "drop", "d": ["B", "C", "F", ""], "who": "An envelope in a hollow tree",
		"text": "The note said the third tree past the swing set. There's an envelope there and a boy on the swings pretending not to watch.",
		"choices": [["Take it quietly ($45)", 45, 1, 1, "nerve", "You pocket the envelope. The boy gives you a thumbs up. You tip him a dollar for silence.", "A stranger snags the envelope first. The boy shrugs, mouthing 'sorry.'"],
			["Ask the boy what he saw", 10, 0, 2, "safe", "He describes a man in a green hat in painful detail. You pay him for being a better lookout than you."]]},
	{"id": "cook_for_boss", "kind": "favor", "d": ["Y", "X", "R", ""], "who": "A cook with a grudge",
		"text": "Don's birthday is tonight and the sauce recipe vanished with the old cook. The kitchen is in panic. 'You,' says the new cook. 'Find me basil. Real basil.'",
		"choices": [["Hunt down real basil ($50)", 50, 1, 3, "speed", "You find a grandmother with a window box. The sauce is perfect. The Don cries into his napkin.", "You bring mint. The sauce is a talking point for years."],
			["Say you're busy", 0, 0, -1, "safe", "The kitchen manages with dried basil. The Don notices. The Don always notices."]]},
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
