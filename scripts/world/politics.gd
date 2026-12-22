class_name Politics
extends RefCounted
## Part 2 endgame sink: "Own City Hall". Back one of the two mayoral candidates (city_hall.gd elections) with a real
## campaign: four 14-day phases, a poll meter, a scandal meter and three choices per phase. Win and your patron owes you
## favors (zoning, police chief, pardons, audits on rivals, contracts); push him too hard and he flips on you.
## Why: cops, zoning, contracts and rival downfall all run through one office. Spec: research/skyscraper-and-campaign.md.
## Political money needs clean cash unless you set up a PAC (a shell). State: biz.fx.pol.

const NET_WORTH_GATE := 800000
const PAC_COST := 100000
const RETAINER_WEEK := 12000
const OWED_LIMIT := 6
const OWED_LIMIT_PAID := 10
const PHASES := ["Groundwork", "Money", "Attack", "Get out the vote"]
## id, name, cost, poll gain for you, poll loss for rival, scandal gain, backfire chance (poll -5 and scandal +10), blurb
const ACTIONS := [
	[["wards", "Win over the ward bosses", 120000, 6, 0, 0, 0.0, "Ward bosses deliver the neighborhoods."], ["ads", "Radio and billboard ads", 60000, 3, 0, 0, 0.0, "Steady, boring, works."], ["research", "Opposition research", 40000, 0, 3, 0, 0.3, "Dig through the rival's trash."]],
	[["blitz", "TV ad blitz", 250000, 8, 0, 0, 0.0, "Your candidate's face everywhere."], ["rally", "Big rally with a band", 150000, 5, 0, 0, 0.0, "Uncle Frankie hands out cannoli."], ["press", "Pay a friendly columnist", 100000, 4, 0, 5, 0.0, "Good coverage, bad paper trail."]],
	[["dirt", "Leak the rival's dirt", 40000, 0, 10, 0, 0.3, "If it fails, it lands on you."], ["push", "Push poll", 80000, 0, 6, 6, 0.0, "\"Would you still support a man who kicks puppies?\""], ["union", "Union endorsement", 200000, 7, 0, 0, 0.0, "The locals turn out."]],
	[["gotv", "Get-out-the-vote vans", 180000, 6, 0, 0, 0.0, "Rides to the polls, with a sandwich."], ["buy", "Buy votes", 120000, 10, 0, 15, 0.0, "Illegal. Leaves a witness."], ["transport", "Free rides, election day", 60000, 3, 0, 0, 0.0, "Taxi vouchers. Perfectly legal."]],
]
const FAVORS := {
	"zoning": {"name": "Rush the tower permit", "owed": 1, "blurb": "The Santoro Tower's permits cost nothing."},
	"chief": {"name": "Appoint your police chief", "owed": 2, "blurb": "Heat falls 2 extra a day while he's in."},
	"pardon": {"name": "Dismiss every open court case", "owed": 2, "blurb": "A judge reads the file, sighs, and signs."},
	"audit": {"name": "Order audits on the strongest rival", "owed": 1, "blurb": "The city audits their fronts. Their strength falls."},
	"contract": {"name": "Steer a city contract your way", "owed": 1, "blurb": "$20,000-$120,000, once every two weeks."},
}


static func pol(b: Dictionary) -> Dictionary:
	var s := Fronts.st(b)
	if not s.has("pol"):
		s.pol = {"active": false, "patron": -1, "polls": [50.0, 50.0], "scandal": 0.0, "pac": false, "done": {}, "spent": 0, "owed": 0,
			"office": false, "name": "", "retainer": false, "chief": false, "contract_day": -99, "wins": 0, "losses": 0}
	return s.pol


static func offered(b: Dictionary, game: Node) -> bool:
	return bool(pol(b).active) or bool(pol(b).office) or Tower.net_worth(b, game) >= NET_WORTH_GATE


static func phase(game: Node) -> int:
	var d: int = CityHall.days_to_election(game)
	return 0 if d > 42 else (1 if d > 28 else (2 if d > 14 else 3))


static func _cands(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> Array:
	CityHall._ensure(b, game, rng)
	return Fronts.st(b).election.cands


static func _can_spend(b: Dictionary, game: Node, cost: int) -> String:
	var p := pol(b)
	var avail: int = game.money if bool(p.pac) else Tower.clean_cash(b, game)
	if avail < cost:
		if game.money >= cost:
			return "That's dirty money. Campaign finance won't take it. Set up a PAC (a shell) or wash it first."
		return "That costs $%s." % Retro.fmt(cost)
	return ""


static func setup_pac(b: Dictionary, game: Node) -> String:
	var p := pol(b)
	if bool(p.pac):
		return "You already have \"Citizens for Safer Streets\"."
	if game.money < PAC_COST:
		return "A PAC costs $%s in lawyers and a very nice logo." % Retro.fmt(PAC_COST)
	game._cash(-PAC_COST, "PAC: Citizens for Safer Streets")
	p.pac = true
	Fronts.add_scrutiny(b, 4.0)
	return "\"Citizens for Safer Streets\" is born. It can take any money and spend it on politics. The paper trail is something to worry about later."


static func start(b: Dictionary, game: Node, ci: int, rng: RandomNumberGenerator) -> String:
	var p := pol(b)
	if bool(p.active):
		return "You're already running a campaign."
	if not offered(b, game):
		return "Not yet: you need $%s net worth." % Retro.fmt(NET_WORTH_GATE)
	var cands := _cands(b, game, rng)
	p.active = true
	p.patron = ci
	p.polls = [50.0, 50.0]
	p.scandal = 0.0
	p.done = {}
	p.spent = 0
	p.name = cands[ci].name
	game.remember("Backed %s for mayor." % cands[ci].name)
	return "%s: \"%s\" You're his patron now. Four phases to the election." % [cands[ci].name, cands[ci].line]


static func actions(game: Node) -> Array:
	return ACTIONS[phase(game)]


static func did(b: Dictionary, game: Node, id: String) -> bool:
	return bool(pol(b).done.get("%d:%s:%d" % [phase(game), id, int(Fronts.st(b).election.get("day", 0))], false))


static func act(b: Dictionary, game: Node, id: String, rng: RandomNumberGenerator) -> String:
	var p := pol(b)
	if not bool(p.active):
		return "Back a candidate first."
	for a in actions(game):
		if a[0] != id:
			continue
		if did(b, game, id):
			return "Already done this phase."
		var err := _can_spend(b, game, int(a[2]))
		if err != "":
			return err
		game._cash(-int(a[2]), "Campaign: " + a[1])
		p.done["%d:%s:%d" % [phase(game), id, int(Fronts.st(b).election.get("day", 0))]] = true
		p.spent = int(p.spent) + int(a[2])
		var me: int = int(p.patron)
		var polls: Array = p.polls
		var msg := ""
		if rng.randf() < float(a[6]):
			polls[me] = maxf(0.0, float(polls[me]) - 5.0)
			p.scandal = float(p.scandal) + 10.0
			msg = "BACKFIRE: %s It leaks. Your man's poll -5, scandal +10." % a[1]
		else:
			polls[me] = minf(100.0, float(polls[me]) + float(a[3]))
			polls[1 - me] = maxf(0.0, float(polls[1 - me]) - float(a[4]))
			p.scandal = float(p.scandal) + float(a[5])
			msg = "%s. %s (Your man %+d, rival %+d)" % [a[1], a[7], int(a[3]), -int(a[4])]
			if id == "buy":
				game.remember("Paid for votes in the mayoral race.")
		p.polls = polls
		return msg
	return ""


## Used by CityHall.end_day on election day. Returns the winning index, or -1 when you're not running anyone.
static func winner(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> int:
	var p := pol(b)
	if not bool(p.active):
		return -1
	var me: int = int(p.patron)
	var mine: float = float(p.polls[me]) + rng.randf_range(-8.0, 8.0)
	if float(p.scandal) > 60.0:
		mine -= 10.0
	var theirs: float = float(p.polls[1 - me])
	return me if mine >= theirs else 1 - me


## After CityHall sets the new mayor: pay the favors, or the grudge.
static func resolve(b: Dictionary, game: Node, win: int) -> String:
	var p := pol(b)
	if not bool(p.active):
		return ""
	var me: int = int(p.patron)
	var out := ""
	p.active = false
	p.done = {}
	if float(p.scandal) > 80.0:
		out += " " + Legal.open_case(b, game, "election fraud", 3)
	if win == me:
		p.office = true
		p.owed = 0
		p.wins = int(p.wins) + 1
		out = "YOUR CANDIDATE WINS. %s is mayor and he knows who paid for it. Favors are open (Politics tab).%s" % [p.name, out]
		game.press("price", "%s Sweeps the Mayor's Race" % p.name)
	else:
		p.office = false
		p.losses = int(p.losses) + 1
		Fronts.st(b).hostile = game.day + 28
		out = "YOUR CANDIDATE LOSES. $%s spent, and the new mayor remembers who backed the other man. His cops lean on you for four weeks.%s" % [Retro.fmt(int(p.spent)), out]
	p.chief = false
	return out


static func favor(b: Dictionary, game: Node, id: String, rng: RandomNumberGenerator) -> String:
	var p := pol(b)
	if not bool(p.office):
		return "You need a mayor who owes you."
	var f: Dictionary = FAVORS[id]
	var msg := ""
	match id:
		"zoning":
			Tower.tw(b).free_permit = true
			msg = "A phone call, a signature, a stamp. The tower permit will cost nothing."
		"chief":
			if bool(p.chief):
				return "You already have your man as chief."
			p.chief = true
			msg = "The new chief of police went to school with Uncle Frankie. Heat will cool faster."
		"pardon":
			var n: int = Fronts.st(b).cases.size()
			if n == 0:
				return "You have no open cases."
			Fronts.st(b).cases = []
			msg = "%d case%s quietly dismissed. The prosecutor takes up golf." % [n, "" if n == 1 else "s"]
		"audit":
			var best := ""
			for g in Sabotage.rivals(game):
				if best == "" or Sabotage.strength(b, g) > Sabotage.strength(b, best):
					best = g
			if best == "":
				return "No rival to audit."
			Fronts.st(b).strength[best] = maxf(0.0, Sabotage.strength(b, best) - 25.0)
			msg = "City inspectors descend on %s. Their strength falls." % game.FACTIONS[best].name
		"contract":
			if game.day - int(p.contract_day) < 14:
				return "The last contract hasn't cleared yet."
			var amt := rng.randi_range(20, 120) * 1000
			p.contract_day = game.day
			game._cash(amt, "City contract")
			msg = "A paving contract lands on your desk, with a paving company that happens to be yours. +$%s." % Retro.fmt(amt)
	p.owed = int(p.owed) + int(f.owed)
	var limit := OWED_LIMIT_PAID if bool(p.retainer) else OWED_LIMIT
	if int(p.owed) > limit:
		p.office = false
		p.owed = 0
		Fronts.st(b).hostile = game.day + 28
		msg += " But %s has had enough. He's flipped: reformer speeches, a crackdown, and cops at your door for four weeks." % p.name
	return msg


static func toggle_retainer(b: Dictionary) -> String:
	var p := pol(b)
	p.retainer = not bool(p.retainer)
	return "Patronage retainer: %s. ($%s a week; keeps him pliant and raises how much he'll tolerate.)" % ["ON" if p.retainer else "OFF", Retro.fmt(RETAINER_WEEK)]


static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var p := pol(b)
	if bool(p.office) and bool(p.chief):
		b.heat = maxf(0.0, float(b.heat) - 2.0)
	return ""


static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var p := pol(b)
	var out := ""
	if bool(p.active):
		var polls: Array = p.polls
		var me: int = int(p.patron)
		polls[1 - me] = minf(100.0, float(polls[1 - me]) + rng.randf_range(0.0, 3.5)) # the other side campaigns too
		polls[me] = clampf(float(polls[me]) + rng.randf_range(-1.5, 1.5), 0.0, 100.0)
		p.polls = polls
		if float(p.scandal) > 40.0 and rng.randf() < 0.3:
			polls[me] = maxf(0.0, float(polls[me]) - 6.0)
			p.scandal = float(p.scandal) - 10.0
			out += "\nSCANDAL: a reporter runs a story on your candidate's campaign money. Poll -6."
		out += "\nCampaign: %s %d%% to %d%%." % [p.name, roundi(float(polls[me])), roundi(float(polls[1 - me]))]
	if bool(p.office):
		if bool(p.retainer):
			if game.money >= RETAINER_WEEK:
				game._cash(-RETAINER_WEEK, "Patronage retainer")
				p.owed = maxi(0, int(p.owed) - 2)
			else:
				p.retainer = false
				out += "\nYou couldn't pay the mayor's retainer. He noticed."
		else:
			p.owed = maxi(0, int(p.owed) - 1)
	return out
