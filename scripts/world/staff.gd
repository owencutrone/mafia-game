class_name Staff
extends RefCounted
## Staff and regulars at your fronts. Staff (manager, bookkeeper, lookout) cost wages, have a mood and
## give a real effect. Regulars show up after a front has been open a while; each has a quirk and a perk.
## Data on each front dict: staff [{role, name, mood}], regs [{i, loy}], chat_day.

const ROLES := {
	"manager": {"name": "Manager", "wage": 900, "blurb": "Runs the floor: honest income +15%."},
	"bookkeeper": {"name": "Bookkeeper", "wage": 700, "blurb": "Keeps two sets of books: scrutiny -0.4 a day."},
	"lookout": {"name": "Lookout", "wage": 500, "blurb": "Watches the street: heat -0.6 a day."},
}
const NAMES := ["Dolores", "Big Stan", "Little Stan", "Marisol", "Gus", "Hettie", "Nunzio", "Bao", "Ferdie", "Yolanda", "Cheryl", "Mr. Okonkwo", "Lenore", "Teddy", "Ruth"]
const QUIT_MOOD := 20
## Two regulars per front type: name, quirk line, perk (gift = weekly cash, alibi = better in court, gossip = warns and cools scrutiny).
const REGULARS := {
	"vending": [["Marvin the route inspector", "He counts the change twice and tips his hat.", "gossip", 0], ["Dottie from the bus depot", "She leaves a thank-you note in every machine.", "gift", 300]],
	"laundromat": [["Mrs. Kowalczyk", "She's been doing the same load since 1962 and knows everyone's business.", "gossip", 0], ["Sparky, the retired fireman", "Sits by the dryers and tells fire stories nobody asked for.", "alibi", 0]],
	"carwash": [["Officer Duffy, off duty", "Gets the same wash every Friday. Never asks about the back room.", "gossip", 0], ["Tomasz the taxi driver", "Pays in cash, tips in conspiracy theories.", "gift", 400]],
	"pizzeria": [["Father Benedetto", "Blesses the oven. Eats three slices. Prays for you.", "alibi", 0], ["Little Mikey, age 9", "Eats free every day and promises he'll never talk.", "gift", 500]],
	"funeral": [["Widow Calloway", "Comes to every service, sits in the back, brings casseroles.", "alibi", 0], ["Old Mr. Pruitt, pre-paying", "Has been planning his funeral for eleven years.", "gift", 300]],
	"nightclub": [["Candy the singer", "Does the 11 o'clock set and knows every secret in the room.", "gossip", 0], ["Judge's brother-in-law, Sid", "Keeps a standing table and a tab nobody checks.", "gift", 500]],
	"freight": [["Capt. Ostrander of the Mary Ann", "A sea captain who has never once looked in a crate.", "gossip", 0], ["Miss Lindqvist, customs clerk", "Takes long lunches. Always at your restaurant.", "gift", 600]],
}
const FIRST_REG_DAYS := 7
const SECOND_REG_DAYS := 21


static func list(f: Dictionary) -> Array:
	if not f.has("staff"):
		f.staff = []
	return f.staff


static func has_role(f: Dictionary, role: String) -> bool:
	for s in list(f):
		if s.role == role and float(s.mood) >= QUIT_MOOD:
			return true
	return false


static func hire(b: Dictionary, game: Node, fid: String, role: String, rng: RandomNumberGenerator) -> String:
	var f: Dictionary = Fronts.st(b).fronts[fid]
	if has_role(f, role):
		return "You already have a %s here." % ROLES[role].name.to_lower()
	var wage := Fronts.px(b, int(ROLES[role].wage))
	if game.money < wage:
		return "The first week's wage is $%s." % Retro.fmt(int(wage))
	var used: Array = list(f).map(func(s): return s.name)
	var pool: Array = NAMES.filter(func(n): return not n in used)
	var nm: String = pool[rng.randi() % pool.size()]
	list(f).append({"role": role, "name": nm, "mood": 70.0})
	return "%s starts as %s at %s. $%s a week. %s" % [nm, ROLES[role].name.to_lower(), f.name, Retro.fmt(int(wage)), ROLES[role].blurb]


static func fire(b: Dictionary, fid: String, role: String) -> String:
	var f: Dictionary = Fronts.st(b).fronts[fid]
	for i in list(f).size():
		if f.staff[i].role == role:
			var nm: String = f.staff[i].name
			f.staff.remove_at(i)
			Audio.fire_thud()
			return "%s is let go. He says he'll tell no one. His face says he'll tell someone." % nm
	return ""


static func chat(b: Dictionary, game: Node, fid: String, role: String) -> String:
	var f: Dictionary = Fronts.st(b).fronts[fid]
	if int(f.get("chat_day", -1)) == game.day:
		return "You've already made the rounds here today."
	for s in list(f):
		if s.role == role:
			f.chat_day = game.day
			s.mood = minf(100.0, float(s.mood) + 15.0)
			return "You ask %s how his mother is. He is almost moved to tears. (Mood %d)" % [s.name, roundi(float(s.mood))]
	return ""


static func mood_word(m: float) -> String:
	return "Ready to quit" if m < 25 else ("Grumbling" if m < 50 else ("Fine" if m < 80 else "Devoted"))


static func inc_bonus(f: Dictionary) -> float:
	return 0.15 if has_role(f, "manager") else 0.0


static func scr_cut(f: Dictionary) -> float:
	return 0.4 if has_role(f, "bookkeeper") else 0.0


static func heat_cut(f: Dictionary) -> float:
	return 0.6 if has_role(f, "lookout") else 0.0


static func regulars(f: Dictionary) -> Array:
	if not f.has("regs"):
		f.regs = []
	return f.regs


static func alibi(b: Dictionary) -> float:
	var n := 0.0
	for f in Fronts.st(b).fronts.values():
		for r in regulars(f):
			if REGULARS[f.kind][int(r.i)][2] == "alibi":
				n += 0.05
	return minf(0.1, n)


static func chat_regular(b: Dictionary, game: Node, fid: String, i: int) -> String:
	var f: Dictionary = Fronts.st(b).fronts[fid]
	var r: Dictionary = regulars(f)[i]
	var d: Array = REGULARS[f.kind][int(r.i)]
	if int(r.get("chat_day", -1)) > game.day - 7:
		return "%s was just here. Give them a week." % d[0]
	r.chat_day = game.day
	r.loy = mini(4, int(r.loy) + 1)
	for dd in Business.MARKETS:
		b.rep[dd] = minf(100.0, float(b.rep[dd]) + 0.5)
	return "You chat with %s. %s (Loyalty %d/4)" % [d[0], d[1], int(r.loy)]


## Daily: staff effects, mood, quitting, new regulars, gossip.
static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := Fronts.st(b)
	var out: Array = []
	for fid in s.fronts:
		var f: Dictionary = s.fronts[fid]
		if not f.has("kind"):
			f.kind = fid
		b.heat = maxf(0.0, float(b.heat) - heat_cut(f))
		s.scr = maxf(0.0, float(s.scr) - scr_cut(f))
		for i in range(list(f).size() - 1, -1, -1):
			var st: Dictionary = f.staff[i]
			st.mood = clampf(float(st.mood) - 0.4, 0.0, 100.0)
			if float(st.mood) < QUIT_MOOD and rng.randf() < 0.25:
				var took := mini(game.money, Fronts.px(b, 1500))
				game._cash(-took, "%s skimmed the till" % st.name)
				out.append("%s quit %s and left with $%s from the till. Nobody paid him enough, or listened." % [st.name, f.name, Retro.fmt(int(took))])
				f.staff.remove_at(i)
		var age: int = game.day - int(f.get("bought", game.day))
		var want := 0
		if age >= FIRST_REG_DAYS:
			want = 1
		if age >= SECOND_REG_DAYS:
			want = 2
		while regulars(f).size() < want:
			var idx: int = regulars(f).size()
			f.regs.append({"i": idx, "loy": 0})
			out.append("A regular has turned up at %s: %s. %s" % [f.name, REGULARS[f.kind][idx][0], REGULARS[f.kind][idx][1]])
		for r in regulars(f):
			var d: Array = REGULARS[f.kind][int(r.i)]
			if d[2] == "gossip" and float(s.scr) >= 55.0 and rng.randf() < 0.15:
				s.scr = maxf(0.0, float(s.scr) - 3.0)
				out.append("%s whispers at %s: the revenue office has been asking around. A word in the right ear cools things. (Scrutiny -3)" % [d[0], f.name])
	return "\n".join(out)


static func week_lines(b: Dictionary) -> Array:
	var out: Array = []
	for f in Fronts.st(b).fronts.values():
		for st in list(f):
			out.append(["Staff: %s (%s)" % [st.name, ROLES[st.role].name.to_lower()], Fronts.px(b, int(ROLES[st.role].wage))])
	return out


static func week(b: Dictionary, game: Node, paid: bool) -> String:
	var out := ""
	for f in Fronts.st(b).fronts.values():
		for st in list(f):
			st.mood = clampf(float(st.mood) + (4.0 if paid else -22.0), 0.0, 100.0)
		for r in regulars(f):
			var d: Array = REGULARS[f.kind][int(r.i)]
			if d[2] == "gift" and Fronts.open(b, f.kind, game):
				var amt := Fronts.px(b, int(d[3]) * (1 + int(r.loy)))
				game._cash(amt, "Tip from " + d[0])
				out += "\n%s left a $%s tip at %s." % [d[0], Retro.fmt(int(amt)), f.name]
	return out
