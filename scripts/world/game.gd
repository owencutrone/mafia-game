extends Node
## Autoload "Game": every rule and all story state, as plain variables (easy to save).
## No drawing here. Scenes ask Game.talk() for dialogue, passing the player's pick back in.
## Gangs, cast and jobs follow /mnt/project-files/design/mafia/gangs-and-jobs.md (writer thread).

signal payout(title: String, lines: Array) # envelope: [[label, amount, kind], ...]
signal changed # money, respect, job, people or gangs moved: refresh the HUD
signal recap(title: String, lines: Array) # morning profit tally (MoneyFeel.close_day)
signal news(text: String) # something happened that the player should hear about
signal story_event(kind: String, data: Dictionary) # Santo Perro: mission_started, mission_done, choice, proof, reputation, failed (missions.gd)
signal text_received # a text was queued in pending_texts: the phone UI shows it
signal text_replied(id: String, key: String) # the player picked a reply option

const SAVE_PATH := "user://save.json" ## slot 1; slots 2 and 3 are save_2.json, save_3.json
const SLOTS := 3
var save_slot := 1
const META_PATH := "user://made_man_meta.json" ## outlives saves: which families you finished
## Rank ladder. Index 0-3 are earned with respect; 4 (right hand) and 5 (boss) are seats, not promotions.
## Names follow each gang's culture. Gangs not listed use "default".
static var RANK_NAMES := {
	"romano": ["Errand Boy", "Associate", "Soldier", "Capo", "Underboss", "Don"],
	"kim": ["Runner", "Sikgu", "Enforcer", "Captain", "Underboss", "Hoejang"],
	"hernandez": ["Halcon", "Soldado", "Encargado", "Jefe de Plaza", "Lugarteniente", "Patron"],
	"default": ["Runner", "Member", "Muscle", "Lieutenant", "Right Hand", "Boss"],
}
const RANK_RESPECT := [0, 30, 80, 160] # respect to reach player ranks 0..3
## What each player rank unlocks (shown on promotion).
const RANK_PERKS := ["", "Bosses trust you with better-paying runs.", "You get one guy of your own to send on jobs.", "A second guy, and you can name a right-hand."]
## Where known people sit in their gang (index into RANK_NAMES). People not listed are outside the ladder.
static var RANK_OF := {
	"sal": 5, "tony": 4, "paulie": 2, "vince": 1,
	"dooho": 5, "han": 4, "joon": 1,
	"gabriel": 5, "mateo": 4, "ernesto": 1,
	"minjun": 3, "sujin": 2, "danny": 1, "carmen": 3, "hector": 2, "lalo": 1,
	"rosa": 5, "walter": 5, "tal": 5, "rayven": 5,
}

## DEV FLAG: false = one hero (Rocco Santoro) in the Santoro family; Kim and Hernandez are rival NPC gangs.
## true brings back the family choice on the title screen and the Kim/Hernandez openings (code is kept, just gated).
const MULTI_FAMILY := false
## Which campaign the title's New game starts. "santoro" brings the old story back (it stays dormant in the code).
const NEW_GAME_CAMPAIGN := "perro"
## DEV FLAG (temporary): true shows the "[TEST] Arena" combat test on the title screen (scripts/dev/). Remove with the arena.
const DEV_ARENA := true
## TEMPORARY testing aid: shows "[TEST] Skip to business" on the title screen. Set false (or delete dev_skip_to_business) to remove it.
const DEV_SKIP := true
## The one named hero: look is Looks.CAST["player"], voice is voices.json "player".
static var HERO := {"id": "player", "name": "Rocco Santoro", "short": "Rocco"}

## The 7 gangs. playable ones (Santoro, Kim, Hernandez) appear at New Game; ready = intro is built.
## The rest live in the world as rivals and side characters (Ocampo is never playable).
## rel = how this gang starts out feeling about a Santoro recruit (rival -30, ally +20).
var FACTIONS := {
	"romano": {"name": "The Santoro Family", "culture": "Italian", "leader": "Sal Santoro", "boss": "sal", "color": "e76f51", "playable": true, "ready": true, "rel": 20,
		"pitch": "You wash dishes at Nonna Lucia's in Little Harbor. One night she hands you a bakery box for Mr. Santoro."},
	"hernandez": {"name": "The Hernandez Cartel", "culture": "Mexican", "leader": "Gabriel Hernandez", "boss": "gabriel", "color": "f4a261", "playable": true, "ready": true, "rel": -30,
		"pitch": "You drive a produce truck in Southside. Gabriel's nephew needs one extra crate of very fresh limes moved."},
	"kim": {"name": "The Kim Syndicate", "culture": "Korean", "leader": "Mr. Kim", "boss": "dooho", "color": "2a9d8f", "playable": true, "ready": true, "rel": 0,
		"pitch": "You wait tables at a Midtown karaoke bar. You never forget an order and never talk. Somebody noticed."},
	"santos": {"name": "The Santos Outfit", "culture": "Puerto Rican / Cuban", "leader": "Rosa Santos", "boss": "", "color": "e9c46a", "playable": false, "rel": 20,
		"pitch": "You run the coat check at an Uptown club, and you stopped a drunk from hurting the band."},
	"dixon": {"name": "The Dixon Boys", "culture": "Rural American", "leader": "Earl Dixon", "boss": "", "color": "a0703a", "playable": false, "rel": 0,
		"pitch": "You pump gas on the edge of the city. Earl's cousin Wade needs a \"keg of pickles\" hauled to a barn."},
	"ocampo": {"name": "The Ocampo Crew", "culture": "Filipino", "leader": "Rayven Ocampo", "boss": "rayven", "color": "d45d8a", "playable": false, "rel": -15,
		"pitch": "You ride deliveries for a Filipino grocery. Rayven's cousin Joy needs a crate of ube jam, a parrot and a karaoke machine taken to a \"birthday\"."},
	"pastel": {"name": "The Pastel Bratva", "culture": "Ukrainian / Russian", "leader": "Tal Pastel", "boss": "", "color": "7d8fb3", "playable": false, "rel": 0,
		"pitch": "You fix cars in Brighton Row. Tal's driver brings in a car with \"a small noise\" that needs a test drive."},
	"jackson": {"name": "The Jackson Crew", "culture": "Black American", "leader": "Walter Jackson", "boss": "walter", "color": "6a8fd4", "playable": false, "rel": 10,
		"pitch": "You sweep hair at Mr. Jackson's barbershop. A regular leaves a coat behind, and the coat is part of the service."},
}

## suit, skin, hat: how each person looks in the views. gang "" = nobody's.
var PEOPLE := {
	"lucia": {"name": "Nonna Lucia", "role": "Runs the restaurant. Knows all the gossip.", "faction": "romano", "suit": "2b2b2b", "skin": "e8c4a0", "hat": false},
	"sal": {"name": "Sal Santoro", "role": "Boss of the Santoro family", "faction": "romano", "suit": "3b2f2a", "skin": "e0b48c", "hat": true},
	"tony": {"name": "Tony \"Tone\" Marchetti", "role": "Sal's right-hand man", "faction": "romano", "suit": "264653", "skin": "d9a77e", "hat": false},
	"paulie": {"name": "Paulie Esposito", "role": "Veteran grunt. Bad knee.", "faction": "romano", "suit": "6b5a45", "skin": "e4b890", "hat": true},
	"vince": {"name": "Vince Ricci", "role": "Grunt. Your friend. Eager.", "faction": "romano", "suit": "8a4f3a", "skin": "f0c8a8", "hat": false},
	"donna": {"name": "Donna Santoro", "role": "Sal's daughter, Rocco's big sister. Keeps the books.", "faction": "romano", "suit": "8c2f39", "skin": "f1c9a5", "hat": false},
	"dom": {"name": "Father Dom", "role": "Priest at St. Dom's. Hears everything, says nothing.", "faction": "", "suit": "15151c", "skin": "f1c9a5", "hat": false},
	"frankie": {"name": "Uncle Frankie Santoro", "role": "Sal's kid brother. Drives a hearse taxi. Every war story gets bigger.", "faction": "romano", "suit": "b89a6a", "skin": "f1c9a5", "hat": false},
	"joey": {"name": "Cousin Joey \"Two Phones\" Santoro", "role": "Schemer. Carries two phones, one for business and one for the people who think it is someone else's business, and answers neither.", "faction": "romano", "suit": "1d6fa5", "skin": "d9a273", "hat": false},
	"dario": {"name": "Cousin Dario \"Dibs\" Santoro", "role": "Pro left winger for the Harbor Gulls. Distant cousin. Calls dibs on everything, cries when he scores.", "faction": "romano", "suit": "c0392b", "skin": "d9a273", "hat": false},
	"angie": {"name": "Cousin Angie Santoro", "role": "Ex demolition derby. Fearless driver. Terrifying hugs.", "faction": "romano", "suit": "2a2220", "skin": "f1c9a5", "hat": false},
	"park": {"name": "Mr. Park", "role": "Owns Sunshine Cleaners", "faction": "", "suit": "e9e2cf", "skin": "eccaa4", "hat": false},
	"sarge": {"name": "Sarge Beaumont", "role": "Runs the gun range. Half deaf, fully loud.", "faction": "", "suit": "5a6a3a", "skin": "e4b890", "hat": true},
	"gino": {"name": "Gino Russo", "role": "Owns Gino's Pizzeria", "faction": "", "suit": "f1ede4", "skin": "e0b090", "hat": false},
	"ray": {"name": "Detective Ray Walsh", "role": "A cop. Always \"off duty\".", "faction": "", "suit": "5a6e8a", "skin": "f0c8a8", "hat": true},
	"nicky": {"name": "Nicky \"Two-Times\" Rossi", "role": "Street hustler. Knows everybody, twice.", "faction": "", "suit": "a07a3a", "skin": "e4b890", "hat": true},
	"rosa": {"name": "Rosa Santos", "role": "Head of the Santos Outfit", "faction": "santos", "suit": "b0303a", "skin": "c8946a", "hat": false},
	"walter": {"name": "Walter Jackson", "role": "Head of the Jackson Crew. Runs the barbershop and the funeral home.", "faction": "jackson", "suit": "2e3a5a", "skin": "7a4a2e", "hat": true},
	"han": {"name": "Manager Han", "role": "Runs the floor at Seoul Garden. Notices everything.", "faction": "kim", "suit": "3a2a3a", "skin": "eccaa4", "hat": false},
	"joon": {"name": "Joon", "role": "Bartender at the Lucky Star. Sings, badly.", "faction": "kim", "suit": "e9e2cf", "skin": "eccaa4", "hat": false},
	"mateo": {"name": "Mateo Hernandez", "role": "Gabriel Hernandez's nephew", "faction": "hernandez", "suit": "c9a86a", "skin": "b07a50", "hat": true},
	"rayven": {"name": "Rayven Ocampo", "role": "Head of the Ocampo Crew. Sells karaoke machines, parrots and ube.", "faction": "ocampo", "suit": "efe3c2", "skin": "b98a5f", "hat": false},
	"ernesto": {"name": "Ernesto Ruiz", "role": "Runs El Farolito Taqueria", "faction": "hernandez", "suit": "f1ede4", "skin": "a8714a", "hat": false},
	"minjun": {"name": "Choi Minjun", "role": "Kim veteran. Says only what is needed.", "faction": "kim", "suit": "3a3f47", "skin": "eccaa4", "hat": false},
	"sujin": {"name": "Lee Sujin", "role": "Kim grunt. Nobody remembers her face.", "faction": "kim", "suit": "8a8f98", "skin": "eccaa4", "hat": false},
	"danny": {"name": "Danny Yoon", "role": "Kim grunt. Talks fast, scares easily.", "faction": "kim", "suit": "4a5a3a", "skin": "eccaa4", "hat": false},
	"hector": {"name": "Hector Morales", "role": "Hernandez driver. Never lost, he says.", "faction": "hernandez", "suit": "9a8f6a", "skin": "b07a50", "hat": true},
	"carmen": {"name": "Carmen Reyes", "role": "Hernandez veteran. Patches up everyone.", "faction": "hernandez", "suit": "2f6a4f", "skin": "a8714a", "hat": false},
	"lalo": {"name": "Lalo Ortega", "role": "Hernandez grunt. Huge, gentle, sorry.", "faction": "hernandez", "suit": "f1ede4", "skin": "b07a50", "hat": false},
	"stranger": {"name": "Someone on the street", "role": "You've never met them. You might again.", "faction": "", "suit": "6b5a45", "skin": "d9a77e", "hat": true},
	"tal": {"name": "Tal Pastel", "role": "Head of the Pastel Bratva", "faction": "pastel", "suit": "4a5a3a", "skin": "f0c8a8", "hat": false},
	"gabriel": {"name": "Gabriel Hernandez", "role": "Head of the Hernandez Cartel", "faction": "hernandez", "suit": "7a3a22", "skin": "a8714a", "hat": false},
	"dooho": {"name": "Mr. Kim", "role": "Head of the Kim Syndicate", "faction": "kim", "suit": "22303a", "skin": "eccaa4", "hat": false},
	"sascha": {"name": "Sascha Akabane", "role": "Owns Paper Tiger Cards. Treats trading cards like securities.", "faction": "", "suit": "3a4a6a", "skin": "f0c8a8", "hat": false},
	"dkim": {"name": "Dooho Kim", "role": "Rich nepo kid. Loud, never early, bad-idea investor.", "faction": "", "suit": "e9c46a", "skin": "eccaa4", "hat": false},
}

## Free runs after chapter one, by rank tier (0 = starting runs): [person, place, what you carry]. Each run is offered once;
## finish a tier's runs and you are promoted to the next rank, with harder, better-paid work.
static var RUN_TIERS := [
	[["gino", "pizzeria", "a box of \"tomatoes\""], ["park", "cleaners", "a bag of \"laundry\""], ["tal", "bathhouse", "a sealed note"],
		["ray", "diner", "an envelope of \"parking tickets\""], ["dooho", "karaoke", "a very polite fruit basket"]],
	[["joon", "starbar", "a case of \"mineral water\""], ["ernesto", "taqueria", "a cooler that hums"], ["rosa", "club", "a garment bag with a lot of weight in it"],
		["walter", "barbershop", "a shoebox of \"receipts\""], ["gino", "pizzeria", "a stack of pizza boxes that are not pizza"], ["ray", "diner", "a thick envelope, no questions"]],
	[["tal", "bathhouse", "a duffel that clinks"], ["rosa", "club", "a sealed ledger, handle with respect"], ["walter", "barbershop", "a tuxedo bag, do not unzip"],
		["dooho", "karaoke", "a briefcase handcuffed shut"], ["ernesto", "taqueria", "a crate of \"limes\" with a false bottom"], ["park", "cleaners", "a suit with a bullet hole to \"fix\""]],
	[["tal", "bathhouse", "a locked case, rival territory, watch your back"], ["rosa", "club", "a million-dollar secret in a lunchbox"], ["dooho", "karaoke", "a peace offering, and a warning"],
		["gabriel", "produce", "an envelope the Hernandez will want back"], ["walter", "barbershop", "a bag that three crews would kill for"]],
]
const RUN_PAY := [[10, 25], [25, 45], [45, 80], [80, 140]]

## The Ultimates a player can lock in at the start (all 10 are in content/ultimates.json).
const PLAYER_ULTIMATES := ["silver_tongue", "wheelman", "iron_nerve"]
## Crew jobs Tony hands out once you have boys of your own. tags feed Crew Ultimates.
static var CREW_JOBS := [
	{"title": "Envelope to Father Dom", "danger": 2, "tags": [], "pay": 300, "comic": "Father Dom counts it twice and blesses it once."},
	{"title": "Collect from a bookie in the Rough", "danger": 4, "tags": ["fight"], "pay": 500, "comic": "The bookie offers odds on whether your guy makes it back."},
	{"title": "Move a crate past the Hernandez yard", "danger": 5, "tags": ["driving"], "pay": 700, "comic": "The crate rattles, and sometimes clucks. Nobody explains."},
	{"title": "Pick up a package out in Cedar Flats", "danger": 6, "tags": ["driving"], "pay": 900, "comic": "Earl Dixon's dog Biscuit escorts the car off the property. Slowly."},
	{"title": "Lean on a Hernandez debtor", "danger": 7, "tags": ["fight"], "pay": 1200, "comic": "He owes everybody. The last three collectors are still in the hospital."},
]
static var CREW_INTRO := {
	"minjun": "Choi Minjun. Han assigned me to you. I will be where you need me.",
	"sujin": "Lee Sujin. We have not met. You will forget me by tomorrow. That is the idea.",
	"danny": "Danny! Danny Yoon! Honestly, I'm so glad it's you. Don't tell Han I said that.",
	"hector": "Hector Morales. I drive. Where we going, jefe?",
	"carmen": "Carmen Reyes. Sit down. Let me look at you. Good, you'll live.",
	"lalo": "Lalo. Sorry, I'm in the doorway. I'm always in the doorway.",
}
static var FAMILY := {"vince": "Mrs. Ricci, his mother", "paulie": "Carla, his sister", "tony": "Angela, his wife",
	"danny": "Mrs. Yoon, his mother", "sujin": "Lee Haneul, her little brother", "minjun": "Soyeon, his wife",
	"lalo": "Abuela Ortega, his grandmother", "hector": "Rosario, his wife", "carmen": "Inés, her daughter"}

## Street encounters: [districts ("" = anywhere), who, situation, [[choice, money, respect, outcome], ...]].
static var ENCOUNTERS := [
	["R", "A kid with a cardboard sign", "A kid steps in front of your car with a sign: CAR WASH $20. He has no bucket. He has no water. He has a very confident smile.",
		[["Pay the two dollars", -2, 1, "He wipes one headlight with his sleeve, salutes, and vanishes. You feel strangely respected."], ["Drive around him", 0, 0, "He yells a review of your driving that follows you for two blocks."]]],
	["R", "Two men by a pawn shop", "Two guys are carrying a television out of a pawn shop that is very clearly closed. One of them nods at you like you're in on it.",
		[["Nod back and keep driving", 0, 1, "They nod again. Tomorrow half the Rough thinks you were the lookout."], ["Honk at them", 0, -1, "They drop the TV. Everyone, including the TV, looks at you."]]],
	["X", "A fruit vendor", "A fruit cart has tipped over at the corner. Mangoes everywhere. The vendor is trying to catch them with his hat.",
		[["Help pick them up", 0, 2, "Ten minutes later you have sticky hands, a free mango, and a friend in Southside."], ["Buy what's bruised ($50)", -5, 1, "He calls you a gentleman and a fool, in that order, warmly."]]],
	["D", "A man in a very nice suit", "At a red light a man in a three-piece suit knocks on your window. \"Are you for hire? I need to be somewhere I shouldn't be, quickly.\"",
		[["Give him a ride ($250)", 25, 0, "He gets out at the courthouse, tips you, and says you never saw him. You didn't. You did."], ["Wave him off", 0, 0, "He knocks on the next car's window. They take him. You'll read about it."]]],
	["B", "A dog named Biscuit", "A big dog is standing in the middle of the dirt road, looking at you like you owe him money. His tag says BISCUIT. PROPERTY OF E. DIXON.",
		[["Wait for him to move", 0, 0, "After four minutes he moves. You suspect he decided, not you."], ["Share your sandwich", 0, 2, "Biscuit escorts you to the end of the road. Somewhere, a Dixon hears about it."]]],
	["F", "A woman with a parrot", "A woman flags you down holding a parrot in a cage. \"Ocampo party, two streets over, I'm late, the bird is the gift.\" The parrot says something rude.",
		[["Drive her over", 10, 1, "She pays in cash and ube jam. The parrot learns your name. It uses it rudely."], ["Say you're busy", 0, 0, "The parrot repeats 'busy, busy, busy' until you're out of earshot."]]],
	["D", "A kid in a gold jacket", "A convertible stops at the light. The kid inside, Dooho Kim, is filming himself. \"Hey! You look broke. In a charming way. Hold my phone.\"",
		[["Hold the phone", 0, 1, "He tips you $0 and a lot of compliments. You find a hundred in your pocket later. He is a menace, and generous."], ["Tell him to move", 0, 0, "\"Wow. Honest. I love it.\" He drives off, filming the whole thing."]]],
	["U", "A person with a binder", "A shopkeeper in a Paper Tiger Cards apron is selling single cards off a folding table. \"Sascha's rules: buy low, sleeve everything, never lick a holo.\"",
		[["Buy a common ($3)", -3, 0, "A Stoop Cat, sleeved. Back at the shop, Sascha approves, in the way that looks like disapproval."], ["Just browse", 0, 1, "Sascha: \"Browsers are future buyers. I can wait. I have a very long timeline.\""]]],
	["", "A man with a map", "A tourist with a giant paper map asks how to get to 'the famous gangster restaurant'. He is pointing at Nonna Lucia's.",
		[["Give him directions", 0, 1, "Somewhere, Nonna gets a big tipper and never knows why."], ["Send him the long way", 0, 0, "He thanks you. He'll see the whole city. He'll love it, honestly."]]],
	["", "A cop on foot", "A beat cop leans on your hood. \"Nice car. Yours?\" He's smiling. You're not sure that's good.",
		[["\"Borrowed, officer.\"", 0, 0, "\"Hm. Bring it back clean.\" He pats the hood twice and wanders off."], ["Slip him $100 for 'the policeman's ball'", -10, 1, "\"There's no ball,\" he says, pocketing it. \"But there will be now.\""]]],
]

## Which story this save plays: "santoro" (the original, kept dormant) or "perro" (Santo Perro, run by scripts/world/missions.gd).
## The tables above (and City, Interiors, Looks) are vars, not consts, so a campaign can load its own cast and names over them.
var campaign := "santoro"
var gang := "romano"
var vehicle := "" # borrowed or owned car id ("pizza_car" from Nonna). Empty = on foot.
var owns_gang := false # until you run your own outfit, your boss pays family costs
var ultimate := "" # the player's locked Ultimate id
var crew: Crew = null # your own boys, from chapter two
var content := {} # writer's JSON in res://content/
var money := 20
var ledger: Array = [] # newest last: {day, label, amount}
var respect := 0
var day := 1
var story := 0
var item := ""
var job := {}
var facts := {}
var people := {} # id -> {met, alive, rel}
var reps := {} # gang id -> -100..100, how that gang feels about you
var memories: Array = [] # "Day 2: ..." lines, newest last
var text_log: Array = [] # {id, text, day} every text you got, newest last: the phone's Messages tab
var player_tile := City.from_old(Vector2i(10, 14))
var pending_call := {} # {id, text}: someone will phone you next time you're on the map
var pending_texts: Array = [] # {id, text, options: [{key, label, reply}]}, shown by the phone UI
var location := "" # "" on the city map, else the interior id you are inside


func _ready() -> void:
	story_event.connect(func(kind: String, _d: Dictionary):
		if kind == "mission_done":
			for m in Medals.check(self):
				news.emit("Medal: %s." % m.name))
	for n in ["intros", "ultimates", "barks", "gags", "scenes", "chapters", "business", "side_missions", "street_people", "texts", "part2_events", "headlines", "cutscenes", "story_scenes", "family", "range", "deaths", "radio", "events"]:
		var path := "res://content/%s.json" % n
		content[n] = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}


# ---------- clock (mood: dusk, night, dawn; scripts/world/clock.gd) ----------
func hour() -> float:
	return float(facts.get("hour", 9.0))


func light() -> Color: # multiply tint for interiors
	return Clock.light(hour())


func is_dark() -> bool:
	return Clock.is_dark(hour())


## Moves the clock forward; past midnight is the next day.
func pass_time(hours: float) -> void:
	var h := hour() + hours
	if h >= 24.0:
		h -= 24.0
		day += 1
	facts.hour = h


## "We wait for dawn": the clock runs fast (see _process) so the player watches the light change.
## The crew drives you to the job (a skippable car scene), then the heist scene loads.
func _launch_heist() -> void:
	var sc := get_tree().current_scene
	if sc != null:
		if gang == "romano":
			await StoryScenes.play(sc, "c4_briefing_watch")
		await Rides.play_moment(self, sc, "heist_start", gang)
	get_tree().change_scene_to_file("res://scenes/heist.tscn")


func wait_until(h: float) -> void:
	facts.wait_to = h


var _tod := ""

func _process(delta: float) -> void:
	var h := hour()
	var tod := "night" if Clock.is_dark(h) else ("dawn" if h >= 4.0 and h < 8.0 else "day")
	if tod != _tod:
		_tod = tod
		Audio.set_time_of_day(tod) # night ambience (scripts/audio.gd)
	var biz = facts.get("biz", null)
	Audio.set_heat(float(biz.get("heat", 0.0)) if biz is Dictionary else 0.0) # tense music layer
	if facts.has("go_heist") and get_tree().current_scene != null and not get_tree().current_scene.get_tree().paused:
		var talking := get_tree().current_scene.find_children("*", "DialogueBox", true, false).any(func(n): return n.visible)
		if not talking:
			facts.erase("go_heist")
			_launch_heist()
	if not facts.has("wait_to"):
		return
	var to := float(facts.wait_to)
	var left := fposmod(to - hour(), 24.0)
	var step := delta * 4.0 # 4 game hours per second
	if left <= step:
		pass_time(left)
		facts.erase("wait_to")
		changed.emit()
	else:
		pass_time(step)


# ---------- side events (content/side_missions.json): family life, no crime, sent as texts ----------
## Each morning there's a chance someone invites you to something; Sundays and Fridays match their "when".
func _side_morning() -> String:
	if story < 2 or not text_replied.is_connected(_side_reply):
		if not text_replied.is_connected(_side_reply):
			text_replied.connect(_side_reply)
		if story < 2:
			return ""
	var wd: String = ["sunday", "", "", "", "", "friday", ""][day % 7]
	var done: Array = facts.get("side_done", [])
	var options: Array = content.get("side_missions", {}).get("missions", {}).get(gang, []).filter(
		func(m): return not m.id in done and people.has(m.giver) and alive(m.giver) and (m.get("when", "") == "" or m.when == wd) and story >= int(m.get("min_story", 0)) and (m.get("after", "") == "" or m.after in done))
	if options.is_empty() or randf() > (0.9 if wd != "" else 0.35):
		return ""
	var m: Dictionary = options[randi() % options.size()]
	var opts := []
	for i in m.choices.size():
		opts.append({"key": "side:%s:%d" % [m.id, i], "label": m.choices[i].text, "reply": m.choices[i].reply})
	send_text(m.giver, m.text, opts)
	return "%s texted you: %s" % [person_name(m.giver), m.title]


func _side_reply(_id: String, key: String) -> void:
	if key.begins_with("goal_") and facts.has("biz"):
		Campaign.replied(facts.biz, self, key)
		return
	if not key.begins_with("side:"):
		return
	var mid := key.get_slice(":", 1)
	var ci := int(key.get_slice(":", 2))
	for m in content.get("side_missions", {}).get("missions", {}).get(gang, []):
		if m.id != mid:
			continue
		var ch: Dictionary = m.choices[ci]
		for who in ch.get("rel", {}):
			if people.has(who):
				_rel(who, int(ch.rel[who]))
		if int(m.get("pay", 0)) != 0:
			_cash(int(m.pay), m.title)
		if ch.has("ride"):   # a rival's driver takes you: ride-along in the city view
			facts.ride_along = ch.ride
		if not facts.has("side_done"):
			facts.side_done = []
		facts.side_done.append(mid)
		remember("%s: %s" % [m.title, ch.text])
		Chatter.note(self, "favor_repaid", m.giver)
		changed.emit()


# ---------- territory overlay feed (T on the map; scripts/world/territory.gd reads these) ----------
## Part 2: control comes from Turf (biz.turf), heat from the business, disputes from gangs that hate you.
func sync_territory() -> void:
	if not facts.has("biz"):
		return
	var b: Dictionary = facts.biz
	var t: Dictionary = Turf.state(b)
	var terr := {}
	for k in t.districts:
		var d: Dictionary = t.districts[k]
		var ctl := {}
		if str(d.owner) != "":
			ctl[str(d.owner)] = clampi(int(d.hold), 0, 100)
		terr[k] = {"control": ctl, "heat": clampi(roundi(float(b.get("heat", 0.0)) * (1.5 if d.owner == "you" else 0.5)), 0, 100)}
	facts.territory = terr
	var disputes := []
	for g in FACTIONS:
		var f := Turf.feeling(b, g)
		if g == gang or f > -40:
			continue
		var where := ""
		for k in t.districts:
			if t.districts[k].owner == g:
				where = k
				break
		if where == "":
			continue
		var stage := 2 if f <= -75 else (1 if f <= -55 else 0)
		disputes.append({"a": "you", "b": g, "district": where, "stage": stage, "cause": "%s don't like you moving in." % FACTIONS[g].name})
	facts.disputes = disputes


# ---------- phone texts from content/texts.json, by trigger ----------
func trigger_text(trigger: String, chance := 1.0, who_lost := "") -> void:
	if randf() > chance:
		return
	var pool: Array = content.get("texts", {}).get("texts", []).filter(func(t): return t.trigger == trigger and PEOPLE.has(t.from) and people.has(t.from) and people[t.from].alive and not dormant(t.from))
	if pool.is_empty():
		return
	var t: Dictionary = pool[randi() % pool.size()]
	send_text(t.from, str(t.text).replace("{name}", who_lost))
	if randf() < 0.5:
		FamilyTouches.react(self, trigger, who_lost)


# ---------- the morning paper: real headlines from what happened (scripts/ui/newspaper.gd shows facts.press) ----------
func press(kind: String, fallback := "") -> void:
	var pool: Array = content.get("headlines", {}).get("headlines", {}).get(kind, [])
	var line: String = str(pool[randi() % pool.size()]) if not pool.is_empty() else fallback
	if line == "":
		return
	if not facts.has("press"):
		facts.press = []
	if not line in facts.press:
		facts.press.append(line)


func _add_press(line: String) -> void:
	if not facts.has("press"):
		facts.press = []
	if not line in facts.press:
		facts.press.append(line)


func _press_morning() -> void:
	_press_news()
	var fam := FamilyTouches.press_line(self)
	if fam != "" and not facts.get("press", []).is_empty():
		_add_press(fam) # family headlines ride along, never replace a real lead


func _press_news() -> void:
	var y := "Day %d: " % (day - 1)
	for m in memories.slice(-6):
		var t := str(m)
		if t.begins_with(y) and ("casino" in t.to_lower() or "horseshoe" in t.to_lower() or "Lou" in t):
			press("casino", "Big Night at the Golden Horseshoe")
			break
	if facts.has("biz"):
		var st := HeatCase.stage(facts.biz)
		if st != int(facts.get("case_seen", 0)):
			if st > int(facts.get("case_seen", 0)):
				press("raid" if st >= 4 else "general", ["", "Detective Brennan Asks Questions Around the Docks", "Brennan: 'Somebody Is Getting Rich Down There'", "Phone Company Denies Any Wiretaps", "Police Plan 'Something Big', Says Source"][clampi(st, 0, 4)])
			facts.case_seen = st


func ultimate_info(id: String) -> Dictionary:
	for u in content.get("ultimates", []):
		if u.id == id:
			return u
	return {"id": id, "name": id.capitalize(), "desc": ""}


func is_perro() -> bool:
	return campaign == "perro"


var _originals := {} # the Made Man tables as written, kept so switching saves never mixes casts


## Swap the cast, crews and place names. Always built from the originals (scripts/world/perro.gd returns changed copies).
func set_campaign(camp: String) -> void:
	if _originals.is_empty():
		_originals = {"people": PEOPLE, "factions": FACTIONS, "rank_names": RANK_NAMES, "rank_of": RANK_OF, "hero": HERO,
			"districts": City.DISTRICTS, "places": City.PLACE_DEFS, "street": City.STREET_PEOPLE, "rooms": Interiors.ROOMS, "voices": content.get("voices", {})}
	campaign = camp if camp == "perro" else "santoro"
	var o := _originals
	var perro := is_perro()
	PEOPLE = Perro.people_table(o.people) if perro else o.people
	FACTIONS = Perro.factions_table(o.factions) if perro else o.factions
	RANK_NAMES = Perro.rank_names_table(o.rank_names) if perro else o.rank_names
	RANK_OF = Perro.rank_of() if perro else o.rank_of
	HERO = Perro.hero() if perro else o.hero
	City.DISTRICTS = Perro.districts_table(o.districts) if perro else o.districts
	City.PLACE_DEFS = Perro.places_table(o.places) if perro else o.places
	City.STREET_PEOPLE = o.street
	Interiors.ROOMS = Perro.rooms_table(o.rooms) if perro else o.rooms
	content.voices = Perro.voices_table(o.voices) if perro else o.voices
	if perro:
		City.STREET_PEOPLE = {}
		var street := Perro.street_people()
		for id in street:
			City.STREET_PEOPLE[id] = City.from_old(street[id])
	Waypoint.forget_city()
	_name_re = {} # names may have changed
	Missions.reset()


## People of the other campaign stay in `people` (old code names them directly) but must never show up on screen.
func dormant(id: String) -> bool:
	return bool(PEOPLE.get(id, {}).get("dormant", false))


## Santo Perro: every step after this comes from content/perro/mNN.json.
func _new_perro() -> void:
	reps[gang] = 30
	money = 40
	player_tile = City.new().places.home.door
	location = ""
	job = {}
	facts.intro_seen = true # the old opening cards belong to the old story
	Missions.st()


func new_game(start_gang := "romano", ult := "", keep_gang := false, camp := "santoro") -> void:
	set_campaign(camp)
	gang = start_gang if (MULTI_FAMILY or keep_gang) else "romano" # saves keep their family
	if is_perro():
		gang = "jackson" # the Terrace Kings use the Jackson gang id
	ultimate = ult if Crew.ABILITIES else "" # player Ultimate is only live while Crew.ABILITIES
	crew = null
	vehicle = ""
	owns_gang = false
	money = 200
	ledger = []
	respect = 0
	day = 1
	story = 0
	item = ""
	facts = {}
	memories = []
	text_log = []
	var done: Dictionary = finished_families()
	if not done.is_empty(): # replay: a little set aside from the last life
		facts.replay = done.size()
		money += 3000
	people = {}
	for id in PEOPLE:
		people[id] = {"met": false, "alive": true, "rel": 0, "know": 0}
		if dormant(id):
			people[id].dormant = true
	reps = {}
	for f in FACTIONS:
		reps[f] = FACTIONS[f].rel
	if is_perro():
		_new_perro()
		return
	if gang != "romano": # start relations follow your own family's rivals and allies
		reps.romano = -30 if gang == "hernandez" else 0
		reps[gang] = 30
		reps.hernandez = -30 if gang == "kim" else reps.hernandez
		reps.ocampo = 20 if gang == "kim" else 0
	var c := City.new()
	match gang:
		"kim": # waiting tables at Seoul Garden
			player_tile = c.places.karaoke.door
			location = "karaoke"
			_set_job("Finish the late shift", "Manager Han wants a word before close. Walk over (WASD) and press E next to her.", "karaoke", "han")
			remember("Another late shift at Seoul Garden Karaoke.")
		"hernandez": # driving the produce truck in Southside
			player_tile = City.from_old(Vector2i(15, 23))
			location = ""
			_set_job("Fourth stop of the day", "A man is waiting by Hernandez Produce. Click him on the street.", "produce", "mateo")
			remember("Fourth stop of the day on the produce truck.")
		_: # the Santoro intro starts at the sink in Nonna Lucia's kitchen
			player_tile = c.places.lucia.door
			location = "kitchen"
			_set_job("Finish your shift", "You wash dishes at Nonna Lucia's. She wants a word. Walk over (WASD) and press E next to her.", "lucia", "lucia")
			remember("Another night at the sink in Nonna Lucia's kitchen.")


# ---------- small helpers ----------
func person_name(id: String) -> String:
	if PEOPLE.has(id):
		return PEOPLE[id].name
	return facts.get("hires", {}).get(id, {}).get("name", id.capitalize()) # Part 2 hires (scripts/world/hiring.gd)


func rank_index() -> int:
	var i := 0
	for k in RANK_RESPECT.size():
		if respect >= RANK_RESPECT[k]:
			i = k
	return i


static func rank_title(g: String, idx: int) -> String:
	var names: Array = RANK_NAMES.get(g, RANK_NAMES.default)
	return names[clampi(idx, 0, names.size() - 1)]


func rank() -> String:
	return rank_title(gang, rank_index())


func next_rank() -> Array: # [respect needed, name] or [] at the top
	var i := rank_index() + 1
	if i >= RANK_RESPECT.size():
		return []
	return [RANK_RESPECT[i], rank_title(gang, i)]


static func rank_of(id: String) -> int: # -1 = not in a gang's ladder
	return RANK_OF.get(id, -1)


## A gang's ladder for the cork board, top first: [{id, rank, title}]. The player ("you") is in their own gang.
func hierarchy(g: String) -> Array:
	var out := []
	for id in RANK_OF:
		if PEOPLE.has(id) and PEOPLE[id].faction == g and not dormant(id):
			out.append({"id": id, "rank": RANK_OF[id], "title": rank_title(g, RANK_OF[id])})
	if g == gang:
		out.append({"id": "you", "rank": rank_index(), "title": rank()})
	out.sort_custom(func(a, b): return a.rank > b.rank)
	return out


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


## Mark a person as met (shows on the cork board). Safe for ids that are not in PEOPLE.
## know: 1 = heard the name, 2 = met (role and gang known), 3 = met again on another day (rank and ties known).
func meet(id: String, level := 2) -> void:
	if not people.has(id) or dormant(id):
		return
	var p: Dictionary = people[id]
	var before := [p.met, int(p.get("know", 0))]
	p.met = p.met or level >= 2
	var k := int(p.get("know", 0))
	if level > k:
		p.know = level
	elif level >= 2 and k == 2 and int(p.get("seen_day", day)) != day:
		p.know = 3
	if level >= 2:
		p.seen_day = day
	if before != [p.met, int(p.get("know", 0))]:
		changed.emit()


## Anyone named in a line of dialogue, narration, a text or a call is at least heard of ("Sal Santoro runs the docks").
func mention(text: String) -> void:
	if _name_re.is_empty():
		for id in PEOPLE:
			if id == "stranger" or dormant(id):
				continue
			var toks: Array = []
			for t in str(PEOPLE[id].name).replace("\"", "").split(" "):
				if t.length() >= 3 and not t in ["Father", "Detective", "Nonna", "Uncle", "Cousin", "Mister"]:
					toks.append(t)
			if toks.is_empty():
				continue
			var re := RegEx.new()
			re.compile("\\b(" + "|".join(toks) + ")\\b")
			_name_re[id] = re
	for id in _name_re:
		if people.has(id) and int(people[id].get("know", 0)) < 1 and _name_re[id].search(text) != null:
			meet(id, 1)


var _name_re := {}


## Speakers named in scripted scenes ("TONY: ...") count as met. Matches first names in PEOPLE.
func meet_speakers(text: String) -> void:
	for line in text.split("\n"):
		var head := line.get_slice(":", 0).strip_edges()
		if head == line or head.length() > 24 or head != head.to_upper():
			continue
		for id in PEOPLE:
			if id != "stranger" and not dormant(id) and head == PEOPLE[id].name.get_slice(" ", 0).to_upper():
				meet(id)


func remember(text: String) -> void:
	memories.append("Day %d: %s" % [day, text])
	if memories.size() > 30:
		memories.pop_front()


func _set_job(title: String, text: String, place: String, person: String, extra := {}) -> void:
	job = {"title": title, "text": text, "place": place, "person": person}
	job.merge(extra)
	changed.emit()


## Every dollar that moves goes through here so the ledger can name it.
func _cash(amount: int, label: String) -> void:
	if amount == 0:
		return
	var spent := amount if amount > 0 else maxi(amount, -money)
	money += spent
	if spent > 0:
		Medals.life(self).earned = int(Medals.life(self).get("earned", 0)) + spent
	ledger.append({"day": day, "label": label, "amount": spent})
	if facts.has("biz"):
		BizDepth.record(facts.biz, spent)
		MoneyFeel.track(self, spent)
	if ledger.size() > 60:
		ledger.pop_front()


## Payout envelope: the job's gross, the family's cut going up the ladder, and what you keep.
## `net` is what you take home; for a grunt the gross is higher and the boss skims 20%.
func _envelope(title: String, net: int, boss := "sal") -> void:
	var lines: Array = []
	if owns_gang:
		lines = [["The take", net, "base"]]
	else:
		var gross := int(round(net / 0.8))
		lines = [["The take", gross, "base"], ["%s's cut (20%%)" % person_name(boss), -(gross - net), "cut"]]
	lines.append(["Yours", net, "total"])
	payout.emit(title, lines)


var income_counted := false ## set while a caller has already spent the story day's cap itself (Business.sell)

func _gain(cash: int, resp: int, label := "") -> void:
	var old := rank_index()
	if cash > 0 and not income_counted:
		cash = PerroBiz.limit(cash) # story days: side money shares the business's daily cap
	_cash(cash, label if label != "" else "Odd money")
	respect = maxi(0, respect + resp)
	if rank_index() > old:
		_promoted(rank_index())
	if cash > 0:
		Audio.cash()
	elif resp > 0:
		Audio.reward()
	changed.emit()


func _rel(id: String, n: int) -> void:
	if n != 0:
		meet(id) # any change in how someone feels about you means you have dealt with them
	people[id].rel = clampi(people[id].rel + n, -100, 100)


func _rep(f: String, n: int) -> void:
	reps[f] = clampi(reps[f] + n, -100, 100)


## People who are at this place right now (alive, and placed there by the city or a room).
func alive(id: String) -> bool:
	return people[id].alive


# ---------- story events ----------
## Sleeping at your apartment moves the day on. Some news only happens overnight.
func sleep() -> String:
	var tally: Dictionary = MoneyFeel.close_day(self) if facts.has("biz") else {}
	day += 1
	facts.hour = 8.0
	facts.erase("wait_to")
	var msg := "You sleep. It is now day %d." % day
	if facts.get("vince_comes", false) and not people.vince.alive and not facts.get("vince_mourned", false):
		facts.vince_mourned = true
		send_text("donna", "Rocco. Dad heard about Vince. He sat in the car for an hour and did not drive. Nonna is cooking for his mother. Come to Sunday dinner. That is not a request.")
		send_text("sal", "Vince. The kid with the casserole. I told you take care of him. I am not angry. I am a man who knows what it costs. Come home when you can.")
	if story == 8:
		people.nicky.alive = false
		story = 9
		remember("Nicky \"Two-Times\" Rossi was found dead by Pier 4.")
		msg = "Morning paper: LOCAL MAN FOUND IN HARBOR. It's Nicky Rossi. Two-Times."
		Audio.bad()
		send_text("tony", "Kid, check the paper. Nicky's dead.", [
			{"key": "ok", "label": "Understood.", "reply": "Good. Pier 9 after."},
			{"key": "what", "label": "What happened?", "reply": "Harbor. That's all I got."}])
		send_call("sal", "Kid. It's Sal. You see the paper? It's Nicky. Get down to Pier 9. Now. And don't stop for cannoli.")
		_set_job("See Sal", "Something has happened. Sal wants you at the Pier 9 Warehouse.", "docks", "sal")
	if day % 7 == 0:
		trigger_text("sunday", 0.5)
		if not is_perro():
			FamilyTouches.sunday(self)
	_press_morning()
	var rent_line := Property.morning(self)
	if rent_line != "":
		msg += "\n" + rent_line
	var life_line := Lifestyle.morning(self)
	if life_line != "":
		msg += "\n" + life_line
	Casino.cool_down(self)
	var hires_line := Hiring.morning(self)
	if hires_line != "":
		msg += "\n" + hires_line
	var side := _side_morning()
	if side != "":
		msg += "\n" + side
	if not tally.is_empty():
		if int(tally.bonus) > 0:
			_gain(int(tally.bonus), 0, "Hot streak bonus")
		recap.emit("Day %d: the books" % (day - 1), tally.lines)
	if facts.has("biz"):
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		msg += "\n" + Business.end_day(facts.biz, self, rng)
		var slip := Boats.morning(self)
		if slip != "":
			msg += "\n" + slip
		var ring_line := StreetLeague.morning(self, rng)
		if ring_line != "":
			msg += "\n" + ring_line
		var cops := Inventory.end_day(self, rng)
		if cops != "":
			msg += "\n" + cops
	changed.emit()
	return msg


# ---------- street encounters ----------
## District letter -> the street_people.json areas you meet people in.
const STREET_AREAS := {"D": ["downtown", "station"], "H": ["docks", "street", "church"], "R": ["rough", "alley", "bar"], "S": ["suburbs", "park"],
	"Y": ["brighton_row", "bar"], "X": ["market", "street"], "M": ["street", "bar"], "U": ["downtown", "bar"], "E": ["docks", "station"],
	"J": ["street", "church"], "F": ["market", "park"], "B": ["rough"], "O": ["street", "church", "bar"], "C": ["market", "street"],
	"N": ["suburbs", "park"], "Q": ["suburbs", "park"], "L": ["rough"], "W": ["docks", "station"]}

func start_encounter(district: String) -> bool: # false = nobody new to meet
	facts.erase("event_card") # a card left open (dialogue closed early) must not hide a normal encounter
	facts.erase("street")
	facts.erase("gig")
	facts.gig_dist = district
	# half the time it's one of the city's regulars (content/street_people.json) instead of a scenario
	var areas: Array = STREET_AREAS.get(district, ["street"])
	var today: Array = facts.get("street_today", []).filter(func(k): return str(k).ends_with("@%d" % day)) # a regular shows up once a day
	var regs: Array = content.get("street_people", {}).get("people", []).filter(func(p): return p.get("locations", []).any(func(l): return l in areas) and not ("%s@%d" % [p.id, day]) in today)
	if not regs.is_empty() and randf() < 0.5:
		facts.street = regs[randi() % regs.size()].id
		today.append("%s@%d" % [facts.street, day])
		facts.street_today = today
		return true
	if randf() < 0.3: # a side activity: street race, taxi fare or tail a car (never repeats)
		var gi := Gigs.pick(self, district)
		if gi >= 0:
			facts.gig = gi
			Gigs.mark_seen(self, gi)
			return true
	var seen: Array = facts.get("enc_seen", [])
	var pool: Array = ENCOUNTERS.filter(func(e): return (e[0] == "" or e[0] == district) and not ENCOUNTERS.find(e) in seen)
	if pool.is_empty(): # you've seen them all here: meet a regular instead, or nobody
		if regs.is_empty():
			return false
		facts.street = regs[randi() % regs.size()].id
		today.append("%s@%d" % [facts.street, day])
		facts.street_today = today
		return true
	facts.enc = ENCOUNTERS.find(pool[randi() % pool.size()])
	seen.append(facts.enc)
	facts.enc_seen = seen
	return true


## A city regular: a line for the time of day, or a reaction to your latest news. They remember you.
func _talk_street(r: Dictionary) -> void:
	var p: Dictionary = {}
	for x in content.get("street_people", {}).get("people", []):
		if x.id == facts.street:
			p = x
	r.name = "%s, %s" % [p.get("name", "Someone"), p.get("role", "")]
	var h := hour()
	var when := "night" if is_dark() else ("morning" if h < 11.0 else "day")
	var ls: Array = p.get("lines", {}).get(when, [])
	if ls.is_empty():
		ls = p.get("lines", {}).get("day", ["..."])
	r.text = str(ls[randi() % ls.size()])
	# react to the last big thing that happened (deaths, wins), once
	var ev: Array = Chatter._state(self).get("events", [])
	if not ev.is_empty():
		var last: Dictionary = ev[-1]
		var line: String = p.get("events", {}).get(last.get("type", ""), "")
		var seen: Array = facts.get("street_seen", [])
		var tag := "%s:%s:%s" % [p.id, last.get("type", ""), last.get("who", "")]
		if line != "" and not tag in seen:
			r.text = line.replace("{name}", _short(str(last.get("who", "")))) if last.get("who", "") != "" and people.has(str(last.get("who", ""))) else line
			seen.append(tag)
			facts.street_seen = seen
	var met: Array = facts.get("street_met", [])
	if not p.get("id", "") in met:
		met.append(p.get("id", ""))
		facts.street_met = met
		changed.emit()
		r.text = "(%s)\n\n%s" % [p.get("quirk", ""), r.text]
	var perk := StreetEvents.regular_perk(self, str(p.get("id", ""))) # regulars remember you
	if not perk.is_empty():
		r.text += "\n\n" + str(perk.text)
		if int(perk.cash) > 0:
			money += int(perk.cash)
			r.text += "\n(+$%d)" % int(perk.cash)
	facts.erase("street")


## A street gig (scripts/world/gigs.gd): offer, then the result of the pick.
func _talk_gig(r: Dictionary, c: String) -> void:
	var g: Dictionary = Gigs.GIGS[int(facts.gig)]
	r.name = g.who
	if c == "":
		r.text = g.text
		var hello := Reputation.greeting(self, str(facts.get("gig_dist", "")))
		if hello != "":
			r.text += "\n\n(" + hello + ")"
		for k in g.choices.size():
			r.options.append([g.choices[k][0], "e%d" % k])
		return
	if int(g.choices[int(c.substr(1))][1]) > 0:   # a paying choice: race start, taxi meter or tail
		Audio.play_sfx({"race": "race_start", "taxi": "taxi_fare"}.get(str(g.kind), "gig_done"))
	var res := Gigs.resolve(self, int(facts.gig), int(c.substr(1)), randf())
	r.text = res.text
	if g.has("ride") and c == "e0":   # a friend gives you a lift: the city view plays it as a ride-along
		facts.ride_along = {"driver": g.ride.driver, "to": g.ride.to}
	facts.erase("gig")


func _talk_stranger(r: Dictionary, c: String, _first: bool) -> void:
	if facts.has("event_card"): # storyteller card or cop pull-over (scripts/world/director.gd)
		var card: Dictionary = facts.event_card
		r.name = str(card.title)
		if c == "":
			r.text = str(card.text)
			for k in card.choices.size():
				r.options.append([str(card.choices[k].label), "e%d" % k])
			return
		if c == "x": # "Never mind": walk away from the card
			facts.erase("event_card")
			r.text = "You let it go."
			return
		r.text = Director.resolve(self, int(c.substr(1)))
		if facts.has("event_card"): # could not afford it: the card stays open
			r.options.append(["Never mind", "x"])
		return
	if facts.has("street"):
		_talk_street(r)
		return
	if facts.has("gig"):
		_talk_gig(r, c)
		return
	var e: Array = ENCOUNTERS[int(facts.get("enc", 0))]
	r.name = e[1]
	if c == "":
		r.text = e[2]
		for k in e[3].size():
			r.options.append([e[3][k][0], "e%d" % k])
		return
	var ch: Array = e[3][int(c.substr(1))]
	if ch[1] < 0 and money < -ch[1]:
		r.text = "You pat your pockets. Nothing. They look at you with pity, which is worse."
		return
	_gain(ch[1], ch[2], e[1] + ": " + ch[0])
	var rn: String = Reputation.add(self, str(facts.get("gig_dist", "")), signi(ch[2]) * 2 if ch[2] != 0 else 0)
	if rn != "":
		news.emit(rn)
	r.text = ch[3]
	remember("On the street: " + e[1].to_lower() + ".")


# ---------- phone ----------
## One call to send the player a text. options: [{key, label, reply}] (reply is the contact's answer, optional).
## Listen for text_replied(id, key) to react to the pick.
func send_text(id: String, text: String, options: Array = []) -> void:
	pending_texts.append({"id": id, "text": text, "options": options})
	text_log.append({"id": id, "text": text, "day": day})
	mention(text)
	if text_log.size() > 40:
		text_log.pop_front()
	text_received.emit()


## One call to make someone phone the player. Declining never loses it: it rings again later.
func send_call(id: String, text: String) -> void:
	pending_call = {"id": id, "text": text}


## What the caller says when you answer. Clears the pending call.
func call_text(id: String) -> Dictionary:
	var t: String = pending_call.get("text", "...") if pending_call.get("id", "") == id else "..."
	pending_call = {}
	meet(id)
	mention(t)
	return {"name": person_name(id), "text": t, "options": []}


## Declined: no penalty and the mission is not locked. The call stays queued and the phone rings again later.
func ignore_call() -> void:
	pass


# ---------- dialogue ----------
## Returns {name, text, options: [[label, choice], ...]}. Empty options means just "Goodbye".
## Each person's lines check facts, so people bring up what you did and who died.
func talk(id: String, choice := "") -> Dictionary:
	var first: bool = not people[id].met
	meet(id)
	if is_perro() and id != "stranger" and not Perro.kept(id): # Sascha, Rayven and Dooho Kim keep their own talks
		return Missions.talk(id, choice)
	var r := {"name": person_name(id), "text": "", "options": []}
	if choice == "more_run" and facts.has("run_boss") and not job.get("run", false): # next run handed over on the spot, no trip back
		r.text = "%s left word with me. " % _short(str(facts.run_boss))
		_boss_work(r, "work", str(facts.run_boss))
		return r
	# a delivery run to this person comes before small talk
	if job.get("run", false) and job.person == id:
		if choice == "":
			r.text = ["That for me? Finally.", "Right on time. Let's see it.", "Good. Put it there. Don't say what it is.", "You're the new runner? Sure. Hand it over.", "I was starting to worry. Give."][randi() % 5]
			r.options = [["Hand over %s" % job.item, "deliver_run"]]
		else:
			var pay: int = job.pay
			var gain_resp := 12 if job.has("lesson") else 3 # practice runs are the story; plain runs are filler
			_gain(pay, gain_resp, "Delivery: %s to %s" % [job.item, person_name(id)])
			_envelope(job.title, pay, job.get("boss", "sal"))
			trigger_text("after_job_success", 0.25)
			_rel(id, 3)
			var f: String = PEOPLE[id].faction
			if f != "" and f != gang:
				_rep(f, 3)
			item = ""
			if not job.has("lesson") and facts.has("run_key"):
				var rd: Array = facts.get("runs_done", [])
				rd.append(facts.run_key)
				facts.runs_done = rd
				facts.erase("run_key")
			var done_line: String = ["Pleasure doing business. Tell %s I said hi.", "Good. %s picks reliable people.", "Nobody saw anything. Tell %s thanks.", "Smooth. Say hello to %s."][randi() % 4]
			r.text = done_line % person_name(job.get("boss", "sal")) + " ($%s, +%d respect)" % [Retro.fmt(int(pay)), gain_resp]
			if job.has("lesson"):
				facts["lesson_" + str(job.lesson)] = true
				r.text += "\n\n(Practice done. Report back to your boss.)"
			var boss: String = job.get("boss", "sal")
			if not job.has("lesson") and boss != "rayven":
				facts.run_boss = boss
				r.options = [["Anything else to carry? (no walk back)", "more_run"]]
			var bp: String = {"sal": "docks", "dooho": "karaoke", "gabriel": "produce", "rayven": "grocery"}.get(boss, "docks")
			_set_job("Free runs", "Ask %s for more work, or explore the city and meet people.%s" % [person_name(boss), next_goal()], bp, boss)
		_check_chapter()
		return r
	if job.has("heist") and job.person == id:
		_heist_step(r, choice)
		return r
	if PEOPLE[id].faction != gang and Crew.STARTERS.has(id) or (gang != "romano" and id in ["lucia", "sal", "tony", "paulie", "vince"]):
		r.text = ["You're not one of ours. Polite, though. Polite we like.", "Wrong neighborhood, friend. Have a cannoli and go home.", "Who sent you? Never mind. I don't want to know."][randi() % 3]
		return r
	if gang != "romano" and id == FACTIONS[gang].boss and story >= 2:
		_own_boss(r, choice, id)
		_check_chapter()
		return r
	if has_method("_talk_" + id):
		call("_talk_" + id, r, choice, first)
	else:
		_talk_crew(r, id, first)
	_check_chapter()
	if choice != "":
		pass_time(0.15)
	# living world: people bring up recent deaths and big news (scripts/world/chatter.gd)
	if choice == "" and r.options.is_empty() and not first and id != "stranger":
		var news_line := Chatter.react(id, self)
		if news_line != "" and not news_line in r.text:
			r.text += "\n\n" + news_line
		var gossip_line := Gossip.line(id, self)   # rumors that reached them (scripts/world/gossip.gd)
		if gossip_line != "":
			r.text += "\n\n" + gossip_line
	if choice == "" and id == "lucia" and not first and randf() < 0.5:
		var photo := FamilyTouches.photo_line(self)
		if photo != "":
			r.text += "\n\n" + photo
	return r


## Your own boss once you're in (Kim or Hernandez): report back, then free runs.
# ---------- chapters (content/chapters.json) ----------
## 1 Errand Runner, 2 Local Knowledge, 3 The Boss's Lessons, 4 The Big Job (stay only), 5 Your Own Outfit.
func chapter() -> int:
	return int(facts.get("chapter", 1))


func chapter_name() -> String:
	var names: Array = content.get("chapters", {}).get("names", [])
	return names[chapter()] if chapter() < names.size() else ""


func _chap(key: String):
	return content.get("chapters", {}).get(gang, {}).get(key, [] if key.begins_with("ch") else {})


## Map knowledge: districts you know. Unknown ones show as "unknown part of town".
func knows_district(key: String) -> bool:
	if chapter() >= 4:
		return true
	if is_perro() and not facts.has("known"):
		facts.known = ["J"] # home; missions teach you the rest as they send you there
	if not facts.has("known"):
		facts.known = content.get("chapters", {}).get("start_known", {}).get(gang, []).duplicate()
	return key in facts.known


## Fog of war: 2 known, 1 rumored (next to somewhere you know), 0 unknown. nbrs = Territory.neighbors(city).
func knowledge(key: String, nbrs: Dictionary) -> int:
	if knows_district(key):
		return 2
	for n in nbrs.get(key, []):
		if knows_district(n):
			return 1
	return 0


## Driving into a district teaches it to you.
func explore(key: String) -> void:
	if knows_district(key):
		return
	facts.known.append(key)
	news.emit("New ground: %s." % City.DISTRICTS[key].name if City.DISTRICTS.has(key) else "New ground.")
	changed.emit()


func _lessons() -> Array:
	return _chap("ch%d" % chapter()) if chapter() in [2, 3] else []


func _lessons_done() -> bool:
	for i in _lessons().size():
		if not facts.has("lesson_%d_%d" % [chapter(), i]):
			return false
	return true


## What the player should do to reach the next chapter, for the free-runs job text.
func next_goal() -> String:
	var ch := chapter()
	var boss: String = {"romano": "Sal", "kim": "Dooho", "hernandez": "Gabriel"}.get(gang, "your boss")
	if ch == 1:
		return " Next chapter: keep doing jobs for %s." % boss
	if ch in [2, 3]:
		if not _lessons_done():
			for i in _lessons().size():
				if not facts.has("lesson_%d_%d" % [ch, i]):
					var need := int(_lessons()[i].respect)
					if respect < need:
						return " Next: earn %d respect (you have %d), then ask %s to teach you." % [need, respect, boss]
					return " Next: ask %s to teach you something." % boss
		var rk: int = 2 if ch == 2 else 3
		if rank_index() < rk:
			return " Next: reach rank %d (%d respect, you have %d)." % [rk, RANK_RESPECT[rk], respect]
		if ch == 3:
			return " Next: talk to %s about your future." % boss
	return ""


func _check_chapter() -> void:
	if is_perro(): # missions set the chapter
		return
	var ch := chapter()
	if ch == 1 and story >= 12:
		_set_chapter(2)
	elif ch in [2, 3] and _lessons_done() and rank_index() < ch:
		_gain(0, RANK_RESPECT[ch] - respect) # finishing a chapter's lessons earns the next rank
		_check_chapter()
	elif ch == 2 and _lessons_done() and rank_index() >= 2 and (gang != "romano" or StoryScenes.seen("c2_nonna_night")):
		_set_chapter(3) # for the Santoros, Chapter 2 ends with Nonna's kitchen
	elif ch == 3 and _lessons_done() and rank_index() >= 3 and not facts.has("choice_ready") and not _range_pending():
		facts.choice_ready = true
		news.emit("Your boss wants a word. A big one.")


## Santoro story: once Frankie's sit-down is behind you, the gun range comes before Sal's big offer (and any gun).
func _range_pending() -> bool:
	return gang == "romano" and (StoryScenes.seen("c3_sitdown_dooho") or facts.has("lesson_3_2")) and not StoryScenes.seen("c3_gun_range")


func _set_chapter(n: int) -> void:
	facts.chapter = n
	var lead := "Part Two" if n >= 5 else "Chapter %d" % n
	news.emit("%s: %s" % [lead, chapter_name()])
	remember("%s began: %s." % [lead, chapter_name()])
	if n == 2:
		var back := Cars.take_back(self)
		if back != "":
			news.emit(back)
	changed.emit()


func _chapter_options() -> Array:
	var ch := chapter()
	if ch == 3 and facts.has("choice_ready"):
		return [["About my future...", "ch:choice"]]
	if ch in [2, 3] and not _lessons_done() and (gang != "romano" or ch == 3 or StoryScenes.seen("c2_napkin_map")):
		return [["Teach me something.", "ch:lesson"]]
	return []


func _chapter_talk(r: Dictionary, c: String, boss: String) -> void:
	var ch := chapter()
	var cd: Dictionary = _chap("choice")
	match c:
		"lesson":
			var ls := _lessons()
			for i in ls.size():
				var key := "%d_%d" % [ch, i]
				if facts.has("lesson_" + key):
					continue
				var l: Dictionary = ls[i]
				if respect < int(l.respect):
					r.text = "Not yet. Do some runs, earn some respect. Come back at %d." % int(l.respect)
					return
				var t: Dictionary = l.task
				r.text = "%s\n\n(Lesson: %s)" % [l.text, l.title]
				if l.has("reveal"):
					knows_district("")
					for k in l.reveal:
						if not k in facts.known:
							facts.known.append(k)
					r.text += "\n(New parts of the city on your map.)"
				item = t.item
				_set_job(l.title, "Practice: take %s to %s at %s." % [t.item, person_name(t.person), place_name(t.place)], t.place, t.person,
					{"run": true, "pay": int(t.pay), "item": t.item, "boss": boss, "lesson": key})
				return
		"choice":
			r.text = cd.get("text", "Stay for the big job, or go build your own?")
			r.options = [[cd.get("stay", "I'll stay."), "ch:stay"], [cd.get("leave", "I'm leaving."), "ch:leave"], [cd.get("ask", "What would you do?"), "ch:ask"]]
		"ask":
			r.text = cd.get("ask_text", "")
			r.options = [[cd.get("stay", "I'll stay."), "ch:stay"], [cd.get("leave", "I'm leaving."), "ch:leave"]]
		"stay":
			_set_chapter(4)
			r.text = cd.get("stay_text", "")
			_heist_set(0)
		"leave":
			r.text = cd.get("leave_text", "")
			_cash(15000, "Send-off from " + person_name(boss))
			_start_outfit(false)


func _heist_set(i: int) -> void:
	var h: Dictionary = _chap("heist")
	var st: Dictionary = h.steps[i]
	_set_job("%s (%d/%d)" % [h.title, i + 1, h.steps.size()], st.job, st.place, st.person, {"heist": i})


## Ch4: each step is a visit. The last one is the job itself (gunplay comes later: for now a choice).
func _heist_step(r: Dictionary, c: String) -> void:
	var h: Dictionary = _chap("heist")
	var i := int(job.heist)
	var st: Dictionary = h.steps[i]
	if not st.get("final", false):
		r.text = st.text
		_heist_set(i + 1)
		return
	if c == "" and not is_dark():
		r.text = "Not in daylight. We go when it's dark. Sit down, have a coffee, watch the sun go."
		r.options = [["Wait for dark", "wait_dark"]]
		return
	if c == "wait_dark":
		wait_until(22.0)
		c = ""
	if c == "":
		r.text = st.text
		r.options = [["Let's go. (Play the heist)", "play"], ["Let the crew handle the shooting", "quiet"]]
		return
	if c == "play":
		r.text = "Masks on. Nobody says a name."
		facts.go_heist = true # Game._process changes the scene once the talk closes
		return
	var pay: int = int(h.pay)
	var lost := ""
	var risk := 0.25 if c == "loud" else 0.1
	if ultimate == "iron_nerve":
		risk *= 0.5
	if crew != null and not crew.alive_ids().is_empty() and randf() < risk:
		var who: String = crew.alive_ids()[randi() % crew.alive_ids().size()]
		people[who].alive = false
		crew.members[who].alive = false
		lost = "\n\n%s didn't make it out. You'll have to write to his family." % _short(who)
		remember("%s died in %s." % [_short(who), h.title])
		facts.get_or_add("mourn", []).append(who) # city.gd plays an in-memory scene
	if c == "quiet":
		pay = int(pay * 0.8)
	r.text = ("Bullets, alarms, a car chase through the market. " if c == "loud" else "In and out. Mostly quiet. Somebody sneezed. ") + "You got away with it. (+$%d)" % pay + lost
	r.text += "\n\nNow nobody moves. We sit in the dark, lights off, and wait for dawn."
	_gain(pay, 20, h.title)
	remember("Pulled off %s." % h.title)
	wait_until(5.5)
	_start_outfit(true)


## Called by the heist scene. res = {"ok", "alarm", "crew": {id: fine|hurt|saved|dead|left}}. Returns a summary.
func heist_done(res: Dictionary) -> String:
	var h: Dictionary = _chap("heist")
	var lines := []
	for id in res.crew:
		var st: String = res.crew[id]
		if st == "dead":
			people[id].alive = false
			if crew != null and crew.members.has(id):
				crew.members[id].alive = false
			remember("%s died in %s." % [_short(id), h.get("title", "the heist")])
			facts.get_or_add("mourn", []).append(id)
			lines.append("%s didn't make it." % _short(id))
		elif st == "left":
			remember("%s was left behind in %s. The cops have him." % [_short(id), h.get("title", "the heist")])
			lines.append("%s got left behind. The cops have him now." % _short(id))
		elif st == "saved":
			lines.append("%s is alive because you dragged him out." % _short(id))
			_rel(id, 25)
	if not res.ok:
		facts.erase("wait_to")
		pass_time(4.0)
		lines.push_front("You wake up in the back of the getaway car. No money. Try again when you're ready.")
		_set_job(h.get("title", "The heist"), "Try the job again: talk to them when it's dark.", job.place, job.person, {"heist": int(job.get("heist", 0))})
		return "\n".join(lines)
	var pay: int = int(h.get("pay", 450000))
	if res.get("plan_b", false):
		pay = int(pay * 0.9)
		lines.push_front("Plan B cost you 10% of the take.")
	if not res.alarm:
		pay = int(pay * 1.1)
		lines.push_front("Quiet as a church. Bonus for no alarm.")
	lines.push_front("You got away with it. (+$%s)" % Retro.fmt(int(pay)))
	_gain(pay, 20, h.get("title", "The heist"))
	remember("Pulled off %s." % h.get("title", "the heist"))
	lines.append("Now nobody moves. You wait in the dark for dawn.")
	var dawn: String = content.get("chapters", {}).get(gang, {}).get("part2", {}).get("dawn", "")
	if dawn != "":
		lines.append("\n" + dawn)
	_start_outfit(true)
	wait_until(5.5)
	return "\n".join(lines)


## DEV_SKIP: a new game already in Part 2, as if Rocco left the family after chapter 4 (see DEV_SKIP).
func dev_skip_to_business() -> void:
	new_game("romano", "")
	facts.intro_seen = true
	story = 12
	day = 30
	_gain(0, RANK_RESPECT[3] - respect)
	for id in ["lucia", "sal", "tony"]:
		meet(id)
	crew = Crew.new() # your own outfit starts empty: hire fresh people from the Hiring tab, none of the Santoro crew
	money = 65000
	_start_outfit(false) # left the family: own hideout, the trailer
	facts.biz.guide = 4 # first-day steps done, the guided first week is live
	facts.biz.storage = 1 # the trailer has room for one production line (weed grow, $8000)
	FirstWeek.sync(facts.biz, self)
	remember("Left the Santoro family and started your own outfit. (test start)")
	player_tile = City.new().places.home.door
	location = ""


## Part 2 begins: your own outfit. Leaving early = trailer and little cash; staying = warehouse and heist money.
func _start_outfit(stayed: bool) -> void:
	owns_gang = true
	facts.hideout = "warehouse" if stayed else "trailer"
	facts.start_score = money + respect * 10
	vehicle = "sedan" if stayed else "beater"
	if not vehicle in Cars.garage(self):
		Cars.garage(self).append(vehicle)
	_rep(gang, 20 if stayed else 5)
	_set_chapter(5)
	var hq := "a real warehouse" if stayed else "a rusty trailer in Cedar Flats"
	news.emit("You're your own boss now, working out of %s." % hq)
	remember("Started your own outfit, out of %s." % hq)
	facts.biz = Business.start(stayed, money)
	_bring_friend()
	if not text_replied.is_connected(_side_reply):
		text_replied.connect(_side_reply)
	_set_job("Your own outfit", "Run your business from Your Apartment: buy stock, sell it on the street, pay the weekly bills. (Press B anywhere in the city.)", "home", "")


## Rocco's best friend Vince is the one Santoro who comes along. The rest of your crew is all new (Hiring tab).
func _bring_friend() -> void:
	if gang != "romano" or not people.vince.alive:
		return
	crew = Crew.new()
	crew.hire_known("vince")
	facts.vince_comes = true
	remember("Vince left the Santoros to follow you. Your first guy.")
	send_text("vince", "Buddy! It's Vince. I'm basically your first employee. I brought a casserole. Hire the rest from the Hiring tab but I'm the original. Don't let me die. Joke! Mostly!")


func _promoted_catchup() -> void: # already high enough when story 12 lands
	if rank_index() >= 2:
		_promoted(rank_index())


func _promoted(idx: int) -> void:
	trigger_text("promotion")
	news.emit("Promoted: you are now %s. %s" % [rank(), RANK_PERKS[idx]])
	remember("Rose to %s." % rank())
	if story < 12 or idx < 2 or not Crew.CREW_OF.has(gang):
		return
	if crew == null:
		crew = Crew.new()
	var h: String = Crew.HANDLER[gang]
	for rk in Crew.CREW_OF[gang]:
		if idx < rk:
			continue
		for id in Crew.CREW_OF[gang][rk]:
			if not crew.members.has(id):
				crew.hire_known(id)
				news.emit("%s answers to you now. Talk to %s to send them on jobs." % [person_name(id), person_name(h)] if rk == 2 else "%s joins your crew. Pick a right-hand once someone earns it." % person_name(id))


func _own_boss(r: Dictionary, c: String, id: String) -> void:
	if story == 2:
		story = 12
		_gain(250, 10)
		_rel(id, 15)
		var place: String = Game.job.place
		remember("Met %s. You're in." % person_name(id))
		r.text = {"kim": "Han says you were early, quiet and you did not sing along. That is three good things.\n\nWelcome to the Syndicate. Come to me for work. (+$250 +10 respect)",
			"hernandez": "The limes arrived, the policeman went home, and nobody wrote anything down. Perfect.\n\nYou work for the family now. Come see me for work. (+$250 +10 respect)"}[gang]
		news.emit("Your story with %s continues in a later update. Free runs are open." % FACTIONS[gang].name)
		_set_job("Free runs", "Ask %s for work, or explore the city.%s" % [person_name(id), next_goal()], place, id)
		return
	_boss_work(r, c, id)


## Free runs from your boss: a random delivery somewhere in the city.
func _boss_work(r: Dictionary, c: String, boss: String) -> void:
	if c.begins_with("ch:"):
		_chapter_talk(r, c.substr(3), boss)
		return
	if c == "work":
		var done: Array = facts.get("runs_done", [])
		var tier := mini(rank_index(), RUN_TIERS.size() - 1)
		var options: Array = _runs_left(tier, boss, done)
		if options.is_empty() and tier < RUN_TIERS.size() - 1 and rank_index() < RUN_TIERS.size() - 1:
			# every run at this rank is done: you earn the next rank, and the next tier of work
			var need: int = RANK_RESPECT[rank_index() + 1] - respect
			_gain(0, maxi(need, 0))
			r.text = "You've done everything I had at your level. Time you moved up.\n\n"
			tier = mini(rank_index(), RUN_TIERS.size() - 1)
			options = _runs_left(tier, boss, done)
		if options.is_empty(): # top of the ladder and out of fresh runs: start over, dearer
			done = done.filter(func(k): return not str(k).begins_with("%d:" % tier))
			options = _runs_left(tier, boss, done)
		if options.is_empty():
			r.text += "Nothing right now. Check back tomorrow."
			return
		var pick: Array = options[randi() % options.size()]
		facts.run_key = "%d:%s:%s" % [tier, pick[0], pick[2]]
		facts.runs_done = done
		var pay := randi_range(RUN_PAY[tier][0], RUN_PAY[tier][1])
		item = pick[2]
		var tails := ["Don't drop it, don't shake it, don't ask.", "Hand it over personally. Nobody's cousin, nobody's nephew.", "Quiet in, quiet out. If they offer coffee, say no.", "Smile, nod, leave. In that order.", "It's lighter than it looks. Don't let that fool you."]
		r.text += "Take %s to %s. %s" % [pick[2], person_name(pick[0]), tails[randi() % tails.size()]]
		if is_dark():
			r.text += " Night work pays better. Headlights off on the last block."
		_set_job("Run to %s" % person_name(pick[0]), "Deliver %s to %s at %s. Pays $%s." % [pick[2], person_name(pick[0]), place_name(pick[1]), Retro.fmt(int(pay))],
			pick[1], pick[0], {"run": true, "pay": pay, "item": pick[2], "boss": boss})
		return
	var lines := {"sal": ["The Hernandez boys are quiet. I don't like it when they're quiet.", "To Nicky. He owed everybody, but he owed them with style.", "Business is business, kid."],
		"dooho": ["Patience is a business plan.", "The Hernandez trucks were in Midtown again. Write that down. Actually, don't.", "Sing once a month. It keeps the voice honest."],
		"gabriel": ["My nephew says you drive like a grandmother. That is a compliment. Grandmothers never get pulled over.", "The Santoros think the harbor is theirs. The harbor thinks otherwise.", "Eat something. You look like a man who skips breakfast."]}
	var ls: Array = lines.get(boss, ["Business is business."])
	r.text = ls[randi() % ls.size()]
	if not job.get("run", false) and not job.has("heist"):
		r.options = _chapter_options() # the story step first, then plain work
		r.options.append(["Got any work?", "work"])


func _runs_left(tier: int, boss: String, done: Array) -> Array:
	return RUN_TIERS[tier].filter(func(x): return x[0] != boss and alive(x[0]) and not ("%d:%s:%s" % [tier, x[0], x[2]]) in done)


func _talk_lucia(r: Dictionary, c: String, _first: bool) -> void:
	if story == 0:
		match c:
			"":
				r.text = "(From the stove, Gino shouts that the plates will not wash themselves. He tried.)\n\nDishes done? Good boy. Since you were twelve at my sink and you never complain. Come, eat, then I have a favor for you."
				r.options = [["I like it here, Nonna.", "humble"], ["Somebody has to do the dishes.", "raise"]]
			"humble", "raise":
				if c == "humble":
					_rel("lucia", 5)
					r.text = "Of course you do. It is warm and there is soup."
				else:
					r.text = "Somebody! Always somebody. Today somebody eats first."
				r.text += "\n\nMy Salvatore, such a successful businessman, he imports the good tomatoes. Take this crate of my sauce to him at the docks. Pier 9. Don't open the cans, they're sealed fresh."
				r.options = [["Sure, Nonna. How do I get there?", "car"]]
			"car":
				r.text = "Take the pizza car. The keys are on the hook. Keep it for now, until you can buy your own. It's not yours, it's MINE. Bring it back with gas in it."
				r.options = [["Thanks, Nonna.", "take"]]
			_:
				story = 1
				item = "Crate of tomato sauce"
				vehicle = "pizza_car"
				remember("Nonna Lucia lent you the pizza car and sent you to Sal with a crate of her sauce.")
				r.text = "Go. And drive like a normal person, not like a person carrying sauce."
				_set_job("Sauce run", "Drive Nonna Lucia's crate of tomato sauce to Mr. Santoro inside the Pier 9 Warehouse.", "docks", "sal")
		return
	for id in FAMILY:
		if facts.has("letter_" + id):
			var cb: Dictionary = content.get("scenes", {}).get("letter_home", {}).get("callbacks", {})
			var k: String = facts["letter_" + id]
			var line: String = cb.get("lie_hidden" if k == "lie" else k, "")
			if line != "" and randf() < 0.6:
				r.text = "Nonna sighs. \"%s\"" % line.replace("{name}", _short(id))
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
			r.text = "Rocco. Your grandmother is waiting on you. Go wash something, then go see her."
		1:
			if c == "":
				r.text = "My cousin Carmine, you know he fell asleep at a funeral? His own brother's. Anyway. Rocco. You brought the sauce? What've you got?"
				r.options = [["Hand over the crate", "give"], ["Open a can to taste the sauce first", "eat"]]
				return
			item = ""
			if c == "eat":
				facts.ate_cannoli = true
				_rel("tony", -5)
				remember("Opened one of Nonna's sauce cans. It was not sauce. Tony noticed.")
				r.text = "TONY: Boss, the kid opened a can. That's not sauce, kid. Close it. Forget it.\n\nSAL: Ha! Now you know. My mother doesn't, and she never will. Understand? "
			else:
				_rel("tony", 5)
				r.text = "TONY: All cans sealed, boss.\n\nSAL: Good. My mother thinks I sell tomatoes. Let's keep her happy. "
			_rel("sal", 5)
			_gain(100, 5)
			story = 2
			remember("Your father Sal took the sauce crate, gave you $100 for gas and more work.")
			r.text += "Your grandmother says you keep quiet. Quiet I can use. Here's ten for gas. Tone, give the kid something to do. ($100 +5 respect)"
			_set_job("Talk to Tony", "Tony Marchetti has a job for you, right here in the warehouse.", "docks", "tony")
		2, 3, 4, 5, 6, 7:
			r.text = ["Do what Tone and Paulie tell you. Unless it's stupid. Then ask me.", "When I was your age I carried bread too. Real bread. Different times.", "You eat today? Thin men get pushed around.", "Your grandmother called. She says you're too thin and I'm too loud. She's half right.", "Tone says you're learning. Tone has said that twice in thirty years.", "Never carry what you can't explain. Or explain what you can't carry. One of those."][randi() % 6]
		8:
			r.text = "Go home, kid. Sleep. You look like my brother-in-law, and he's been dead two years."
		9:
			if c == "":
				r.text = "Nicky Rossi's dead. Fished out by Pier 4 this morning. He ran numbers for us, sometimes, when he remembered.\n\nNobody touches people in my neighborhood. Find out who did it. Ray Walsh, the cop who eats at Rosie's Diner, hears everything."
				r.options = [["I'll find out.", "go"]]
			elif c == "go":
				r.text = "One more thing. Somebody has to write to Nicky's mother in Palermo. You knew him. You do it.\n\nWhat do you tell her?"
				Audio.letter_home()
				r.options = [["The truth: he was killed over a debt.", "truth"], ["A kind lie: he slipped on the pier.", "lie"], ["Say little, and Sal sends her $200.", "pay"]]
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
					_rel("sal", 5)
					remember("Sal sent Nicky's mother $200 with your letter.")
					r.text = "Money talks when we can't. Good. I'll put in the twenty, it's family business."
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
			_check_chapter() # chapter 2 starts now, so the job hint below points at the right next step
			remember("Told Sal the Hernandez Cartel killed Nicky. The Santoros and the Hernandez Cartel are now at odds.")
			var aside := "\n\nAnd Gino says you gave him a week. Soft. But people remember soft." if facts.has("gino_spared") else ""
			r.text = "Gabriel Hernandez. Over a gambling debt. I sent that man a ham at Christmas! A whole ham!\n\nNobody moves on the Hernandez yet. Nobody eats their limes either. We bury Nicky first, then we eat, then we see. You did good, kid. (+20 respect)" + aside
			_set_job("Free runs", "Ask Sal at Pier 9 for more work, or explore the city and meet people.%s" % next_goal(), "docks", "sal")
			r.text += "\n\nGo to your grandmother's. The whole family will be there after the funeral. Eat something."
			_promoted_catchup()
		_:
			_boss_work(r, c, "sal")


func _talk_tony(r: Dictionary, c: String, first: bool) -> void:
	match story:
		2:
			if c == "":
				r.text = ("Look who graduated from the sink. " if first else "") + "Go to Sunshine Cleaners and pick up my suit. Ticket's under Marchetti. Navy blue. Don't wrinkle it."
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
			_gain(100, 3)
			story = 5
			remember("Brought Tony the wrong suit. He wore it anyway.")
			r.text = "This is brown. I don't own a brown suit.\n\n...I do now. It's not bad, actually. Go see Paulie by the crates, he's got work. ($100 +3 respect)"
			_set_job("Talk to Paulie", "Paulie Esposito has a job for you, by the crates in the warehouse.", "docks", "paulie")
		_:
			if crew != null and (c != "" or story >= 12):
				_crew_talk(r, c)
				return
			if not people.nicky.alive:
				r.text = "Nicky owed me ten bucks. I'm not gonna ask his mother. I'm not that guy. ...Am I that guy?"
			elif facts.has("ate_cannoli"):
				r.text = "Sugar-chin. How's it going."
			else:
				r.text = "Stay out of trouble. Or get in the right kind."


# ---------- crew (chapter two, Santoro) ----------
static func danger_band(d: int) -> String:
	if d <= 3: return "Low"
	if d <= 5: return "Medium"
	if d <= 7: return "High"
	return "Ugly"


func _short(id: String) -> String:
	return {"tony": "Tony", "paulie": "Paulie", "vince": "Vince", "danny": "Danny", "lalo": "Lalo"}.get(id, person_name(id).get_slice(" ", 0))


func _crew_talk(r: Dictionary, c: String) -> void:
	var cj: Dictionary = CREW_JOBS[int(facts.get("crew_job", 0))]
	if c == "" or c == "back":
		var lines := ["Your crew is waiting on you. Here's how they look:"]
		for id in crew.members:
			var m: Dictionary = crew.members[id]
			var st := "dead" if not m.alive else ("hurt" if m.hurt_until_day >= day else Crew.rank(m.skill))
			var rh := ", your right-hand" if crew.right_hand == id else ""
			lines.append("  %s: %s (skill %.0f, nerve %.0f, %d jobs%s)" % [_short(id), st, m.skill, m.nerve, m.jobs_done, rh])
		r.text = "\n".join(lines)
		r.options = [["Got a crew job?", "job"], ["Train someone (one day)", "train"]]
		for id in crew.alive_ids():
			var m: Dictionary = crew.members[id]
			if rank_index() >= 3 and id != crew.right_hand and m.jobs_done >= 3 and m.skill >= Crew.RIGHT_HAND_MIN_SKILL:
				r.options.append(["Make %s your right-hand" % _short(id), "rh:" + id])
		r.options.append(["That's all, %s." % _short(Crew.HANDLER[gang]), "bye"])
	elif c == "job" or c == "other":
		facts.crew_job = randi() % CREW_JOBS.size()
		cj = CREW_JOBS[int(facts.crew_job)]
		r.text = "%s. Danger: %s. Pays $%s.\n%s\n\nWho goes?" % [cj.title, danger_band(cj.danger), Retro.fmt(int(cj.pay)), cj.comic]
		for id in crew.alive_ids():
			if not crew.is_available(id, day):
				continue
			var p := crew.death_chance(id, cj.danger, day, cj.tags)
			var who := _short(id) + (" (your right-hand)" if id == crew.right_hand else "")
			r.options.append(["Send %s (risk: %s)" % [who, Crew.risk_word(p)], "send:" + id])
			r.options.append(["Send %s and go along yourself" % _short(id), "sendme:" + id])
		r.options.append(["Something else?", "other"])
		r.options.append(["Not today.", "back"])
	elif c.begins_with("send"):
		var id := c.get_slice(":", 1)
		var me := c.begins_with("sendme")
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var out: Dictionary = crew.send([id], cj.danger, rng, day, me, cj.tags)
		var res: Dictionary = out.results[0] if not out.results.is_empty() else {"result": "fail"}
		var nm := _short(id)
		var extra := ""
		if res.has("moment"):
			extra = "\n(%s's Ultimate kicked in: %s.)" % [nm, Crew.ULTIMATES[res.moment].name]
		if me and rng.randf() < cj.danger * (0.03 if ultimate == "iron_nerve" else 0.06):
			_cash(-150, "Doctor, after the beating")
			day += 1
			extra += "\nYou took a beating yourself. A day in bed and $150 for the doctor."
		match res.result:
			"success":
				_gain(cj.pay, 3, cj.title)
				_envelope(cj.title, cj.pay)
				_rel(id, 5)
				r.text = "%s came back with the money and a story to tell for a month. (+$%s, +3 respect)" % [nm, Retro.fmt(int(cj.pay))]
				remember("%s pulled off: %s." % [nm, cj.title])
				Chatter.note(self, "big_win", id)
			"partial":
				_gain(cj.pay / 2, 1, cj.title + " (half)")
				r.text = "%s got it done, mostly. Banged up and out for a couple of days. (+$%s)" % [nm, Retro.fmt(int(cj.pay / 2))]
				remember("%s came back hurt from: %s." % [nm, cj.title])
			"fail":
				var bs: String = FACTIONS[gang].boss
				_rel(bs, -2)
				r.text = "%s came back empty-handed and embarrassed. %s won't love that." % [nm, _short(bs)]
				remember("%s botched: %s." % [nm, cj.title])
				Chatter.note(self, "job_botched", id)
			"death":
				people[id].alive = false
				Audio.funeral()
				remember("%s died on a job you sent him on: %s." % [nm, cj.title])
				for other in PEOPLE:
					if other != id and PEOPLE[other].faction == gang and people[other].alive:
						_rel(other, -5)
				var grief := ""
				if id == "tony":
					_rel("sal", -40)
					grief = "\n\nSal hasn't said a word since. He will, eventually, and you won't like it."
				r.text = "%s didn't come back.%s\n\nSomebody has to write to %s. What do you tell them?" % [nm, grief, FAMILY.get(id, "the family")]
				facts.letter_for = id
				Audio.letter_home()
				r.options = [["Tell the truth", "letter:truth"], ["Tell a kind lie", "letter:lie"], ["Send money ($1,000 %s)" % ("yours" if owns_gang else "Sal pays"), "letter:pay"]]
				return
		r.text += extra
		r.options = [["Another job?", "job"], ["How are the boys?", "back"]]
	elif c.begins_with("letter:"):
		var kind := c.get_slice(":", 1)
		var id: String = facts.get("letter_for", "vince")
		facts["letter_" + id] = kind
		Audio.letter_seal()
		if kind == "pay" and owns_gang: # it's your outfit: your money
			_cash(-1000, "Money home to %s" % FAMILY.get(id, "the family").get_slice(",", 0))
		var tmpl: Dictionary = content.get("scenes", {}).get("letter_home", {}).get("options", {}).get(kind, {})
		var t: String = tmpl.get("text", "You write the letter and seal it.")
		t = t.replace("{name}", _short(id)).replace("{family}", FAMILY.get(id, "family").get_slice(",", 0)).replace("$10,000", "$1000")
		remember("Wrote to %s: %s." % [FAMILY.get(id, "the family"), {"truth": "the truth", "lie": "a kind lie", "pay": "money and a short letter"}[kind]])
		r.text = t
		r.options = [["How are the boys?", "back"]]
	elif c == "train":
		r.text = "Who trains? It takes the day. Skill only goes so far in a gym; the street does the rest."
		for id in crew.alive_ids():
			r.options.append(["Train %s" % _short(id), "tr:" + id])
		r.options.append(["Never mind.", "back"])
	elif c.begins_with("tr:"):
		var id := c.get_slice(":", 1)
		var up := crew.train(id, 1, Hideout.train_mult(facts.get("biz", {})))
		day += 1
		changed.emit()
		r.text = ("%s gets better. Skill up!" % _short(id)) if up > 0.0 else ("%s sweats through a day of drills. It's going in, slowly. (Day %d)" % [_short(id), day])
		r.options = [["How are the boys?", "back"]]
	elif c.begins_with("rh:"):
		var id := c.get_slice(":", 1)
		crew.set_right_hand(id)
		_rel(id, 15)
		remember("Made %s your right-hand man." % _short(id))
		r.text = "%s, your right-hand. Every job gets safer for the others. Just don't spend them like pocket change." % _short(id)
		r.options = [["How are the boys?", "back"]]


func _talk_paulie(r: Dictionary, c: String, first: bool) -> void:
	match story:
		5:
			if c == "":
				r.text = ("Paulie. Don't shake my hand, my knee hurts. " if first else "") + "Gino at the pizzeria pays the family a hundred a week. My knee says you go get it."
				r.options = [["I'm on it.", "go"]]
			else:
				story = 6
				_set_job("Collect from the pizzeria", "Gino owes the family $1000. Go to Gino's Pizzeria and collect.", "pizzeria", "gino")
				r.text = "Be polite. Be firm. If he cries, that's normal."
		7:
			if facts.has("gino_paid"):
				_gain(200, 5)
				_rel("paulie", 5)
				r.text = "A hundred, all here. Keep twenty. My knee says you're alright. ($200 +5 respect)"
			else:
				_gain(0, -3)
				_rel("paulie", -5)
				r.text = "A week? You gave him a WEEK? My knee is gonna hear about this. My knee and Sal. (-3 respect)"
			r.text += "\n\nLast thing today. Donna left an envelope for Father Dom at St. Anthony's. Then go home, get some sleep."
			story = 8
			_set_job("Envelope for Father Dom", "Take Donna's envelope to Father Dom at St. Anthony's Church, then go home to sleep.", "church", "dom")
		_:
			r.text = ["My knee says rain.", "My knee says the Hernandez boys are up to something.", "In '62 I took a bullet in this knee. Well. Near it. A bee, actually."][randi() % 3]
			var idle_line := Chatter.idle("paulie", self) if randf() < 0.5 else ""
			if idle_line != "":
				r.text = idle_line


func _talk_vince(r: Dictionary, _c: String, first: bool) -> void:
	if first:
		r.text = "Hey, you're the new guy! Vince. I've been here three weeks, so I'm basically a veteran. Ask me anything. Not about guns. Or cars."
	elif not people.nicky.alive:
		r.text = "Nicky taught me cards. I lost forty bucks. Still. Nice guy. Really nice guy."
	elif facts.has("ate_cannoli"):
		r.text = "You ate the boss's cannoli and LIVED? You're a legend, man."
	else:
		r.text = "One day we'll run this town, you and me. Or at least this warehouse. Or this corner."
		var idle_line := Chatter.idle("vince", self) if randf() < 0.6 else ""
		if idle_line != "":
			r.text = idle_line


func _talk_dom(r: Dictionary, c: String, _first: bool) -> void:
	if story == 8 and not facts.has("dom_done"):
		facts.dom_done = true
		_gain(100, 3)
		r.text = "Donna's envelope. And I have one for her. Tell her it is not the same envelope. She will know what that means. ($100 +3 respect)\n\nGo home, my son. Sleep. Confession is Saturday. Bring doughnuts."
		_set_job("Get some sleep", "Head home to Your Apartment and sleep until morning.", "home", "")
		return
	r.text = ["Confession is Saturday. Bring doughnuts.", "I hear everything and I say nothing. It is a very quiet job. I recommend it.", "The roof fund is always accepting. The roof fund is always leaking."][randi() % 3]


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
			if ultimate == "silver_tongue":
				r.options.append(["[Silver Tongue] Talk him round", "talk"])
			if money >= 200:
				r.options.append(["Maybe $200 buys more pie? ($200)", "bribe"])
			r.options.append(["Never mind.", "bye"])
			return
		if c == "bye":
			r.text = "Come back when you're hungry. For pie."
			return
		if c == "talk":
			_rel("ray", 5)
			r.text = "You talk about pie, the weather, his pension, his knees. Somehow he ends up telling you. "
		elif c == "bribe":
			money -= 200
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


# ---------- Kim and Hernandez recruitment intros (beats from content/intros.json) ----------
func _intro_beats(r: Dictionary, c: String, id: String) -> bool:
	var beats: Array = content.get("intros", {}).get(gang, {}).get("beats", [])
	var i := int(facts.get("beat", 0))
	if c.begins_with("ch:") and i < beats.size():
		var ch: Dictionary = beats[i].choices[int(c.get_slice(":", 1))]
		_rel(id, int(ch.trust))
		facts.beat = i + 1
		r.name = beats[i].speaker
		r.text = ch.reply
		r.options = [["...", "next"]] if i + 1 < beats.size() else []
		return i + 1 < beats.size()
	if c == "next":
		i += 1
		facts.beat = i
	if i >= beats.size():
		return false
	var b: Dictionary = beats[i]
	r.name = b.speaker
	r.text = b.text
	if b.has("choices"):
		for k in b.choices.size():
			r.options.append([b.choices[k].text, "ch:%d" % k])
	elif i + 1 < beats.size():
		r.options = [["...", "next"]]
	else:
		return false
	return true


## Kim and Hernandez crew members (no scripted story): a line in their own voice.
func _talk_crew(r: Dictionary, id: String, first: bool) -> void:
	r.text = Chatter.idle(id, self)
	if first or r.text == "":
		r.text = CREW_INTRO.get(id, "...")
	if crew != null and crew.members.has(id) and crew.members[id].alive:
		var ult_txt: String = (crew.members[id].ultimate_id.capitalize().replace("_", " ") + ", ") if Crew.ABILITIES else ""
		r.text += "\n\n(%s: %sskill %.0f)" % [Crew.rank(crew.members[id].skill), ult_txt, crew.members[id].skill]


func _talk_han(r: Dictionary, c: String, _first: bool) -> void:
	if gang == "kim" and story == 0:
		if _intro_beats(r, c, "han"):
			return
		story = 1
		item = "Sealed menu folder"
		vehicle = "delivery_van"
		r.text += "\n\nHAN: Take the restaurant's delivery van. It is not yours. It is on loan until you can buy your own, and I know exactly how much gas is in it.\n\n(Take the folder to Joon, the bartender at the Lucky Star Bar.)"
		_set_job("The menu folder", "Carry the sealed menu folder to Joon at the Lucky Star Bar. Hand it to him only.", "starbar", "joon")
		remember("Manager Han trusted you with a sealed menu folder.")
		return
	if gang == "kim" and crew != null and story >= 12:
		_crew_talk(r, c)
		return
	r.text = "Table nine is singing again. Some nights I believe in nothing."


func _talk_joon(r: Dictionary, c: String, first: bool) -> void:
	if gang == "kim" and story == 1:
		if c == "":
			r.text = "*singing* ...and I'll never love agaaain... Oh. Hi. You have something for me?"
			r.options = [["Hand over the folder", "give"], ["Compliment his singing", "sing"]]
			return
		if c == "sing":
			_rel("joon", 10)
			r.text = "You really think so? Nobody says that. Nobody says ANYTHING, actually. Give me the folder.\n\n"
		item = ""
		_gain(200, 5)
		story = 2
		r.text += "Good. Tell Han the menu is perfect. Tell Mr. Kim the same. ($200 +5 respect)"
		_set_job("Meet Mr. Kim", "Dooho Kim wants to see you at Seoul Garden Karaoke.", "karaoke", "dooho")
		return
	r.text = "Requests? I only do ballads. Sad ones." if not first else "Joon. I tend bar and I sing. One of those I'm good at."


func _talk_mateo(r: Dictionary, c: String, _first: bool) -> void:
	if gang == "hernandez" and story == 0:
		if _intro_beats(r, c, "mateo"):
			return
		story = 1
		item = "Crate of very fresh limes"
		vehicle = "produce_truck"
		r.text += "\n\nMATEO: Keep the yard's truck for now. My uncle says it's on loan until you can buy your own. Don't fall in love with it, it's older than me.\n\n(Take the limes to Ernesto at El Farolito Taqueria.)"
		_set_job("The lime crate", "Drive the crate of very fresh limes to Ernesto at El Farolito Taqueria.", "taqueria", "ernesto")
		remember("Mateo Hernandez gave you a crate of very fresh limes.")
		return
	if gang == "hernandez" and crew != null and story >= 12:
		_crew_talk(r, c)
		return
	r.text = "My uncle asks about you. That's good. Usually."


func _talk_ernesto(r: Dictionary, c: String, _first: bool) -> void:
	if gang == "hernandez" and story == 1:
		match c:
			"":
				r.name = "Officer at the light"
				r.text = "At the last red light, a patrol car pulls up beside the truck. The officer looks at the crate. Then at you.\n\n\"What's in the box?\""
				r.options = [["\"Only limes, officer.\"", "calm"]]
				if ultimate == "silver_tongue":
					r.options.append(["[Silver Tongue] Offer him a lime for his tea", "tongue"])
				if ultimate == "wheelman":
					r.options.append(["[Wheelman] Wait for the green and vanish into traffic", "drive"])
				return
			"calm":
				if randf() < 0.65:
					r.text = "He stares a second too long, then waves you on. Your shirt is now a different color.\n\n"
				else:
					money = maxi(0, money - 10)
					r.text = "He writes you a ticket for a broken tail light that isn't broken. $100. He doesn't look in the crate.\n\n"
			"tongue":
				_gain(0, 2)
				r.text = "Five minutes later he has a lime, a recipe for agua fresca and your sympathy for his divorce. He waves you on.\n\n"
			"drive":
				_gain(0, 2)
				r.text = "The light turns green. Three lane changes and one alley later, there is no patrol car.\n\n"
		item = ""
		_gain(200, 5)
		story = 2
		r.name = person_name("ernesto")
		r.text += "ERNESTO: The limes! Very fresh. Here's your gas money. Mr. Hernandez wants to see you at the produce yard. ($200 +5 respect)"
		_set_job("Meet Gabriel Hernandez", "Gabriel Hernandez wants to see you at Hernandez Produce.", "produce", "gabriel")
		return
	r.text = "Al pastor's good today. The limes are excellent. I wonder why."


func _boss_line(r: Dictionary, f: String, lines: Array) -> void:
	var v: int = reps[f]
	r.text = lines[0] if v <= -15 else (lines[2] if v >= 20 else lines[1])
	r.text += "\n\n(%s: %s)" % [FACTIONS[f].name, stance(v)]


func _talk_sascha(r: Dictionary, c: String, first: bool) -> void:
	Cameos.talk_sascha(self, r, c, first)


func _talk_dkim(r: Dictionary, c: String, first: bool) -> void:
	Cameos.talk_dk(self, r, c, first)


func _talk_rayven(r: Dictionary, c: String, first: bool) -> void:
	Cameos.talk_rayven(self, r, c, first)


func _talk_rosa(r: Dictionary, _c: String, _first: bool) -> void:
	_boss_line(r, "santos", ["Out. Now. Before the band starts and I get distracted.",
		"Sal's new kid? Hmm. You dance? Everybody here dances. Even the bouncers.", "Mi amor! Sal's boy! Sit, eat something, the band starts at nine."])


func _talk_walter(r: Dictionary, _c: String, _first: bool) -> void:
	_boss_line(r, "jackson", ["Son, I've buried men who walked in here like that. Sit down or walk out, but do it slowly.",
		"Sal Santoro's new runner. Sit. The debate today is the best sandwich in the city. Wrong answers get swept out with the hair.", "Good to see you. Nobody hurries in my shop, so sit, get a trim, and tell me what you heard."])


func _talk_tal(r: Dictionary, _c: String, _first: bool) -> void:
	_boss_line(r, "pastel", ["You owe me nothing yet. Let us keep it that way.",
		"Sit. Tea? You play chess? No? Pity. Nobody plays chess anymore.", "Santoro's quiet one. I like quiet. Have some tea, it is very hot. Like the bathhouse."])


func _talk_gabriel(r: Dictionary, _c: String, _first: bool) -> void:
	if not people.nicky.alive and story >= 12:
		r.text = "You look at me like I owe you something. Nicky owed ME. Remember that."
		r.text += "\n\n(%s: %s)" % [FACTIONS.hernandez.name, stance(reps.hernandez)]
		return
	_boss_line(r, "hernandez", ["A Santoro kid in my store. Buy something or leave. Preferably leave.",
		"Limes are fresh today. Very fresh. You want a crate?", "Amigo! Take a mango. On the house."])


func _talk_dooho(r: Dictionary, _c: String, _first: bool) -> void:
	_boss_line(r, "kim", ["We have nothing to discuss.",
		"We have not done business. Let us keep it polite, for now. Do you sing?", "You are polite. In this city, that is rare. Room three is free, if you want to sing."])



func place_name(id: String) -> String:
	return City.PLACE_DEFS[id].name


# ---------- save / load ----------
## Bump SAVE_VERSION when the save layout changes and add a step to _migrate(), so old saves keep loading.
const SAVE_VERSION := 2
var _last_autosave := -999.0


## Quiet save into the slot you are playing, at most once a minute. Call it at calm moments (arriving somewhere).
func autosave() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_autosave < 60.0:
		return
	_last_autosave = now
	save_game()


func save_game() -> bool:
	var data := {"version": SAVE_VERSION, "campaign": campaign, "gang": gang, "vehicle": vehicle, "owns_gang": owns_gang, "ultimate": ultimate, "crew": crew.to_dict() if crew != null else {}, "money": money, "respect": respect, "day": day, "story": story, "item": item, "job": job,
		"facts": facts, "people": people, "reps": reps, "memories": memories, "text_log": text_log, "ledger": ledger,
		"tile": [player_tile.x, player_tile.y], "map": 3, "location": location, "call": pending_call, "texts_waiting": pending_texts}
	return _write_safely(slot_path(save_slot), JSON.stringify(data))


## Writes to a temp file, keeps the previous save as .bak, then renames: a crash mid-save never costs the old save.
func _write_safely(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(tmp, path) == OK


## Reads a save file as a Dictionary, falling back to its .bak if damaged. {} = nothing usable.
func _read_save(path: String) -> Dictionary:
	for p in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			var d = JSON.parse_string(FileAccess.get_file_as_string(p))
			if typeof(d) == TYPE_DICTIONARY:
				return d
	return {}


## Upgrades an old save to the current layout. Add one `if v < N` block per SAVE_VERSION bump.
func _migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 1))
	if v < 2: # v2 added the ledger
		d["ledger"] = d.get("ledger", [])
	d["version"] = SAVE_VERSION
	return d


## Replay memory, kept apart from the save: {gang_id: ending title}.
func finished_families() -> Dictionary:
	if not FileAccess.file_exists(META_PATH):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return {}
	return d.get("finished", {})


func record_finish(ending_title: String) -> void:
	Medals.check(self)
	var done: Dictionary = finished_families()
	done[gang] = ending_title
	var f := FileAccess.open(META_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"finished": done, "medals": Medals.meta_ids()}))


func slot_path(n: int) -> String:
	return SAVE_PATH if n <= 1 else "user://save_%d.json" % n


func has_save() -> bool:
	for n in range(1, SLOTS + 1):
		if FileAccess.file_exists(slot_path(n)):
			return true
	return false


## The slot saved most recently (0 if none).
func latest_slot() -> int:
	var best := 0
	var t := -1
	for n in range(1, SLOTS + 1):
		if FileAccess.file_exists(slot_path(n)):
			var m: int = FileAccess.get_modified_time(slot_path(n))
			if m > t:
				t = m
				best = n
	return best


## Where a new game goes: the first empty slot, else the one played least recently.
func free_slot() -> int:
	var oldest := 1
	var t := -1
	for n in range(1, SLOTS + 1):
		if not FileAccess.file_exists(slot_path(n)):
			return n
		var m: int = FileAccess.get_modified_time(slot_path(n))
		if t < 0 or m < t:
			t = m
			oldest = n
	return oldest


## One line for the load menu, "" for an empty slot.
func slot_info(n: int) -> String:
	var d := slot_summary(n)
	if d.is_empty():
		return ""
	if d.get("damaged", false):
		return "Damaged save"
	return "%s  ·  Week %d  ·  %s  ·  $%s" % [d.where, d.week, d.rank, Retro.fmt(int(d.money))]


## What a save slot shows: {} when empty, {damaged} when unreadable, else where you are in the story.
func slot_summary(n: int) -> Dictionary:
	if not FileAccess.file_exists(slot_path(n)):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(slot_path(n)))
	if typeof(d) != TYPE_DICTIONARY:
		return {"damaged": true}
	var g: String = d.get("gang", "romano")
	var ch: int = int(d.get("facts", {}).get("chapter", 1))
	var names: Array = content.get("chapters", {}).get("names", [])
	var day_n: int = int(d.get("day", 1))
	var where := "Part Two" if ch >= 5 else "Chapter %d" % ch
	if ch < names.size() and names[ch] != "":
		where += ": " + str(names[ch])
	if d.get("campaign", "santoro") == "perro":
		var nm := Missions.title_of(str(d.get("facts", {}).get("perro", {}).get("mission", "")))
		where = "Santo Perro  ·  " + ("Part Two" if ch >= 5 else "Chapter %d" % ch) + (": " + nm if nm != "" else "")
	var rk := 0
	for i in RANK_RESPECT.size():
		if int(d.get("respect", 0)) >= RANK_RESPECT[i]:
			rk = i
	return {"where": where, "chapter": ch, "day": day_n, "week": (day_n - 1) / 7 + 1, "money": int(d.get("money", 0)),
		"rank": rank_title(g, rk), "part2": ch >= 5}


func delete_slot(n: int) -> void:
	if FileAccess.file_exists(slot_path(n)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(n)))


func load_game(slot := 0) -> bool:
	if slot <= 0:
		slot = save_slot if FileAccess.file_exists(slot_path(save_slot)) else latest_slot()
	if slot <= 0 or not FileAccess.file_exists(slot_path(slot)):
		return false
	var d := _read_save(slot_path(slot))
	if d.is_empty() or int(d.get("version", 1)) > SAVE_VERSION: # damaged, or from a newer game
		return false
	d = _migrate(d)
	save_slot = slot
	new_game(d.get("gang", "romano"), d.get("ultimate", ""), true, str(d.get("campaign", "santoro")))
	vehicle = d.get("vehicle", "")
	owns_gang = d.get("owns_gang", false)
	if not d.get("crew", {}).is_empty():
		crew = Crew.from_dict(d.crew)
	money = int(d.get("money", 20))
	respect = int(d.get("respect", 0))
	day = int(d.get("day", 1))
	story = int(d.get("story", 0))
	item = d.get("item", "")
	job = d.get("job", {})
	if job.has("pay"):
		job.pay = int(job.pay)
	facts = d.get("facts", facts)
	memories = d.get("memories", [])
	text_log = d.get("text_log", [])
	ledger = d.get("ledger", [])
	var saved_people: Dictionary = d.get("people", {})
	for id in saved_people:
		if people.has(id): # people added after the save was made keep their defaults
			var sp: Dictionary = saved_people[id]
			var met := bool(sp.get("met", false))
			var extra: Dictionary = sp.duplicate() # keys added later (seen_day ...) must survive a load too
			extra.merge({"met": met, "alive": bool(sp.get("alive", true)), "rel": int(sp.get("rel", 0)), "know": int(sp.get("know", 2 if met else 0))}, true)
			people[id] = extra
			if dormant(id):
				people[id].dormant = true
	# saves from before this fix: anyone you have a relationship with, or who works for you, is met
	for id in people:
		if int(people[id].rel) != 0 and not people[id].met:
			meet(id)
	if crew != null:
		for id in crew.members:
			if people.has(id) and not people[id].met:
				meet(id) # (meeting again would bump how well you know them: a load must not change anything)
	var saved_reps: Dictionary = d.get("reps", {})
	for f in saved_reps:
		if reps.has(f):
			reps[f] = int(saved_reps[f])
	var tl: Array = d.get("tile", [player_tile.x, player_tile.y])
	player_tile = Vector2i(int(tl[0]), int(tl[1]))
	var saved_map := int(d.get("map", 1))
	if saved_map < 3: # saved on an older map: the small city (1), or the 5-tile-block big map (2)
		var old_org := Vector2i(35, 25)
		var old: Vector2i = player_tile if saved_map < 2 else player_tile - old_org
		player_tile = City.from_old(old)
		var pk: Variant = facts.get("parked")
		if pk is Dictionary and pk.has("x"):
			var q := City.from_old(Vector2i(int(pk.x), int(pk.y)) - (Vector2i.ZERO if saved_map < 2 else old_org))
			pk.x = q.x
			pk.y = q.y
			pk.erase("px")
			pk.erase("py")
	location = d.get("location", "")
	pending_call = d.get("call", {})
	pending_texts = d.get("texts_waiting", [])
	changed.emit()
	return true
