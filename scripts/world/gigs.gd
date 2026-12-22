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
	{"id": "pigeon_roof", "kind": "funny", "d": ["D", "M", ""], "who": "A doorman with a pigeon problem",
		"text": "The Don's building has a rooftop coop nobody admits to. 'Forty pigeons,' the doorman whispers. 'One has a ring on its leg with a phone number.'",
		"choices": [["Clear the roof ($40)", 40, 1, 2, "nerve", "You chase them off, keep the ring, and call the number. A very surprised priest answers.", "The pigeons win. Your hat is gone and so is your dignity."],
			["Leave them be", 0, 0, 1, "safe", "The doorman nods. Some things in this city are protected."]]},
	{"id": "parrot_secret", "kind": "funny", "d": ["F", "C", "Y", ""], "who": "A parrot that knows too much",
		"text": "A cafe parrot is squawking a name, an amount, and an address. A cop sits two tables over stirring his coffee very slowly.",
		"choices": [["Grab the bird ($60)", 60, 2, 2, "speed", "You cover the cage with your jacket and walk out whistling. The owner thanks you for the free cracker.", "The parrot recites the whole thing again on the way out. The cop writes it down."],
			["Buy it a cracker", 5, 0, 2, "safe", "The bird gets the cracker and a new favorite phrase: 'Thanks, buddy.'"]]},
	{"id": "judge_dog", "kind": "funny", "d": ["S", "J", "O", "B"], "who": "A judge in a bathrobe",
		"text": "A judge stands on his lawn at dawn in a robe, whistling. 'My poodle, Lady Justice, has run off. She bites. Don't say I told you.'",
		"choices": [["Find the poodle ($50)", 50, 1, 3, "nerve", "She was under a hedge two blocks over, with a stolen sock. The judge remembers your face, kindly.", "She bites you twice and escapes. The judge sighs: 'She does that.'"],
			["Say you didn't see her", 0, 0, 0, "safe", "He nods sadly. You hear her bark from his own garage as you leave."]]},
	{"id": "barber_shave", "kind": "funny", "d": ["R", "H", "D", ""], "who": "A made man in a barber chair",
		"text": "The barber is out sick. A capo sits wrapped in a towel with a straight razor on the tray. 'You've got steady hands,' he says. It is not a question.",
		"choices": [["Do the hot-towel shave ($45)", 45, 2, 2, "nerve", "You make small talk about nothing. He leaves asleep, smiling, tipped, and clean-shaven.", "You nick his chin. He is silent for a long minute. Then he laughs. Mostly."],
			["Call a real barber", 0, 0, 1, "safe", "The barber arrives with a cold and a grudge. The capo hardly notices you left."]]},
	{"id": "bad_singer", "kind": "funny", "d": ["U", "X", "E"], "who": "A cousin with a tape",
		"text": "Your cousin has a demo tape of himself singing 'Volare' and a theory that the radio DJ owes him. 'Get it on the air. Please. For the family.'",
		"choices": [["Bribe the DJ ($40)", 40, 1, 2, "nerve", "It airs at 3 a.m. Forty listeners call in. Thirty-nine are family.", "The DJ plays it as a comedy bit. Your cousin thinks he's a star."],
			["Lose the tape", 0, 0, 2, "safe", "The tape finds a nice river. The cousin blames the DJ. Peace is kept."]]},
	{"id": "sign_fix", "kind": "funny", "d": ["B", "Y", "C", ""], "who": "A pizzeria owner on a ladder",
		"text": "The sign says 'PIZZA & PASTA'. The painter ran out of A's and the owner swears the neighborhood won't notice. They will notice.",
		"choices": [["Repaint it right ($35)", 35, 1, 2, "nerve", "You get every letter back in order. He cries and feeds you for a week.", "You paint 'PIZZ & PSTA'. The street renames his place 'The Pizz'. It sticks."],
			["Call it art", 0, 0, 1, "safe", "He keeps it. A food blogger shows up the next day."]]},
	{"id": "fishing_don", "kind": "funny", "d": ["H", "E", ""], "who": "The Don, with two rods",
		"text": "The Don waits on the end of the pier at dawn with two rods and no bodyguards. 'Sit,' he says. 'Nobody talks business with a fish on.'",
		"choices": [["Sit and fish ($30)", 30, 3, 3, "nerve", "You catch nothing. He talks about his father for an hour. You walk away with a boss's trust.", "You catch his hat. He laughs for a long time and then stops."],
			["Ask about work", 0, 0, -1, "safe", "'No,' he says, and reels in. The pier is very quiet."]]},
	{"id": "bowling_league", "kind": "funny", "d": ["F", "M", "S"], "who": "A rival crew with matching shirts",
		"text": "A rival crew challenges your side to a bowling night. Matching shirts, a trophy, and a side bet on whose cousin is worse at it.",
		"choices": [["Roll for the family ($70)", 70, 2, 2, "nerve", "A turkey in the tenth. They hand over the trophy and a grudge you will enjoy.", "You bowl a seven. Your cousin bowls a four. You lose the bet and the shirt."],
			["Keep score", 15, 0, 2, "safe", "Someone has to be honest. They tip you for being honest."]]},
	{"id": "snow_driveway", "kind": "funny", "d": ["S", "J", "O"], "who": "A boss with in-laws on the way",
		"text": "Snow buried the boss's driveway and his in-laws arrive in an hour. 'You have a shovel?' he asks. He does not own a shovel.",
		"choices": [["Dig it out ($40)", 40, 1, 2, "nerve", "You finish as the headlights turn in. His mother-in-law says it's 'adequate'. High praise.", "The in-laws find you halfway through, red-faced. The boss pays you to disappear."],
			["Borrow a neighbor's", 10, 0, 1, "safe", "The neighbor wants a favor back. It's a reasonable one. Mostly."]]},
	{"id": "pay_widow", "kind": "favor", "d": ["R", "Y", "D", ""], "who": "A widow at her kitchen door",
		"text": "You are carrying an envelope for a crew member's widow. She asks you to sit. The kettle is on. She asks if he suffered.",
		"choices": [["Give her all of it ($0)", 0, 0, 4, "safe", "She holds your hand a long time. The crew hears about it, and respect follows."],
			["Keep a cut for the family", 40, 1, -2, "nerve", "She doesn't count it. You do. The kitchen feels very small.", "She counts it. She says nothing. You leave through a quiet door."]]},
	{"id": "lost_dog_capo", "kind": "funny", "d": ["S", "J", "R", ""], "who": "A capo's wife with an empty leash",
		"text": "A tiny dog trots up and sits on your shoe. The tag reads 'Mr. Biscuit'. Three blocks away a woman in furs is calling the name like a threat.",
		"choices": [["Return Mr. Biscuit ($60)", 60, 2, 3, "nerve", "She hugs the dog, then you, then asks who your mother is. A capo's wife remembers kindness for years.", "The dog bites her hand mid-hug. She blames you for the bite. Then forgives you. Mostly."],
			["Keep walking", 0, 0, -1, "safe", "The dog watches you leave. So does she."]]},
	{"id": "wrong_order", "kind": "funny", "d": ["D", "H", "F", ""], "who": "A pizza delivery kid",
		"text": "A kid hands you a box meant for the next table. Inside, a cake that says 'HAPPY RETIREMENT OFFICER DALE, WE'LL MISS THE ENVELOPES.'",
		"choices": [["Deliver it to Dale ($45)", 45, 1, 2, "nerve", "Dale cries into the cake. He swears he never took an envelope. You nod. He cuts you a slice.", "Dale is not Dale. He is the new captain. The cake goes in a bag marked evidence."],
			["Eat a slice, return it", 5, 0, 1, "safe", "The kid never said anything. The box looks the same. It was an excellent cake."]]},
	{"id": "parking_dispute", "kind": "funny", "d": ["M", "S", "C", ""], "who": "Two drivers and one spot",
		"text": "Two men in two sedans stand nose to nose over one parking spot. They look at you like you are a judge. Maybe you are.",
		"choices": [["Side with the older man ($35)", 35, 1, 2, "nerve", "He parks, tips you, and gives you a lecture on respect. The younger man learns a hard truth about knees.", "The younger man's cousin is nearby. Both of them chase you off."],
			["Split the difference", 10, 0, 1, "safe", "They each park half. The Buick on the corner is thrilled."]]},
	{"id": "wrong_plumber", "kind": "funny", "d": ["B", "Y", "J", ""], "who": "A stranger who thinks you're the plumber",
		"text": "A woman waves you inside. 'Finally! The plumber!' Her kitchen smells like soup and her husband's gambling debts. You know a name on the fridge.",
		"choices": [["Play along ($50)", 50, 2, 2, "nerve", "You fix nothing, eat well, and learn who her husband owes. A good lunch is rarely free.", "She finds the real plumber at the door. You leave via the back, soup in hand."],
			["Say who you are", 0, 0, 1, "safe", "She laughs and gives you a jar of pickles anyway."]]},
	{"id": "vinny_scheme", "kind": "funny", "d": ["F", "E", "U", ""], "who": "Cousin Vinny with a cooler",
		"text": "Cousin Vinny pops the lid. Frozen bananas, dipped in chocolate, on sticks. 'Fifty bucks and you're a partner. It's recession-proof.'",
		"choices": [["Invest $50", 50, 1, 1, "nerve", "In July it sells. It is December. He still hands you five dollars and a hug.", "The cooler leaks. So does the dream. Vinny asks to borrow your coat."],
			["Buy one banana", 3, 0, 2, "safe", "It is, honestly, good. Vinny cries."]]},
	{"id": "cop_directions", "kind": "funny", "d": ["D", "M", "S", ""], "who": "A lost patrolman",
		"text": "A patrol car slows. A young cop leans out. 'Excuse me, do you know how to get to the precinct? My GPS is, uh, a map.'",
		"choices": [["Send him the wrong way ($0)", 0, 1, 2, "nerve", "He drives to a duck pond. It is a long way back. Your Heat does not notice.", "He catches on and writes you up for 'knowing directions'. Hard to argue."],
			["Give him directions", 0, 0, 3, "safe", "He thanks you and mentions the sergeant is easy about Tuesdays. A cop owes you a tiny favor."]]},
	{"id": "lemonade_protection", "kind": "funny", "d": ["B", "S", "Y"], "who": "A kid with a lemonade stand",
		"text": "A girl in a visor holds up a sign: 'PROTECTION: $1'. She has a clipboard and what is clearly her father's sunglasses. 'Pay or the lemonade gets it.'",
		"choices": [["Pay up", 1, 0, 2, "safe", "She nods gravely. She will remember this. She will tell you things about the block that grown-ups don't."],
			["Extort her back ($5)", 5, 0, 1, "nerve", "She hands you a cup and a handwritten receipt. You are now a customer. And apparently a partner.", "She calls her brother. He is eleven. He is serious."]]},
	{"id": "found_wallet", "kind": "favor", "d": ["E", "H", "M", ""], "who": "A wallet on the sidewalk",
		"text": "A brown wallet sits by the curb with $90 inside and a driver's license of a man who looks a lot like your parish priest.",
		"choices": [["Return it ($25)", 25, 1, 3, "nerve", "It's the priest's twin brother. Father Dom will hear about this. In a good way.", "He isn't home. A neighbor takes the wallet and watches you leave. Never saw it again."],
			["Keep it ($90)", 90, 0, -2, "safe", "The next three days include a parking ticket, a spilled coffee, and a bird. Coincidence."]]},
	{"id": "radio_request", "kind": "funny", "d": ["U", "X", "C"], "who": "A DJ with a phone line open",
		"text": "A radio van sits by the curb, its DJ waving a phone. 'Request line! Dedicate a song to someone!' The 'Volare' tape is already cued.",
		"choices": [["Dedicate one to the Don's wife ($20)", 20, 1, 3, "nerve", "She hears it in the kitchen and cries into the sauce. You are mentioned at dinner. Twice.", "The DJ mispronounces her name. The Don's wife does not cry. She calls."],
			["Dedicate one to a cop", 0, 0, 1, "safe", "He pulls up beside you and listens. He doesn't say anything. He nods."]]},
	{"id": "lift_cousin", "kind": "funny", "d": ["H", "R", "E"], "who": "Paulie in a double-parked sedan", "ride": {"driver": "paulie", "to": "pizzeria"},
		"text": "Paulie leans over and pops the passenger door. 'Get in. Gino's. I'm buying. Don't touch the radio. Or the glove box.'",
		"choices": [["Get in (ride to Gino's)", 0, 0, 2, "safe", "You ride across town with Paulie, who explains the sky. He is always one crisis ahead of reality."],
			["Walk", 0, 0, 0, "safe", "Paulie shrugs and peels away. His knee is relieved."]]},
	{"id": "lift_tony", "kind": "funny", "d": ["M", "D", "U"], "who": "Tony, leaning on his car", "ride": {"driver": "tony", "to": "diner"},
		"text": "Tony taps the hood. 'Rosie's. Pie. I'm driving. Don't give me that face.' The engine sounds like a dying cat.",
		"choices": [["Ride along to Rosie's", 0, 0, 2, "safe", "Tony tells you everything he knows about pie and almost nothing about the city. You arrive happy."],
			["Pass", 0, 0, 0, "safe", "Tony waves. The engine coughs. He will make it. Probably."]]},
	{"id": "cee_lo", "kind": "dice", "d": ["F", "E", "H", ""], "who": "A back-room dice game",
		"text": "Behind the pool hall, four men kneel around a cracked bowl. Three dice. 'Cee-lo,' one says. 'Four-five-six wins. One-two-three loses. Everything else is a story.'",
		"choices": [["Roll for $40", 40, 1, 2, "nerve", "Four, five, six. The room goes silent. Then it explodes. Someone buys you a drink. Someone else buys it back.", "One, two, three. A man pats your shoulder. 'Nice try, kid.' It is not nice."],
			["Bet on the other guy", 20, 0, 1, "nerve", "He rolls double sixes. You collect and pretend you meant to.", "He rolls a trip of ones. You lose and are teased for a month."],
			["Just watch", 0, 0, 1, "safe", "You learn who cheats and who prays. Information is also a payout."]]},
	{"id": "light_the_boss", "kind": "etiquette", "d": ["D", "M", "U", ""], "who": "A boss with an unlit cigar",
		"text": "A boss steps out of a club and pats his pockets. No lighter. A hundred men have lit his cigars. A hundred men have also gotten it wrong.",
		"choices": [["Offer a light ($35)", 35, 2, 3, "nerve", "You cup the flame at the exact right beat. He nods once. He remembers it for ten years.", "The flame is too high. He flinches. He will remember that for ten years too."],
			["Hand him the lighter", 5, 0, 1, "safe", "He lights it himself. A small, safe respect."]]},
	{"id": "envelope_fold", "kind": "bribe", "d": ["D", "H", "M", ""], "who": "A building clerk with a thin smile",
		"text": "A permit clerk slides your paperwork back. 'Missing something,' he says, tapping the desk. The desk has a very specific gap for an envelope.",
		"choices": [["Slide a thick envelope ($80)", 80, 1, 1, "nerve", "The permit stamps itself. You have become the kind of man people can do business with.", "Too much. He thinks you are soft. His price doubles tomorrow."],
			["Slide a thin one ($30)", 30, 1, 2, "nerve", "He sighs, stamps, and calls you 'a professional'. You are not sure it was a compliment.", "Too little. He slides it back. You have insulted a man holding a stamp."]]},
	{"id": "count_the_take", "kind": "ledger", "d": ["B", "Y", "C", ""], "who": "Donna, buried in receipts",
		"text": "Donna is stacking bills in a shoebox, muttering. 'Seven short. Seven. Count with me. I will cut you if you cheat and love you if you don't.'",
		"choices": [["Count it ($40)", 40, 1, 2, "nerve", "You find the seven dollars. It was in a cannoli box. Donna kisses your head. Not kindly.", "You miscount by twelve. Donna recounts. The box is now a lecture."],
			["Make coffee instead", 0, 0, 1, "safe", "She works through it. The coffee helps. Nobody dies."]]},
	{"id": "safe_in_basement", "kind": "safe", "d": ["R", "J", "O"], "who": "An old man and a locked safe",
		"text": "An old man in a bathrobe has forgotten his safe's combination. 'I know it's one of three numbers. It is also my late wife's birthday. I do not remember her birthday.'",
		"choices": [["Try the dial ($70)", 70, 2, 2, "nerve", "Click. Click. Click. It opens. Inside: a letter, a gold watch, and her birthday written on the lid.", "You spin the dial too fast. It locks for the hour. The old man is lovely about it."],
			["Call a locksmith", 15, 0, 2, "safe", "The locksmith arrives, clucks his tongue, and opens it in four seconds. The old man tips you for sending him."]]},
	{"id": "lemon_race_taxi", "kind": "taxi", "d": ["Y", "X", "U", ""], "who": "A hurried tourist with a map",
		"text": "A tourist jumps into your back seat with three suitcases. 'Statue! Quick! My wife is already there. Maybe. She said maybe.'",
		"choices": [["Drive fast ($45)", 45, 1, 2, "speed", "You make the light, the ferry, and the joke. His wife is on the dock. She is not smiling. He tips big anyway.", "You miss the ferry. He sits on his suitcase and sighs. 'This is what I deserve.'"],
			["Take the scenic route", 20, 0, 3, "safe", "He sees the whole harbor. He tells you it was the best part of the trip. His wife agrees, later."]]},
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
