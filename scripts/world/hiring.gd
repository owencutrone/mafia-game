class_name Hiring
extends RefCounted
## Part 2: hire your own people at the hideout (research/mafia-design.md sec 6 and 6b).
## Each week 3 authored candidates show up. You see a fuzzy report, not numbers. Ask up to 3
## questions: each answer sharpens the report a little. Competence and charm trade off.
## Ultimates are locked and hidden until hired. State lives in Game.facts.biz.hire / facts.hires.

const PROMPTS := {"why": "Why this life?", "worst": "Worst thing you've done?", "want": "What do you want?", "never": "What would you never do?"}
const MAX_ASKS := 3
## skill/nerve 1-10, charm 1-10 (trades off with competence), noise = how misleading the report is.
const CANDIDATES := [
	{"id": "bruno", "name": "Frankie Bruno", "type": "Safe Pro", "skill": 8, "nerve": 7, "charm": 2, "noise": 1, "ult": "iron_nerve", "suit": "3a3a40", "skin": "e4b890", "fee": 1500,
		"a": {"why": "Pays better than the docks.", "worst": "Nothing I'd tell a stranger.", "want": "Steady work. Fridays off.", "never": "Talk to cops."}},
	{"id": "gigi", "name": "Gigi Lombardi", "type": "Lovable Screwup", "skill": 2, "nerve": 4, "charm": 9, "noise": 3, "ult": "lucky", "suit": "c06a8a", "skin": "f0c8a8", "fee": 400,
		"a": {"why": "I got fired from the bakery. For eating the bakery.", "worst": "I once drove a getaway car to the wrong bank. It was closed. We just went home.", "want": "A cool nickname. Not 'Gigi'.", "never": "Miss a birthday. I make cakes for everybody."}},
	{"id": "sammy", "name": "Sammy Caruso", "type": "Old Hand", "skill": 6, "nerve": 8, "charm": 5, "noise": 1, "ult": "mother_hen", "suit": "5a4a3a", "skin": "e0b48c", "fee": 900,
		"a": {"why": "Thirty years in. Didn't learn anything else.", "worst": "Left a guy behind once. I think about him.", "want": "To retire with my knees.", "never": "Leave a guy behind again."}},
	{"id": "minjun", "name": "Min-jun Lee", "type": "Safe Pro", "skill": 7, "nerve": 6, "charm": 3, "noise": 1, "ult": "wheelman", "suit": "22303a", "skin": "eccaa4", "fee": 1300,
		"a": {"why": "I drive well. People pay for that.", "worst": "Ran a red light. On purpose. Twice.", "want": "A better car than yours.", "never": "Drive drunk. Or slow."}},
	{"id": "soyeon", "name": "So-yeon Park", "type": "Wildcard", "skill": 5, "nerve": 9, "charm": 6, "noise": 4, "ult": "iron_nerve", "suit": "3a2a3a", "skin": "eccaa4", "fee": 800,
		"a": {"why": "My uncle said I was too nice for this. I want to prove him wrong.", "worst": "Broke a man's nose with a karaoke microphone. He was singing flat.", "want": "Respect. And the good microphone.", "never": "Sing a ballad sober."}},
	{"id": "hyuk", "name": "Hyuk Choi", "type": "Lovable Screwup", "skill": 3, "nerve": 3, "charm": 8, "noise": 3, "ult": "lucky", "suit": "8a6e4a", "skin": "eccaa4", "fee": 400,
		"a": {"why": "My mom thinks I'm an accountant. Please don't tell her.", "worst": "I lost a whole truck. It was parked. I just forgot where.", "want": "Enough money to actually become an accountant.", "never": "Lie to my mom. Except about this."}},
	{"id": "rafa", "name": "Rafael Torres", "type": "Loose Cannon", "skill": 8, "nerve": 6, "charm": 4, "noise": 2, "ult": "brawler", "suit": "7a3a22", "skin": "a8714a", "fee": 1200, "volatile": true,
		"a": {"why": "I like a fight. You look like you get into a lot of them.", "worst": "Started a brawl at a quinceañera. I was the godfather.", "want": "Somebody to point me at.", "never": "Back down. It's a problem, I know."}},
	{"id": "lupe", "name": "Lupe Ramirez", "type": "Old Hand", "skill": 6, "nerve": 7, "charm": 6, "noise": 1, "ult": "mother_hen", "suit": "5a3a5a", "skin": "b07a50", "fee": 900,
		"a": {"why": "My husband did this. Now I do it better.", "worst": "Ran his books for ten years. He never knew how much I kept.", "want": "My grandkids through college.", "never": "Work for a man who yells."}},
	{"id": "chuy", "name": "Chuy Morales", "type": "Eager Kid", "skill": 3, "nerve": 5, "charm": 7, "noise": 3, "ult": "wheelman", "suit": "c9a86a", "skin": "b07a50", "fee": 300,
		"a": {"why": "Everybody on my block wants to be you. I asked first.", "worst": "Stole a bike. Gave it back. Stole it again.", "want": "To learn. Seriously. Teach me anything.", "never": "Rat. Not even on my brother, and he deserves it."}},
	{"id": "dee", "name": "Dee Washington", "type": "Safe Pro", "skill": 7, "nerve": 7, "charm": 4, "noise": 1, "ult": "iron_nerve", "suit": "2e3a5a", "skin": "7a4a2e", "fee": 1400,
		"a": {"why": "I did two tours. Civilian jobs are boring.", "worst": "Kept quiet when I should have spoken up.", "want": "A crew that doesn't panic.", "never": "Hurt a kid."}},
	{"id": "marcus", "name": "Marcus Reed", "type": "Wildcard", "skill": 4, "nerve": 6, "charm": 7, "noise": 4, "ult": "brawler", "suit": "4a3a2a", "skin": "7a4a2e", "fee": 600, "secret": "cop_cousin",
		"a": {"why": "Barbershop talk got boring. I want to be the story.", "worst": "Nothing big. Swear. Ask my cousin. ...Actually don't.", "want": "Money for my own shop.", "never": "Cut a bad fade. Or a bad deal."}},
	{"id": "oksana", "name": "Oksana Petrenko", "type": "Loose Cannon", "skill": 7, "nerve": 8, "charm": 3, "noise": 2, "ult": "brawler", "suit": "4a5a3a", "skin": "f0c8a8", "fee": 1100, "volatile": true,
		"a": {"why": "Tal Pastel fired me for being 'too much'. I am exactly enough.", "worst": "Threw a man into the bathhouse pool. In winter. Outdoor pool.", "want": "For Tal to hear I'm doing great.", "never": "Apologize to Tal."}},
	{"id": "billy", "name": "Billy Ray Dixon", "type": "Lovable Screwup", "skill": 2, "nerve": 6, "charm": 9, "noise": 3, "ult": "lucky", "suit": "9a8a4a", "skin": "e4b890", "fee": 300,
		"a": {"why": "Earl's my cousin and he said I talk too much. I'm talking to you though.", "worst": "Taught Biscuit the dog to open the fridge. Now he won't stop.", "want": "A dog of my own. And maybe a truck.", "never": "Eat at a place with no ketchup."}},
	{"id": "ana", "name": "Ana Reyes", "type": "Eager Kid", "skill": 4, "nerve": 4, "charm": 6, "noise": 2, "ult": "mother_hen", "suit": "b0303a", "skin": "c8946a", "fee": 350,
		"a": {"why": "Rosa Santos taught me shoes matter. You taught me nothing yet. Let's fix that.", "worst": "Faked a sick note. From a real doctor. Who was my grandpa.", "want": "My own corner one day.", "never": "Wear ugly shoes to a job."}},
]

## Santo Perro faces: Terrace and Strip people who walk into the barbershop back room. The old pool is dormant there.
const PERRO_CANDIDATES := [
	{"id": "tamika", "name": "Tamika Rowe", "type": "Safe Pro", "skill": 7, "nerve": 7, "charm": 4, "noise": 1, "ult": "iron_nerve", "suit": "3a2a4a", "skin": "7a4a2e", "fee": 1400,
		"a": {"why": "Twelve years at the credit union. They never once counted what I took home in my head.", "worst": "I know where every camera on the Terrace points.", "want": "A boss who reads the numbers.", "never": "Skim from the people on my own block."}},
	{"id": "lamar", "name": "Lamar \"Lam\" Whitfield", "type": "Eager Kid", "skill": 3, "nerve": 6, "charm": 7, "noise": 3, "ult": "wheelman", "suit": "c9a86a", "skin": "6a4226", "fee": 300,
		"a": {"why": "My cousin runs the bus station. I know every shortcut in Santo Perro.", "worst": "Got a ticket doing ninety in a school zone. On a Sunday. Nobody was there.", "want": "A car with a working radio.", "never": "Leave a passenger behind."}},
	{"id": "big_ez", "name": "Ezekiel \"Big Ez\" Moody", "type": "Old Hand", "skill": 6, "nerve": 8, "charm": 5, "noise": 1, "ult": "brawler", "suit": "4a4a4a", "skin": "7a4a2e", "fee": 900,
		"a": {"why": "Lost the shop in the fire years back. Moss kept the lights on for my kids.", "worst": "I did a bid in Lowell. I do not talk about Lowell.", "want": "To see my daughter graduate.", "never": "Bring a gun near a kid."}},
	{"id": "marisol", "name": "Marisol Vega", "type": "Wildcard", "skill": 6, "nerve": 8, "charm": 6, "noise": 3, "ult": "ghost", "suit": "3a2a3a", "skin": "c8946a", "fee": 1100,
		"a": {"why": "El Faro is loud. I wanted a job where being quiet pays.", "worst": "I borrowed a priest's collar once. For eleven days.", "want": "Out of my brother's shadow.", "never": "Work for the Triangle."}},
	{"id": "bean", "name": "Dwayne \"Beans\" Okafor", "type": "Lovable Screwup", "skill": 2, "nerve": 4, "charm": 9, "noise": 3, "ult": "lucky", "suit": "8a6e4a", "skin": "6a4226", "fee": 350,
		"a": {"why": "I lost three jobs this year. All of them were my fault. Nothing against you.", "worst": "I locked the Kings' van in the Reef parking lot. On game day. With the keys on the roof.", "want": "To be useful once.", "never": "Hold a grudge. I forget why by lunch."}},
	{"id": "gus", "name": "Gus Pappas", "type": "Old Hand", "skill": 7, "nerve": 6, "charm": 5, "noise": 1, "ult": "mother_hen", "suit": "5a4a3a", "skin": "e0b48c", "fee": 900,
		"a": {"why": "Forty years on the docks. My knees filed a complaint.", "worst": "I once sold the same crate twice. Same buyer. He thanked me.", "want": "A chair by a window.", "never": "Lie to Whitecliff. Father Finn always knows."}},
	{"id": "neon", "name": "Nia \"Neon\" Castellanos", "type": "Loose Cannon", "skill": 7, "nerve": 8, "charm": 4, "noise": 2, "ult": "brawler", "suit": "1e6b45", "skin": "c8946a", "fee": 1100, "volatile": true,
		"a": {"why": "I dealt cards at the Marquee. Papa Copper does not tip.", "worst": "Broke a high roller's wrist. He was counting cards. Badly.", "want": "Somebody to point me at.", "never": "Say sorry first."}},
	{"id": "pops", "name": "Percy \"Pops\" Dunmore", "type": "Safe Pro", "skill": 8, "nerve": 6, "charm": 3, "noise": 1, "ult": "iron_nerve", "suit": "2e3a5a", "skin": "7a4a2e", "fee": 1500,
		"a": {"why": "Locksmith. Thirty years. People stopped locking things.", "worst": "I opened a door that should have stayed shut. Ask me later.", "want": "Steady work and a quiet week.", "never": "Open a door with a kid behind it."}},
]


static func _all() -> Array:
	return PERRO_CANDIDATES if Game.is_perro() else CANDIDATES


static func get_c(id: String) -> Dictionary:
	for c in PERRO_CANDIDATES + CANDIDATES:
		if c.id == id:
			return c
	return {}


## This week's 3 faces (same all week). Hired people never come back to the pool.
static func pool(game: Node) -> Array:
	var hired: Dictionary = game.facts.get("hires", {})
	var left: Array = _all().filter(func(c): return not hired.has(c.id))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(game.day / 7) * 7919 + 13
	var out := []
	while out.size() < 3 and not left.is_empty():
		var i := rng.randi() % left.size()
		out.append(left[i].id)
		left.remove_at(i)
	return out


static func asked(game: Node, id: String) -> Array:
	return game.facts.get("asked", {}).get(id, [])


static func _word(v: float) -> String:
	if v <= 2.5: return "weak"
	if v <= 4.5: return "so-so"
	if v <= 6.5: return "decent"
	if v <= 8.5: return "strong"
	return "elite"


## Fuzzy range in words: wide when you know little, narrow after questions.
static func _fuzzy(v: int, c: Dictionary, n_asked: int) -> String:
	var spread: float = maxf(0.0, float(c.noise) * 1.3 - n_asked * 0.9)
	var off: float = float(int(c.noise) % 2) * spread * 0.5 # some reports lean the wrong way
	var lo := _word(clampf(v - spread + off, 1, 10))
	var hi := _word(clampf(v + spread + off, 1, 10))
	return lo if lo == hi else "%s to %s" % [lo, hi]


## The report card: words, never numbers. Charm is easy to see; Ultimate stays hidden.
static func report(game: Node, id: String) -> String:
	var c := get_c(id)
	var n := asked(game, id).size()
	var lines := ["%s  ·  %s" % [c.name, c.type], "Skill: %s   ·   Nerve: %s   ·   Charm: %s" % [_fuzzy(c.skill, c, n), _fuzzy(c.nerve, c, n), _word(c.charm)]]
	if c.get("volatile", false) and n >= 1:
		lines.append("Temper: red flag")
	lines.append(("Signing money $%d  ·  Ultimate: ??? (you find out once he's yours)" if Crew.ABILITIES else "Signing money $%d") % int(c.fee))
	return "\n".join(lines)


static func ask(game: Node, id: String, prompt: String) -> String:
	var c := get_c(id)
	if not game.facts.has("asked"):
		game.facts.asked = {}
	var a: Array = game.facts.asked.get(id, [])
	if a.size() >= MAX_ASKS:
		return "%s checks the clock. \"We done?\"" % c.name.get_slice(" ", 0)
	if prompt in a:
		return "You already asked that."
	a.append(prompt)
	game.facts.asked[id] = a
	return "%s: \"%s\"" % [c.name.get_slice(" ", 0), c.a[prompt]]


static func hire(game: Node, id: String) -> String:
	var c := get_c(id)
	if game.facts.get("hires", {}).has(id):
		return "%s already works for you." % c.name
	if game.money < int(c.fee):
		return "You can't cover %s's signing money ($%s)." % [c.name, Retro.fmt(int(c.fee))]
	game._cash(-int(c.fee), "Signed " + c.name)
	if game.crew == null:
		game.crew = Crew.new()
	# charm makes loyalty; competence makes results
	Audio.hire_bell()
	game.crew.hire(id, float(c.skill), float(c.nerve), 40 + int(c.charm) * 4, c.ult)
	if not game.facts.has("hires"):
		game.facts.hires = {}
	game.facts.hires[id] = {"name": c.name, "suit": c.suit, "skin": c.skin, "secret": c.get("secret", ""), "day": game.day}
	var said: Array = asked(game, id)
	if not said.is_empty():
		game.remember("Hired %s. Told you: \"%s\"" % [c.name, c.a[said[-1]]])
	else:
		game.remember("Hired %s without asking much." % c.name)
	if not Crew.ABILITIES:
		return "%s is yours." % c.name
	return "%s is yours. Turns out: %s." % [c.name, Crew.ULTIMATES[c.ult].name if Crew.ULTIMATES.has(c.ult) else c.ult]


## First week on the job: what each new hire does at the hideout, by type. One line per morning.
const FIRST_WEEK := {
	"Safe Pro": ["%s was there before you, coffee made, keys counted.", "%s reorganized the stock by weight. Nobody asked.", "%s asked what time lunch is. Then took exactly that long."],
	"Lovable Screwup": ["%s locked himself out of the hideout. From the inside.", "%s brought donuts for everybody. Ate most of them on the way.", "%s gave the trailer a name. It's Linda now."],
	"Old Hand": ["%s fixed the door that sticks. Then told a story about 1962.", "%s showed the others how to tie a proper knot. For boxes. Probably.", "%s fell asleep in the chair. Woke up at the first footstep."],
	"Loose Cannon": ["%s got into a shouting match with the mailman.", "%s did push-ups on the roof. For an hour. Shirtless.", "%s asked when we're hitting somebody. Twice."],
	"Wildcard": ["%s was on the payphone outside for a long time. Very quiet.", "%s knew a guy at the market. Got us a discount nobody can explain.", "%s disappeared for three hours. Came back with sandwiches."],
	"Eager Kid": ["%s swept the whole place. Then swept it again.", "%s asked you eleven questions before ten a.m.", "%s wrote down everything you said in a little notebook."],
}

static func morning(game: Node) -> String:
	var out := []
	for id in game.facts.get("hires", {}):
		var h: Dictionary = game.facts.hires[id]
		var since: int = game.day - int(h.get("day", game.day))
		if since < 1 or since > 7 or game.crew == null or not game.crew.members.has(id) or not game.crew.members[id].alive:
			continue
		var ls: Array = FIRST_WEEK.get(get_c(id).get("type", ""), [])
		if not ls.is_empty():
			out.append(ls[(since + id.length()) % ls.size()] % h.name.get_slice(" ", 0))
	return "\n".join(out)


## For the apartment menu: one line about each person you hired.
static func roster(game: Node) -> Array:
	var out := []
	for id in game.facts.get("hires", {}):
		if game.crew == null or not game.crew.members.has(id):
			continue
		var m: Dictionary = game.crew.members[id]
		var c := get_c(id)
		var st := "dead" if not m.alive else ("hurt" if int(m.hurt_until_day) >= game.day else "around")
		out.append("%s (%s): %s" % [game.facts.hires[id].name, c.get("type", ""), st])
	return out
