extends Node
## Autoload "Game": every rule and all story state, as plain variables (easy to save).
## No drawing here. Scenes ask Game.talk() for dialogue, passing the player's pick back in.
## Gangs, cast and jobs follow /mnt/project-files/design/mafia/gangs-and-jobs.md (writer thread).

signal changed # money, respect, job, people or gangs moved: refresh the HUD
signal news(text: String) # something happened that the player should hear about
signal text_received # a text was queued in pending_texts: the phone UI shows it
signal text_replied(id: String, key: String) # the player picked a reply option

const SAVE_PATH := "user://save.json"
const RANKS := [[0, "Runner"], [25, "Associate"], [60, "Soldier"], [120, "Capo"], [250, "Underboss"], [500, "Boss"]]

## The 7 gangs. playable ones (Romano, Kim, Hernandez) appear at New Game; ready = intro is built.
## The rest live in the world as rivals and side characters (Ocampo is never playable).
## rel = how this gang starts out feeling about a Romano recruit (rival -30, ally +20).
const FACTIONS := {
	"romano": {"name": "The Romano Family", "culture": "Italian", "leader": "Sal Romano", "boss": "sal", "color": "e76f51", "playable": true, "ready": true, "rel": 20,
		"pitch": "You wash dishes at Nonna Lucia's in Little Harbor. One night she hands you a bakery box for Mr. Romano."},
	"hernandez": {"name": "The Hernandez Cartel", "culture": "Mexican", "leader": "Gabriel Hernandez", "boss": "gabriel", "color": "f4a261", "playable": true, "rel": -30,
		"pitch": "You drive a produce truck in Southside. Gabriel's nephew needs one extra crate of very fresh limes moved."},
	"kim": {"name": "The Kim Syndicate", "culture": "Korean", "leader": "Dooho Kim", "boss": "dooho", "color": "2a9d8f", "playable": true, "rel": 0,
		"pitch": "You wait tables at a Midtown karaoke bar. You never forget an order and never talk. Somebody noticed."},
	"santos": {"name": "The Santos Outfit", "culture": "Puerto Rican / Cuban", "leader": "Rosa Santos", "boss": "", "color": "e9c46a", "playable": false, "rel": 20,
		"pitch": "You run the coat check at an Uptown club, and you stopped a drunk from hurting the band."},
	"dixon": {"name": "The Dixon Boys", "culture": "Rural American", "leader": "Earl Dixon", "boss": "", "color": "a0703a", "playable": false, "rel": 0,
		"pitch": "You pump gas on the edge of the city. Earl's cousin Wade needs a \"keg of pickles\" hauled to a barn."},
	"ocampo": {"name": "The Ocampo Crew", "culture": "Filipino", "leader": "Rayven Ocampo", "boss": "", "color": "d45d8a", "playable": false, "rel": -15,
		"pitch": "You ride deliveries for a Filipino grocery. Rayven's cousin Joy needs a crate of ube jam, a parrot and a karaoke machine taken to a \"birthday\"."},
	"pastel": {"name": "The Pastel Bratva", "culture": "Ukrainian / Russian", "leader": "Tal Pastel", "boss": "", "color": "7d8fb3", "playable": false, "rel": 0,
		"pitch": "You fix cars in Brighton Row. Tal's driver brings in a car with \"a small noise\" that needs a test drive."},
	"jackson": {"name": "The Jackson Crew", "culture": "Black American", "leader": "Walter Jackson", "boss": "walter", "color": "6a8fd4", "playable": false, "rel": 10,
		"pitch": "You sweep hair at Mr. Jackson's barbershop. A regular leaves a coat behind, and the coat is part of the service."},
}

## suit, skin, hat: how each person looks in the views. gang "" = nobody's.
const PEOPLE := {
	"lucia": {"name": "Nonna Lucia", "role": "Runs the restaurant. Knows all the gossip.", "faction": "romano", "suit": "2b2b2b", "skin": "e8c4a0", "hat": false},
	"sal": {"name": "Sal Romano", "role": "Boss of the Romano family", "faction": "romano", "suit": "3b2f2a", "skin": "e0b48c", "hat": true},
	"tony": {"name": "Tony \"Tone\" Marchetti", "role": "Sal's right-hand man", "faction": "romano", "suit": "264653", "skin": "d9a77e", "hat": false},
	"paulie": {"name": "Paulie Esposito", "role": "Veteran grunt. Bad knee.", "faction": "romano", "suit": "6b5a45", "skin": "e4b890", "hat": true},
	"vince": {"name": "Vince Ricci", "role": "Grunt. Your friend. Eager.", "faction": "romano", "suit": "8a4f3a", "skin": "f0c8a8", "hat": false},
	"park": {"name": "Mr. Park", "role": "Owns Sunshine Cleaners", "faction": "", "suit": "e9e2cf", "skin": "eccaa4", "hat": false},
	"gino": {"name": "Gino Russo", "role": "Owns Gino's Pizzeria", "faction": "", "suit": "f1ede4", "skin": "e0b090", "hat": false},
	"ray": {"name": "Detective Ray Walsh", "role": "A cop. Always \"off duty\".", "faction": "", "suit": "5a6e8a", "skin": "f0c8a8", "hat": true},
	"nicky": {"name": "Nicky \"Two-Times\" Rossi", "role": "Street hustler. Knows everybody, twice.", "faction": "", "suit": "a07a3a", "skin": "e4b890", "hat": true},
	"rosa": {"name": "Rosa Santos", "role": "Head of the Santos Outfit", "faction": "santos", "suit": "b0303a", "skin": "c8946a", "hat": false},
	"walter": {"name": "Walter Jackson", "role": "Head of the Jackson Crew. Runs the barbershop and the funeral home.", "faction": "jackson", "suit": "2e3a5a", "skin": "7a4a2e", "hat": true},
	"tal": {"name": "Tal Pastel", "role": "Head of the Pastel Bratva", "faction": "pastel", "suit": "4a5a3a", "skin": "f0c8a8", "hat": false},
	"gabriel": {"name": "Gabriel Hernandez", "role": "Head of the Hernandez Cartel", "faction": "hernandez", "suit": "7a3a22", "skin": "a8714a", "hat": false},
	"dooho": {"name": "Dooho Kim", "role": "Head of the Kim Syndicate", "faction": "kim", "suit": "22303a", "skin": "eccaa4", "hat": false},
}

## Free runs after chapter one: [person, place, what you carry].
const RUNS := [
	["gino", "pizzeria", "a box of \"tomatoes\""], ["park", "cleaners", "a bag of \"laundry\""],
	["tal", "bathhouse", "a sealed note from Sal"], ["ray", "diner", "an envelope of \"parking tickets\""],
	["dooho", "karaoke", "a very polite fruit basket"],
]

var gang := "romano"
var money := 20
var respect := 0
var day := 1
var story := 0
var item := ""
var job := {}
var facts := {}
var people := {} # id -> {met, alive, rel}
var reps := {} # gang id -> -100..100, how that gang feels about you
var memories: Array = [] # "Day 2: ..." lines, newest last
var player_tile := Vector2i(10, 14)
var pending_call := {} # {id, text}: someone will phone you next time you're on the map
var pending_texts: Array = [] # {id, text, options: [{key, label, reply}]}, shown by the phone UI
var location := "" # "" on the city map, else the interior id you are inside


func new_game(start_gang := "romano") -> void:
	gang = start_gang
	money = 20
	respect = 0
	day = 1
	story = 0
	item = ""
	facts = {}
	memories = []
	people = {}
	for id in PEOPLE:
		people[id] = {"met": false, "alive": true, "rel": 0}
	reps = {}
	for f in FACTIONS:
		reps[f] = FACTIONS[f].rel
	player_tile = City.new().places.lucia.door
	location = "kitchen" # the Romano intro starts at the sink in Nonna Lucia's kitchen
	_set_job("Finish your shift", "You wash dishes at Nonna Lucia's. She wants a word. Walk over and click her.", "lucia", "lucia")
	remember("Another night at the sink in Nonna Lucia's kitchen.")


# ---------- small helpers ----------
func person_name(id: String) -> String:
	return PEOPLE[id].name


func rank() -> String:
	var r: String = RANKS[0][1]
	for pair in RANKS:
		if respect >= pair[0]:
			r = pair[1]
	return r


func next_rank() -> Array: # [respect needed, name] or [] at the top
	for pair in RANKS:
		if respect < pair[0]:
			return pair
	return []


static func feeling(v: int) -> String:
	if v <= -50: return "Enemy"
	if v <= -15: return "Cold"
	if v < 15: return "Neutral"
	if v < 50: return "Friendly"
	return "Loyal"


static func stance(v: int) -> String:
	if v <= -50: return "At war"
	if v <= -15: return "Rivals"
	if v < 0: return "Wary"
	if v < 20: return "Neutral"
	if v < 50: return "Friendly"
	return "Allies"


func remember(text: String) -> void:
	memories.append("Day %d: %s" % [day, text])
	if memories.size() > 30:
		memories.pop_front()


func _set_job(title: String, text: String, place: String, person: String, extra := {}) -> void:
	job = {"title": title, "text": text, "place": place, "person": person}
	job.merge(extra)
	changed.emit()


func _gain(cash: int, resp: int) -> void:
	var old := rank()
	money += cash
	respect = maxi(0, respect + resp)
	if rank() != old and resp > 0:
		news.emit("Promoted: you are now a %s." % rank())
		remember("Rose to %s." % rank())
	if cash > 0:
		Audio.cash()
	elif resp > 0:
		Audio.reward()
	changed.emit()


func _rel(id: String, n: int) -> void:
	people[id].rel = clampi(people[id].rel + n, -100, 100)


func _rep(f: String, n: int) -> void:
	reps[f] = clampi(reps[f] + n, -100, 100)


## People who are at this place right now (alive, and placed there by the city or a room).
func alive(id: String) -> bool:
	return people[id].alive


# ---------- story events ----------
## Sleeping at your apartment moves the day on. Some news only happens overnight.
func sleep() -> String:
	day += 1
	var msg := "You sleep. It is now day %d." % day
	if story == 8:
		people.nicky.alive = false
		story = 9
		remember("Nicky \"Two-Times\" Rossi was found dead by Pier 4.")
		msg = "Morning paper: LOCAL MAN FOUND IN HARBOR. It's Nicky Rossi. Two-Times."
		Audio.bad()
		send_text("tony", "Kid, check the paper. Nicky's dead. Sal's about to call you. Pick up.", [
			{"key": "ok", "label": "Understood.", "reply": "Good. Pier 9 after."},
			{"key": "what", "label": "What happened?", "reply": "Harbor. That's all I got. Pick up the phone."}])
		send_call("sal", "Kid. It's Sal. You see the paper? It's Nicky. Get down to Pier 9. Now. And don't stop for cannoli.")
		_set_job("See Sal", "Something has happened. Sal wants you at the Pier 9 Warehouse.", "docks", "sal")
	changed.emit()
	return msg


# ---------- phone ----------
## One call to send the player a text. options: [{key, label, reply}] (reply is the contact's answer, optional).
## Listen for text_replied(id, key) to react to the pick.
func send_text(id: String, text: String, options: Array = []) -> void:
	pending_texts.append({"id": id, "text": text, "options": options})
	text_received.emit()


## One call to make someone phone the player. Declining never loses it: it rings again later.
func send_call(id: String, text: String) -> void:
	pending_call = {"id": id, "text": text}


## What the caller says when you answer. Clears the pending call.
func call_text(id: String) -> Dictionary:
	var t: String = pending_call.get("text", "...") if pending_call.get("id", "") == id else "..."
	pending_call = {}
	people[id].met = true
	return {"name": person_name(id), "text": t, "options": []}


## Declined: no penalty and the mission is not locked. The call stays queued and the phone rings again later.
func ignore_call() -> void:
	pass


# ---------- dialogue ----------
## Returns {name, text, options: [[label, choice], ...]}. Empty options means just "Goodbye".
## Each person's lines check facts, so people bring up what you did and who died.
func talk(id: String, choice := "") -> Dictionary:
	var first: bool = not people[id].met
	if first:
		people[id].met = true
		changed.emit()
	var r := {"name": person_name(id), "text": "", "options": []}
	# a delivery run to this person comes before small talk
	if job.get("run", false) and job.person == id:
		if choice == "":
			r.text = "That for me? Finally."
			r.options = [["Hand over %s" % job.item, "deliver_run"]]
		else:
			var pay: int = job.pay
			_gain(pay, 3)
			_rel(id, 3)
			var f: String = PEOPLE[id].faction
			if f != "" and f != gang:
				_rep(f, 3)
			item = ""
			r.text = "Pleasure doing business. Tell Sal I said hi. ($%d, +3 respect)" % pay
			_set_job("Free runs", "Ask Sal at Pier 9 for more work, or explore the city and meet people.", "docks", "sal")
		return r
	call("_talk_" + id, r, choice, first)
	return r


func _talk_lucia(r: Dictionary, c: String, _first: bool) -> void:
	if story == 0:
		match c:
			"":
				r.text = "Dishes done? Good boy. You know, you don't talk much. Two years at my sink and not one word to the customers. I like that."
				r.options = [["Just doing my job, Nonna.", "humble"], ["Any chance of a raise?", "raise"]]
			"humble", "raise":
				if c == "humble":
					_rel("lucia", 5)
					r.text = "Humble, too! My late husband was humble. Then he wasn't. Then he was late."
				else:
					r.text = "A raise! Ha! ...Maybe. Maybe there's a way you make a little extra."
				r.text += "\n\nTake this box to Mr. Romano at the docks. Pier 9. Don't open it. Don't eat it. Especially, don't eat it."
				r.options = [["Sure, Nonna.", "take"]]
			_:
				story = 1
				item = "Bakery box"
				remember("Nonna Lucia sent you to Mr. Romano with a bakery box.")
				r.text = "Go out the back door. And walk like a normal person, not like a person carrying a box."
				_set_job("Bread run", "Take Nonna Lucia's bakery box to Mr. Romano inside the Pier 9 Warehouse.", "docks", "sal")
		return
	if facts.has("letter_lie") and story >= 12:
		r.text = "Nicky's mother wrote me. She says he slipped on the pier. Nicky never slipped in his life. Somebody's lying to that poor woman, and I'll find out who."
	elif facts.has("letter_truth") and story >= 12:
		r.text = "Nicky's mother wrote me. She knows what happened. She's lighting a candle for him, and one for whoever tells the truth around here. That was you, huh?"
	elif facts.has("letter_paid") and story >= 12:
		r.text = "Nicky's mother sent a thank-you card for the money. Twenty dollars! In Palermo that's a cow."
	elif not people.nicky.alive:
		r.text = "Poor Nicky. He always paid for his coffee. Eventually."
	elif facts.has("ate_cannoli"):
		r.text = "Tony tells me you ate a cannoli out of Sal's box. Good! You're too skinny. Next time, take two."
	else:
		r.text = ["You hungry? Sit. Eat. Then talk.", "Mrs. Bianchi's son is dating a Hernandez girl. Don't tell anybody. Tell everybody.", "Sal's on a diet. That's why the box. Don't ask what's in the box."][randi() % 3]


func _talk_sal(r: Dictionary, c: String, _first: bool) -> void:
	match story:
		0:
			r.text = "Who are you? Go wash something."
		1:
			if c == "":
				r.text = "My cousin Carmine, you know he fell asleep at a funeral? His own brother's. Anyway. You're Lucia's dishwasher. What've you got?"
				r.options = [["Hand over the box", "give"], ["Eat one cannoli first, then hand it over", "eat"]]
				return
			item = ""
			if c == "eat":
				facts.ate_cannoli = true
				_rel("tony", -5)
				remember("Ate one of Sal's cannoli on the way. Tony noticed.")
				r.text = "TONY: Box is light, boss. Kid's got powdered sugar on his chin.\n\nSAL: Ha! Brave. Stupid, but brave. "
			else:
				_rel("tony", 5)
				r.text = "TONY: Box weighs right, boss.\n\nSAL: Good. "
			_rel("sal", 5)
			_gain(10, 5)
			story = 2
			remember("Met Sal Romano. He gave you $10 and more work.")
			r.text += "Lucia says you keep quiet. Quiet I can use. Here's ten. Tone, give the kid something to do. ($10, +5 respect)"
			_set_job("Talk to Tony", "Tony Marchetti has a job for you, right here in the warehouse.", "docks", "tony")
		2, 3, 4, 5, 6, 7:
			r.text = ["Do what Tone and Paulie tell you. Unless it's stupid. Then ask me.", "When I was your age I carried bread too. Real bread. Different times.", "You eat today? Thin men get pushed around."][randi() % 3]
		8:
			r.text = "Go home, kid. Sleep. You look like my brother-in-law, and he's been dead two years."
		9:
			if c == "":
				r.text = "Nicky Rossi's dead. Fished out by Pier 4 this morning. He ran numbers for us, sometimes, when he remembered.\n\nNobody touches people in my neighborhood. Find out who did it. Ray Walsh, the cop who eats at Rosie's Diner, hears everything."
				r.options = [["I'll find out.", "go"]]
			elif c == "go":
				r.text = "One more thing. Somebody has to write to Nicky's mother in Palermo. You knew him. You do it.\n\nWhat do you tell her?"
				Audio.letter_home()
				r.options = [["The truth: he was killed over a debt.", "truth"], ["A kind lie: he slipped on the pier.", "lie"], ["Say little, and send her $20.", "pay"]]
			else:
				Audio.letter_seal()
				if c == "truth":
					facts.letter_truth = true
					remember("Wrote Nicky's mother the truth.")
					r.text = "The truth. Hm. She'll cry harder, but she'll cry at the right people."
				elif c == "lie":
					facts.letter_lie = true
					remember("Wrote Nicky's mother that he slipped on the pier.")
					r.text = "A slip. Okay. Lies are like cannoli, kid. Easy to make, hard to stop at one."
				else:
					facts.letter_paid = true
					money = maxi(0, money - 20)
					_rel("sal", 5)
					remember("Sent Nicky's mother $20 and a short letter.")
					r.text = "Money talks when we can't. Good. I'll remember that. (-$20)"
				story = 10
				_set_job("Who killed Nicky?", "Ask Detective Ray Walsh at Rosie's Diner what he knows.", "diner", "ray")
				r.text += "\n\nNow go. And watch your back. I just got used to your face."
		10:
			r.text = "Well? Go see Ray at the diner."
		11:
			_rep("hernandez", -30)
			_rel("sal", 15)
			_gain(0, 20)
			story = 12
			remember("Told Sal the Hernandez Cartel killed Nicky. The Romanos and the Hernandez Cartel are now at odds.")
			var aside := "\n\nAnd Gino says you gave him a week. Soft. But people remember soft." if facts.has("gino_spared") else ""
			r.text = "Gabriel Hernandez. Over a gambling debt. I sent that man a ham at Christmas! A whole ham!\n\nYou did good, kid. From today you're one of us. Soon you'll have boys of your own, God help them. (+20 respect)" + aside
			_set_job("Free runs", "Ask Sal at Pier 9 for more work, or explore the city and meet people.", "docks", "sal")
			news.emit("End of chapter one. Your own crew comes in the next update.")
		_:
			if c == "work":
				var pick: Array = RUNS[randi() % RUNS.size()]
				var pay := randi_range(10, 25)
				item = pick[2]
				r.text = "Take %s to %s. Don't drop it, don't shake it, don't ask." % [pick[2], person_name(pick[0])]
				_set_job("Run to %s" % person_name(pick[0]), "Deliver %s to %s at %s. Pays $%d." % [pick[2], person_name(pick[0]), place_name(pick[1]), pay],
					pick[1], pick[0], {"run": true, "pay": pay, "item": pick[2]})
			else:
				r.text = ["The Hernandez boys are quiet. I don't like it when they're quiet.", "To Nicky. He owed everybody, but he owed them with style.", "Business is business, kid."][randi() % 3]
				if not job.get("run", false):
					r.options = [["Got any work?", "work"]]


func _talk_tony(r: Dictionary, c: String, first: bool) -> void:
	match story:
		2:
			if c == "":
				r.text = ("Tony Marchetti. Tone. " if first else "") + "Go to Sunshine Cleaners and pick up my suit. Ticket's under Marchetti. Navy blue. Don't wrinkle it."
				r.options = [["Navy, no wrinkles. Got it.", "go"]]
			else:
				story = 3
				_set_job("Pick up the dry cleaning", "Collect Tony's navy suit from Mr. Park at Sunshine Cleaners.", "cleaners", "park")
				r.text = "And kid? If Park tries to give you starch, say no. I have a condition."
		4:
			if c == "":
				r.text = "My suit. Let me see."
				r.options = [["Hand over the suit", "give"]]
				return
			item = ""
			_rel("tony", 5)
			_gain(10, 3)
			story = 5
			remember("Brought Tony the wrong suit. He wore it anyway.")
			r.text = "This is brown. I don't own a brown suit.\n\n...I do now. It's not bad, actually. Go see Paulie by the crates, he's got work. ($10, +3 respect)"
			_set_job("Talk to Paulie", "Paulie Esposito has a job for you, by the crates in the warehouse.", "docks", "paulie")
		_:
			if not people.nicky.alive:
				r.text = "Nicky owed me ten bucks. I'm not gonna ask his mother. I'm not that guy. ...Am I that guy?"
			elif facts.has("ate_cannoli"):
				r.text = "Sugar-chin. How's it going."
			else:
				r.text = "Stay out of trouble. Or get in the right kind."


func _talk_paulie(r: Dictionary, c: String, first: bool) -> void:
	match story:
		5:
			if c == "":
				r.text = ("Paulie. Don't shake my hand, my knee hurts. " if first else "") + "Gino at the pizzeria pays the family a hundred a week. My knee says you go get it."
				r.options = [["I'm on it.", "go"]]
			else:
				story = 6
				_set_job("Collect from the pizzeria", "Gino owes the family $100. Go to Gino's Pizzeria and collect.", "pizzeria", "gino")
				r.text = "Be polite. Be firm. If he cries, that's normal."
		7:
			if facts.has("gino_paid"):
				_gain(20, 5)
				_rel("paulie", 5)
				r.text = "A hundred, all here. Keep twenty. My knee says you're alright. ($20, +5 respect)"
			else:
				_gain(0, -3)
				_rel("paulie", -5)
				r.text = "A week? You gave him a WEEK? My knee is gonna hear about this. My knee and Sal. (-3 respect)"
			r.text += "\n\nGo home, get some sleep. Tomorrow's another day."
			story = 8
			_set_job("Get some sleep", "Head home to Your Apartment and sleep until morning.", "home", "")
		_:
			r.text = ["My knee says rain.", "My knee says the Hernandez boys are up to something.", "In '62 I took a bullet in this knee. Well. Near it. A bee, actually."][randi() % 3]


func _talk_vince(r: Dictionary, _c: String, first: bool) -> void:
	if first:
		r.text = "Hey, you're the new guy! Vince. I've been here three weeks, so I'm basically a veteran. Ask me anything. Not about guns. Or cars."
	elif not people.nicky.alive:
		r.text = "Nicky taught me cards. I lost forty bucks. Still. Nice guy. Really nice guy."
	elif facts.has("ate_cannoli"):
		r.text = "You ate the boss's cannoli and LIVED? You're a legend, man."
	else:
		r.text = "One day we'll run this town, you and me. Or at least this warehouse. Or this corner."


func _talk_park(r: Dictionary, c: String, _first: bool) -> void:
	if story == 3:
		if c == "":
			r.text = "Marchetti? Yes. Navy suit. Here. Very nice suit."
			r.options = [["Thanks, Mr. Park.", "take"]]
			return
		story = 4
		item = "Tony's suit"
		r.text = "No starch! I remember. Tell Mr. Marchetti his collar is a crime."
		_set_job("Return Tony's suit", "Bring the suit back to Tony at the Pier 9 Warehouse.", "docks", "tony")
	elif story > 4 and story < 9:
		r.text = "Brown suit? Navy suit? Same thing in the dark."
	else:
		r.text = "I clean everything. Shirts, suits, reputations. Ten percent extra for reputations."


func _talk_gino(r: Dictionary, c: String, _first: bool) -> void:
	if story == 6:
		if c == "":
			r.text = "Oh no. Oh no no. Paulie sent you? It's been a slow week. The oven broke, my cousin broke, and then the oven broke again."
			r.options = [["Sorry, Gino. It's today.", "pay"], ["I'll tell them you need a week.", "spare"]]
			return
		if c == "pay":
			facts.gino_paid = true
			_rel("gino", -15)
			remember("Made Gino pay, broken oven or not.")
			r.text = "Okay. Okay. A hundred. Tell Paulie I hope his knee falls off. Respectfully."
		else:
			facts.gino_spared = true
			_rel("gino", 20)
			remember("Gave Gino another week to pay.")
			r.text = "You're a saint! A saint! Slice is on the house. Every slice. For a month. Two weeks."
		story = 7
		_set_job("Report back to Paulie", "Tell Paulie how it went at the pizzeria.", "docks", "paulie")
	elif facts.has("gino_paid"):
		r.text = "Oh. It's you. Want the oven too? Take it. It's broken."
	elif facts.has("gino_spared"):
		r.text = "My favorite! Sit, sit. Slice is on the house."
	else:
		r.text = "Best pizza in Little Harbor. Second best if you ask Nonna Lucia."


func _talk_ray(r: Dictionary, c: String, first: bool) -> void:
	if story == 10:
		if c == "" and not facts.has("nicky_intro"):
			r.text = "I'm off duty. When I'm off duty I don't see, I don't hear, I just eat pie."
			if money >= 20:
				r.options.append(["Maybe $20 buys more pie? ($20)", "bribe"])
			r.options.append(["Never mind.", "bye"])
			return
		if c == "bye":
			r.text = "Come back when you're hungry. For pie."
			return
		if c == "bribe":
			money -= 20
			_rel("ray", 5)
			r.text = "Funny, I'm remembering things. "
		else:
			_rel("ray", 10)
			r.text = "Nicky's the one who told me you were alright. So, for Nicky. "
		r.text += "Hernandez guys. Nicky owed Gabriel Hernandez money. A lot. He liked to bet twice, too."
		story = 11
		remember("Ray Walsh said Hernandez men killed Nicky over a debt.")
		_set_job("Tell Sal", "Tell Sal who killed Nicky.", "docks", "sal")
		return
	if first and facts.has("nicky_intro"):
		r.text = "Nicky's friend? Sit down. Ray Walsh. Detective. Off duty. Always off duty."
	elif not people.nicky.alive:
		r.text = "Paperwork on Nicky says \"slipped\". Funny how many people slip in this town."
	else:
		r.text = "Off duty. Unless you're buying the pie, then I'm off duty with pie."


func _talk_nicky(r: Dictionary, c: String, first: bool) -> void:
	if c == "who":
		facts.nicky_intro = true
		remember("Nicky Rossi told you to drop his name with Detective Ray Walsh.")
		r.text = "Ray Walsh. A cop, but a nice one. Always off duty. Eats pie at Rosie's Diner. Tell him Nicky sent you. Nicky sent you."
		return
	if first:
		r.text = "Hey, new face! Nicky Rossi. They call me Two-Times 'cause I say everything twice. Everything twice."
	else:
		r.text = ["The Hernandez boys have been asking about me. Popular! I'm popular.", "Don't eat the herring at the bathhouse. Trust me. Trust me.", "Mr. Park once pressed a guy's shirt so hard he confessed. He confessed."][randi() % 3]
	if not facts.has("nicky_intro"):
		r.options = [["Who should I know around here?", "who"]]


func _boss_line(r: Dictionary, f: String, lines: Array) -> void:
	var v: int = reps[f]
	r.text = lines[0] if v <= -15 else (lines[2] if v >= 20 else lines[1])
	r.text += "\n\n(%s: %s)" % [FACTIONS[f].name, stance(v)]


func _talk_rosa(r: Dictionary, _c: String, _first: bool) -> void:
	_boss_line(r, "santos", ["Out. Now. Before the band starts and I get distracted.",
		"Sal's new kid? Hmm. You dance? Everybody here dances. Even the bouncers.", "Mi amor! Sal's boy! Sit, eat something, the band starts at nine."])


func _talk_walter(r: Dictionary, _c: String, _first: bool) -> void:
	_boss_line(r, "jackson", ["Son, I've buried men who walked in here like that. Sit down or walk out, but do it slowly.",
		"Sal Romano's new runner. Sit. The debate today is the best sandwich in the city. Wrong answers get swept out with the hair.", "Good to see you. Nobody hurries in my shop, so sit, get a trim, and tell me what you heard."])


func _talk_tal(r: Dictionary, _c: String, _first: bool) -> void:
	_boss_line(r, "pastel", ["You owe me nothing yet. Let us keep it that way.",
		"Sit. Tea? You play chess? No? Pity. Nobody plays chess anymore.", "Romano's quiet one. I like quiet. Have some tea, it is very hot. Like the bathhouse."])


func _talk_gabriel(r: Dictionary, _c: String, _first: bool) -> void:
	if not people.nicky.alive and story >= 12:
		r.text = "You look at me like I owe you something. Nicky owed ME. Remember that."
		r.text += "\n\n(%s: %s)" % [FACTIONS.hernandez.name, stance(reps.hernandez)]
		return
	_boss_line(r, "hernandez", ["A Romano kid in my store. Buy something or leave. Preferably leave.",
		"Limes are fresh today. Very fresh. You want a crate?", "Amigo! Take a mango. On the house."])


func _talk_dooho(r: Dictionary, _c: String, _first: bool) -> void:
	_boss_line(r, "kim", ["We have nothing to discuss.",
		"We have not done business. Let us keep it polite, for now. Do you sing?", "You are polite. In this city, that is rare. Room three is free, if you want to sing."])



func place_name(id: String) -> String:
	return City.PLACE_DEFS[id].name


# ---------- save / load ----------
func save_game() -> bool:
	var data := {"gang": gang, "money": money, "respect": respect, "day": day, "story": story, "item": item, "job": job,
		"facts": facts, "people": people, "reps": reps, "memories": memories,
		"tile": [player_tile.x, player_tile.y], "location": location, "call": pending_call}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	return true


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func load_game() -> bool:
	if not has_save():
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return false
	new_game(d.get("gang", "romano"))
	money = int(d.money)
	respect = int(d.respect)
	day = int(d.day)
	story = int(d.story)
	item = d.item
	job = d.job
	if job.has("pay"):
		job.pay = int(job.pay)
	facts = d.facts
	memories = d.memories
	for id in d.people:
		if people.has(id):
			people[id] = {"met": bool(d.people[id].met), "alive": bool(d.people[id].alive), "rel": int(d.people[id].rel)}
	for f in d.reps:
		if reps.has(f):
			reps[f] = int(d.reps[f])
	player_tile = Vector2i(int(d.tile[0]), int(d.tile[1]))
	location = d.location
	pending_call = d.get("call", {})
	changed.emit()
	return true
