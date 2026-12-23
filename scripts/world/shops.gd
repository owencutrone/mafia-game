class_name Shops
extends RefCounted
## Places to spend money, GTA-style: clothes, haircuts, ink, guns and armor, furniture, gifts.
## Pure rules, no drawing. State lives in Game.facts.shop (JSON-safe):
##   owned [item ids], outfit "hex", hair style, face style, tattoos [ids], gun_sight, vest, furniture [ids].
## Each store is a walkable room (Interiors.ROOMS, "shop" key) with a counter; press E at the counter
## to open ShopPanel (scripts/ui/shop_panel.gd), which lists rows from rows(store) and calls buy().
## row = {id, name, desc, price, state: "buy" | "owned" | "wear"}

const STORES := {
	"deli": {"name": "Mulberry Deli", "blurb": "Sandwiches, cigars and wine. Good gifts for the right people.", "items": [
		{"id": "sub", "name": "Meatball sub", "price": 60, "desc": "Lunch. Eaten standing up, like God intended."},
		{"id": "cannoli", "name": "Box of cannoli", "price": 140, "desc": "A small gift for your boss. Does wonders once a day.", "gift": 2},
		{"id": "wine", "name": "Bottle of red", "price": 300, "desc": "From a cousin's vineyard. Bosses notice a good bottle.", "gift": 4},
		{"id": "cigars", "name": "Box of cigars", "price": 450, "desc": "The kind with a band on them. Gets you a smile.", "gift": 5}]},
	"tailor": {"name": "Bellini & Sons Tailors", "blurb": "A man is judged by his lapels.", "items": [
		{"id": "suit_charcoal", "name": "Charcoal suit", "price": 900, "desc": "Quiet and sharp.", "color": "3a3d44"},
		{"id": "suit_navy", "name": "Midnight blue suit", "price": 1300, "desc": "Looks black until the sun hits it.", "color": "1d2f5a"},
		{"id": "suit_cream", "name": "Cream linen suit", "price": 1500, "desc": "For men with nothing to hide, or lots of money.", "color": "d9cfae"},
		{"id": "suit_burgundy", "name": "Burgundy blazer", "price": 1700, "desc": "Loud. People remember you.", "color": "6a1f2e", "respect": 1},
		{"id": "suit_black", "name": "Black three-piece", "price": 4000, "desc": "The one they bury you in. Eventually.", "color": "121216", "respect": 3}]},
	"barber": {"name": "Jackson's Barbershop", "blurb": "Walter Jackson's chair. Every cut comes with an opinion.", "items": [
		{"id": "hair_short", "name": "Short back and sides", "price": 50, "desc": "Neat.", "hair": "short"},
		{"id": "hair_slick", "name": "Slick back", "price": 100, "desc": "Pomade. Lots of it.", "hair": "slick"},
		{"id": "hair_side", "name": "Side part", "price": 80, "desc": "Accountant chic.", "hair": "side"},
		{"id": "hair_messy", "name": "Messy", "price": 60, "desc": "Walter does it with a sigh.", "hair": "messy"},
		{"id": "hair_bald", "name": "Shave it all", "price": 80, "desc": "Commitment.", "hair": "bald"},
		{"id": "face_none", "name": "Clean shave", "price": 40, "desc": "Hot towel included.", "face": "none"},
		{"id": "face_stache", "name": "Moustache trim", "price": 60, "desc": "A classic.", "face": "stache"},
		{"id": "face_goatee", "name": "Goatee", "price": 60, "desc": "Walter nods slowly.", "face": "goatee"},
		{"id": "face_beard", "name": "Full beard", "price": 80, "desc": "You look like someone's uncle.", "face": "beard"}]},
	"tattoo": {"name": "Ink & Anchor Tattoo", "blurb": "Sailors, soldiers and the occasional made man.", "items": [
		{"id": "tat_anchor", "name": "Anchor, left forearm", "price": 600, "desc": "Harbor pride.", "respect": 1},
		{"id": "tat_rose", "name": "Rose and dagger", "price": 900, "desc": "Old school.", "respect": 1},
		{"id": "tat_mom", "name": "'MOM' in a heart", "price": 400, "desc": "Grandma will cry. In a good way.", "respect": 0},
		{"id": "tat_skull", "name": "Skull with a cigar", "price": 1400, "desc": "Makes the new guys nervous.", "respect": 2},
		{"id": "tat_sleeve", "name": "Full sleeve", "price": 3200, "desc": "Three sessions. Many questions from your mother.", "respect": 3}]},
	"arms": {"name": "Harbor Arms", "blurb": "No questions. Receipt optional.", "arms_stock": "gunshop", "items": [
		{"id": "tidy", "name": "Tidy .38", "price": 2200, "desc": "A real pistol. Pulls true, rarely jams. Sarge would nod.", "kind": "sidearm"},
		{"id": "sights", "name": "Tuned sights", "price": 1600, "desc": "Your shots in a firefight land twice as true.", "kind": "sights"},
		{"id": "vest", "name": "Kevlar vest", "price": 2500, "desc": "Soaks up one bullet in a heist. Heavy. Worth it.", "kind": "vest"},
		{"id": "pistol", "name": "Pistol", "price": 1200, "desc": "Goes in your inventory (I). Keep it on you, in the trunk, or hand it to a crewman.", "gun": "pistol"},
		{"id": "revolver", "name": "Revolver", "price": 2200, "desc": "Six shots, no jams.", "gun": "revolver"},
		{"id": "shotgun", "name": "Shotgun", "price": 3800, "desc": "Bulky. Crewmen love it.", "gun": "shotgun"},
		{"id": "spare_vest", "name": "Spare Kevlar vest", "price": 2500, "desc": "For a crewman. Yours is separate.", "gun": "vest"},
		{"id": "medkit", "name": "Medkit", "price": 400, "desc": "Press M in a fight or a heist: 2 HP back in a fight, 1 in a heist. Takes a pocket slot. Buy a few.", "gun": "medkit"},
		{"id": "engraved", "name": "Engraved pistol", "price": 3000, "desc": "Pearl grip. Doesn't shoot better. Looks incredible.", "respect": 2}]},
	"pawn": {"name": "Lucky Strike Pawn", "blurb": "Bats, knives, cheap iron. Stock changes. Nobody asks.", "arms_stock": "pawn", "items": []},
	"blackmarket": {"name": "Dockside Dealer", "blurb": "Anything, at a markup. Silenced, automatic, no paper.", "arms_stock": "black", "items": [
		{"id": "scope", "name": "Rifle scope", "price": 4200, "desc": "Your shots in a street fight fly 30% farther and 30% truer.", "kind": "scope"},
		{"id": "ext_mag", "name": "Extended magazine", "price": 1800, "desc": "Half again as many rounds before you reload.", "kind": "ext_mag"},
		{"id": "suppressor", "name": "Suppressor", "price": 3500, "desc": "Quiet shots. Nobody on the phone calling for friends.", "kind": "suppressor"}]},
	"armory": {"name": "Fort Weller Surplus Armory", "blurb": "Heavy gear. Capos and up, or a big favour.", "arms_stock": "armory", "items": [
		{"id": "ext_mag", "name": "Extended magazine", "price": 1800, "desc": "Half again as many rounds before you reload.", "kind": "ext_mag"},
		{"id": "scope", "name": "Rifle scope", "price": 4200, "desc": "Your shots in a street fight fly 30% farther and 30% truer.", "kind": "scope"},]},
	"furniture": {"name": "Marconi Hi-Fi & Furniture", "blurb": "Make the apartment feel like yours. Delivered to your door.", "items": [
		{"id": "f_tv", "name": "Color television", "price": 1400, "desc": "Wood-grain cabinet. Two channels, both snow."},
		{"id": "f_record", "name": "Record player", "price": 900, "desc": "Sinatra, mostly."},
		{"id": "f_chair", "name": "Leather armchair", "price": 700, "desc": "For thinking about what you did."},
		{"id": "f_plant", "name": "Rubber plant", "price": 250, "desc": "Grandma says it will die. It will not."}]},
}

## Apartment furniture slots: item id -> [furniture kind, Rect2i]. Positions fit the small apartment room.
const APT_PIECES := {
	"f_tv": ["tv", Rect2i(7, 1, 1, 1)], "f_record": ["jukebox", Rect2i(4, 1, 1, 1)],
	"f_chair": ["couch", Rect2i(1, 4, 1, 1)], "f_plant": ["plant", Rect2i(9, 5, 1, 1)],
}
const BOSS_OF := {"romano": "sal", "kim": "dooho", "hernandez": "gabriel"}
const SIGHT_SPREAD := 0.5


static func state(game: Node) -> Dictionary:
	if not game.facts.has("shop"):
		game.facts.shop = {"owned": [], "outfit": "", "hair": "", "face": "", "tattoos": [], "gifted": -1}
	return game.facts.shop


## A store's own items plus whatever Arms says its shelf (STORES[x].arms_stock: gunshop, pawn, black, armory) holds.
## A new gun shop on the map only needs {"name", "blurb", "items": [], "arms_stock": "black"} plus a room.
static func items_of(store: String) -> Array:
	var out: Array = STORES[store].items.duplicate()
	var stock: String = str(STORES[store].get("arms_stock", ""))
	if stock == "":
		return out
	var have: Array = []
	for it in out:
		have.append(str(it.id))
		have.append(str(it.get("gun", "")))
		have.append(str(Arms.ALIAS.get(str(it.get("gun", "")), "")))
	for id in Arms.stock(stock):
		if id in have or not Inventory.ITEMS.has(id):
			continue
		var nm: String = str((Arms.WEAPONS[id] if Arms.WEAPONS.has(id) else Arms.ARMOR[id]).name)
		out.append({"id": id, "name": nm, "price": Arms.price(id, stock), "desc": Inventory.ITEMS[id].desc, "gun": id})
	return out


static func item(store: String, id: String) -> Dictionary:
	for it in items_of(store):
		if it.id == id:
			return it
	return {}


## What the panel shows for a store right now.
static func rows(game: Node, store: String) -> Array:
	var st: Dictionary = state(game)
	var out: Array = []
	for it in items_of(store):
		var r: Dictionary = {"id": it.id, "name": it.name, "desc": it.desc, "price": it.price, "state": "buy"}
		var owned: bool = it.id in st.owned
		if it.has("color") and owned:
			r.state = "worn" if st.outfit == it.color else "wear"
		elif (it.has("hair") or it.has("face")) or it.has("gift") or it.id == "sub" or it.has("gun"):
			r.state = "buy" # haircuts and gifts can be bought again
		elif owned:
			r.state = "owned"
		out.append(r)
	return out


static func buy(game: Node, store: String, id: String) -> String:
	var it: Dictionary = item(store, id)
	if it.is_empty():
		return ""
	if store == "arms" and not GunRange.has_gun(game):
		return "The clerk squints. \"You ever even held one, kid? Go see Frankie. Sarge's range. Then come back.\""
	if store == "armory" and game.rank_index() < 2:
		return "The quartermaster looks past you. \"Capos only. Come back with some rank.\""
	var st: Dictionary = state(game)
	if it.has("color") and id in st.owned: # already own it: wear it again for free
		st.outfit = it.color
		game.changed.emit()
		return "You change into the %s." % str(it.name).to_lower()
	if game.money < int(it.price):
		return "$%s. You are short. The clerk looks at your shoes, then away." % Retro.fmt(int(it.price))
	if it.has("gift") and int(st.get("gifted", -1)) == game.day:
		return "You already brought the boss something today. Don't be that guy."
	if it.has("gun") and Inventory.used(game, "carry") + int(Inventory.ITEMS[it.gun].size) > Inventory.CARRY_CAP \
			and Inventory.used(game, "stash") + int(Inventory.ITEMS[it.gun].size) > Inventory.STASH_CAP:
		return "No room on you or in the stash. Make space first."
	var boss: String = BOSS_OF.get(game.gang, "sal")
	game._cash(-int(it.price), "%s: %s" % [STORES[store].name, it.name])
	var msg := "Bought: %s." % str(it.name).to_lower()
	if it.has("gun"):
		Inventory.add(game, str(it.gun))
	if it.has("gift"):
		st.gifted = game.day
		if game.people.has(boss):
			game._rel(boss, int(it.gift))
			msg = "%s likes the %s. (+%d with %s)" % [game.person_name(boss).get_slice(" ", 0), str(it.name).to_lower(), int(it.gift), game.person_name(boss).get_slice(" ", 0)]
	elif id == "sub":
		msg = "You eat the sub on the sidewalk. Sauce on the tie. Worth it."
	elif it.has("hair"):
		st.hair = it.hair
		msg = "Walter turns the chair around. \"%s.\" You look like a new man." % str(it.name)
	elif it.has("face"):
		st.face = it.face
		msg = "Hot towel, sharp razor. Done."
	else:
		if not id in st.owned:
			st.owned.append(id)
		if it.has("color"):
			st.outfit = it.color
			msg = "The tailor pins the hem, steps back, nods. You walk out wearing the %s." % str(it.name).to_lower()
		elif store == "tattoo":
			st.tattoos.append(id)
			msg = "It hurts exactly as much as you expected. %s." % str(it.name)
		elif APT_PIECES.has(id):
			msg = "Two guys carry the %s up to your apartment." % str(it.name).to_lower().replace("color ", "")
		if int(it.get("respect", 0)) > 0:
			game.respect += int(it.respect)
			msg += " (+%d respect)" % int(it.respect)
	game.remember("Spent $%s at %s." % [Retro.fmt(int(it.price)), STORES[store].name])
	game.changed.emit()
	return msg


## Look overrides for the player sprite (PixelPerson.look_for("player")).
static func player_look(game: Node, look: Dictionary) -> Dictionary:
	var st: Dictionary = game.facts.get("shop", {})
	if str(st.get("outfit", "")) != "":
		look.suit = Color(str(st.outfit))
	if str(st.get("hair", "")) != "":
		look.style = st.hair
		look.long = false
		look.hair = look.skin if st.hair == "bald" else Color("2a1d14")
	if str(st.get("face", "")) != "":
		look.face = st.face
		look.facec = Color("2a1d14")
	return look


## Heist hooks: starting hit points (a vest soaks one hit) and the aim spread multiplier.
static func heist_hp(game: Node) -> int:
	return (4 if "vest" in game.facts.get("shop", {}).get("owned", []) else 3) + Lifestyle.hp_bonus(game)


static func aim_spread(game: Node) -> float:
	var base: float = GunRange.looseness(game) # the Hand-Me-Down is loose until you buy a real pistol
	return base * Perks.spread_mult(game) * (SIGHT_SPREAD if "sights" in game.facts.get("shop", {}).get("owned", []) else 1.0)


## Furniture you bought, as extra room furniture for the apartment.
static func apartment_extras(game: Node) -> Array:
	var out: Array = []
	for id in game.facts.get("shop", {}).get("owned", []):
		if APT_PIECES.has(id):
			out.append([APT_PIECES[id][1], APT_PIECES[id][0]])
	return out
