class_name Arms
extends RefCounted
## One home for every weapon, armor tier and enemy type. Numbers only, no scene or Game needed (safe in headless -s tests).
## Design tables and the reasoning: design/weapons-armor.md. Other code reads through weapon()/armor()/enemy() and never
## assumes a field exists without a default, so numbers here can change freely.
##
## HP units: the player has 3 HP, an ordinary enemy 2. A chest hit does `dmg`, a head hit x2, a limb x0.5 (GunRange.damage).
## dmg: HP per bullet/pellet to the chest. rate: shots a second (hold-to-fire for auto). range: px (arena scale, 32 px a tile).
## pen: armor penetration 0-4, compare with armor rating. noise: 0 whisper, 1 quiet, 2 loud, 3 deafening (alerts, heat).
## price: dollars (base scale), multiplied by PRICE_SCALE so the money-scale can be retuned in one place.
const PRICE_SCALE := 10.0 ## money-scale.md: modern dollars are the old table x10

const WEAPONS := {
	# melee
	"fists": {"name": "Fists", "class": "melee", "dmg": 0.5, "rate": 2.2, "range": 34.0, "pen": 0, "noise": 0, "price": 0, "size": 0, "sold": []},
	"knuckles": {"name": "Brass knuckles", "class": "melee", "dmg": 0.8, "rate": 2.0, "range": 34.0, "pen": 0, "noise": 0, "price": 25, "size": 1, "sold": ["pawn", "black"]},
	"knife": {"name": "Switchblade", "class": "melee", "dmg": 1.0, "rate": 2.0, "range": 38.0, "pen": 1, "noise": 0, "price": 40, "size": 1, "sold": ["pawn", "black"]},
	"bat": {"name": "Baseball bat", "class": "melee", "dmg": 1.3, "rate": 1.1, "range": 46.0, "pen": 0, "noise": 1, "price": 35, "size": 2, "sold": ["pawn"]},
	"crowbar": {"name": "Crowbar", "class": "melee", "dmg": 1.2, "rate": 1.3, "range": 44.0, "pen": 1, "noise": 1, "price": 30, "size": 2, "sold": ["pawn"]},
	# pistols and revolvers
	"hand_me_down": {"name": "Hand-Me-Down", "class": "pistol", "dmg": 0.9, "rate": 3.0, "mag": 6, "reload": 1.1, "range": 420.0, "spread": 0.075, "jam": 0.09, "pen": 0, "noise": 2, "price": 0, "size": 1, "sold": []},
	"pistol": {"name": "9mm pistol", "class": "pistol", "dmg": 1.0, "rate": 4.0, "mag": 8, "reload": 1.4, "range": 520.0, "spread": 0.05, "jam": 0.02, "pen": 0, "noise": 2, "price": 120, "size": 1, "sold": ["gunshop", "pawn", "black"]},
	"pistol_sd": {"name": "Silenced pistol", "class": "pistol", "dmg": 0.9, "rate": 3.5, "mag": 8, "reload": 1.5, "range": 480.0, "spread": 0.05, "jam": 0.03, "pen": 0, "noise": 0, "price": 450, "size": 1, "sold": ["black"]},
	"revolver": {"name": ".38 revolver", "class": "revolver", "dmg": 1.25, "rate": 2.0, "mag": 6, "reload": 2.2, "range": 560.0, "spread": 0.03, "jam": 0.0, "pen": 1, "noise": 2, "price": 220, "size": 1, "sold": ["gunshop", "pawn", "black"]},
	"magnum": {"name": ".44 magnum", "class": "revolver", "dmg": 2.0, "rate": 1.2, "mag": 6, "reload": 2.8, "range": 600.0, "spread": 0.04, "jam": 0.0, "pen": 2, "noise": 3, "price": 380, "size": 1, "sold": ["gunshop", "black"]},
	"deagle": {"name": "Desert Eagle", "class": "pistol", "dmg": 1.9, "rate": 2.0, "mag": 7, "reload": 2.0, "range": 580.0, "spread": 0.045, "jam": 0.03, "pen": 2, "noise": 3, "price": 650, "size": 1, "sold": ["black"]},
	# submachine guns
	"machine_pistol": {"name": "Machine pistol", "class": "smg", "dmg": 0.6, "rate": 13.0, "mag": 20, "reload": 2.0, "range": 340.0, "spread": 0.16, "jam": 0.03, "pen": 0, "noise": 2, "price": 520, "size": 1, "sold": ["black"]},
	"smg": {"name": "SMG", "class": "smg", "dmg": 0.7, "rate": 11.0, "mag": 30, "reload": 2.4, "range": 420.0, "spread": 0.11, "jam": 0.02, "pen": 0, "noise": 2, "price": 600, "size": 2, "sold": ["gunshop_lic", "black"]},
	"tommy": {"name": "Tommy gun", "class": "smg", "dmg": 0.8, "rate": 11.0, "mag": 30, "reload": 2.8, "range": 460.0, "spread": 0.12, "jam": 0.02, "pen": 0, "noise": 3, "price": 900, "size": 2, "sold": ["black"]},
	# shotguns (dmg is per pellet; 6-8 pellets, falls off past half range)
	"sawed_off": {"name": "Sawed-off", "class": "shotgun", "dmg": 0.5, "pellets": 8, "rate": 1.6, "mag": 2, "reload": 2.2, "range": 190.0, "spread": 0.42, "jam": 0.03, "pen": 0, "noise": 3, "price": 260, "size": 1, "sold": ["pawn", "black"]},
	"pump_shotgun": {"name": "Pump shotgun", "class": "shotgun", "dmg": 0.6, "pellets": 6, "rate": 1.2, "mag": 5, "reload": 3.0, "range": 300.0, "spread": 0.28, "jam": 0.03, "pen": 0, "noise": 3, "price": 380, "size": 2, "sold": ["gunshop", "pawn", "black"]},
	"combat_shotgun": {"name": "Combat shotgun", "class": "shotgun", "dmg": 0.6, "pellets": 7, "rate": 2.0, "mag": 8, "reload": 3.4, "range": 320.0, "spread": 0.26, "jam": 0.03, "pen": 1, "noise": 3, "price": 1100, "size": 2, "sold": ["black", "armory"]},
	# rifles
	"ak": {"name": "AK rifle", "class": "rifle", "dmg": 1.2, "rate": 8.0, "mag": 30, "reload": 2.6, "range": 620.0, "spread": 0.09, "jam": 0.02, "pen": 3, "noise": 3, "price": 1400, "size": 2, "sold": ["black"]},
	"assault_rifle": {"name": "Assault rifle", "class": "rifle", "dmg": 1.3, "rate": 9.0, "mag": 30, "reload": 2.4, "range": 680.0, "spread": 0.07, "jam": 0.01, "pen": 3, "noise": 3, "price": 1800, "size": 2, "sold": ["black", "armory"]},
	"marksman_rifle": {"name": "Marksman rifle", "class": "rifle", "dmg": 2.0, "rate": 2.5, "mag": 10, "reload": 2.8, "range": 800.0, "spread": 0.025, "jam": 0.01, "pen": 3, "noise": 3, "price": 2200, "size": 2, "sold": ["armory", "black"]},
	"lmg": {"name": "Light machine gun", "class": "lmg", "dmg": 1.1, "rate": 10.0, "mag": 100, "reload": 5.0, "range": 640.0, "spread": 0.12, "jam": 0.04, "pen": 3, "noise": 3, "price": 6500, "size": 3, "sold": ["armory"]},
	# snipers: slow and heavy, one shot from range
	"bolt_sniper": {"name": "Bolt-action sniper", "class": "sniper", "dmg": 3.0, "rate": 0.8, "mag": 5, "reload": 3.2, "range": 1100.0, "spread": 0.008, "jam": 0.0, "pen": 4, "noise": 3, "price": 1600, "size": 3, "sold": ["gunshop_lic", "armory"]},
	"semi_sniper": {"name": "Semi-auto sniper", "class": "sniper", "dmg": 2.4, "rate": 2.0, "mag": 10, "reload": 3.0, "range": 1000.0, "spread": 0.015, "jam": 0.02, "pen": 4, "noise": 3, "price": 3200, "size": 3, "sold": ["armory", "black"]},
	"sniper_sd": {"name": "Suppressed sniper", "class": "sniper", "dmg": 2.6, "rate": 0.8, "mag": 5, "reload": 3.4, "range": 1000.0, "spread": 0.01, "jam": 0.0, "pen": 4, "noise": 1, "price": 4500, "size": 3, "sold": ["black"]},
	# heavy and thrown
	"rpg": {"name": "Rocket launcher", "class": "launcher", "dmg": 5.0, "rate": 0.4, "mag": 1, "reload": 4.0, "range": 700.0, "spread": 0.03, "jam": 0.0, "pen": 4, "noise": 3, "price": 9000, "size": 3, "blast": 90.0, "sold": ["black"]},
	"grenade": {"name": "Frag grenade", "class": "thrown", "dmg": 3.0, "rate": 0.5, "range": 260.0, "pen": 2, "noise": 3, "price": 150, "size": 1, "blast": 70.0, "sold": ["black", "armory"]},
	"flashbang": {"name": "Flashbang", "class": "thrown", "dmg": 0.0, "rate": 0.5, "range": 260.0, "pen": 0, "noise": 3, "price": 90, "size": 1, "blast": 110.0, "stun": 4.0, "sold": ["black", "armory"]},
	"smoke": {"name": "Smoke grenade", "class": "thrown", "dmg": 0.0, "rate": 0.5, "range": 260.0, "pen": 0, "noise": 0, "price": 60, "size": 1, "blast": 90.0, "sold": ["black", "armory"]},
	"molotov": {"name": "Molotov", "class": "thrown", "dmg": 1.5, "rate": 0.5, "range": 240.0, "pen": 0, "noise": 1, "price": 40, "size": 1, "blast": 60.0, "burn": 4.0, "sold": ["pawn", "black"]},
}

## rating: what bullets with pen >= rating do to it. absorb: share of a torso hit soaked (full if pen < rating, half if
## pen == rating, none if pen > rating). head: share of a head hit soaked (helmets). speed: move multiplier.
const ARMOR := {
	"none": {"name": "No armor", "rating": 0, "absorb": 0.0, "head": 0.0, "speed": 1.0, "price": 0, "sold": []},
	"vest": {"name": "Kevlar vest", "rating": 1, "absorb": 0.3, "head": 0.0, "speed": 0.98, "price": 250, "sold": ["gunshop", "pawn", "black"]},
	"heavy_vest": {"name": "Heavy vest", "rating": 2, "absorb": 0.5, "head": 0.0, "speed": 0.93, "price": 900, "sold": ["black", "armory"]},
	"helmet": {"name": "Helmet", "rating": 2, "absorb": 0.0, "head": 0.4, "speed": 1.0, "price": 350, "sold": ["black", "armory"]},
	"riot_gear": {"name": "SWAT riot gear", "rating": 3, "absorb": 0.55, "head": 0.4, "speed": 0.85, "price": 3500, "sold": ["armory"]},
}

## hp: HP before down (ordinary man 2). armor: key in ARMOR (heavy_vest + helmet pairs use armor + helmet fields).
## speed: move multiplier. acc: aim skill 0-1. sight: px. heat: lowest city heat (0-100) it shows up at.
const ENEMIES := {
	"thug": {"name": "Street thug", "hp": 2.0, "armor": "none", "helmet": false, "speed": 1.0, "acc": 0.35, "weapon": "knife", "sight": 260.0, "heat": 0, "tier": 0},
	"gang_soldier": {"name": "Gang soldier", "hp": 2.0, "armor": "vest", "helmet": false, "speed": 1.0, "acc": 0.5, "weapon": "smg", "sight": 320.0, "heat": 0, "tier": 0},
	"gang_lieutenant": {"name": "Gang lieutenant", "hp": 3.0, "armor": "heavy_vest", "helmet": false, "speed": 0.95, "acc": 0.65, "weapon": "ak", "sight": 380.0, "heat": 0, "tier": 1},
	"guard": {"name": "Security guard", "hp": 2.0, "armor": "none", "helmet": false, "speed": 0.9, "acc": 0.4, "weapon": "pistol", "sight": 300.0, "heat": 0, "tier": 0},
	"beat_cop": {"name": "Beat cop", "hp": 2.5, "armor": "vest", "helmet": false, "speed": 0.95, "acc": 0.5, "weapon": "revolver", "sight": 340.0, "heat": 10, "tier": 1},
	"detective": {"name": "Detective", "hp": 3.0, "armor": "none", "helmet": false, "speed": 1.0, "acc": 0.75, "weapon": "magnum", "sight": 420.0, "heat": 30, "tier": 1},
	"swat": {"name": "SWAT officer", "hp": 3.5, "armor": "vest", "helmet": true, "speed": 0.95, "acc": 0.7, "weapon": "smg", "sight": 440.0, "heat": 50, "tier": 2},
	"swat_heavy": {"name": "SWAT heavy", "hp": 4.0, "armor": "riot_gear", "helmet": true, "speed": 0.8, "acc": 0.65, "weapon": "lmg", "sight": 440.0, "heat": 75, "tier": 2},
	"swat_sniper": {"name": "SWAT marksman", "hp": 3.0, "armor": "vest", "helmet": true, "speed": 0.9, "acc": 0.85, "weapon": "marksman_rifle", "sight": 700.0, "heat": 85, "tier": 2},
	"brawler": {"name": "Brawler", "hp": 3.0, "armor": "none", "helmet": false, "speed": 1.2, "acc": 0.6, "weapon": "bat", "sight": 300.0, "heat": 0, "tier": 0, "style": "rush"},
	"gang_shotgunner": {"name": "Gang shotgunner", "hp": 2.5, "armor": "vest", "helmet": false, "speed": 0.95, "acc": 0.7, "weapon": "pump_shotgun", "sight": 300.0, "heat": 0, "tier": 1, "style": "shotgun"},
	"gang_heavy": {"name": "Gang heavy", "hp": 4.0, "armor": "vest", "helmet": false, "speed": 0.75, "acc": 0.45, "weapon": "lmg", "sight": 420.0, "heat": 0, "tier": 2, "style": "burst"},
	"gang_marksman": {"name": "Gang marksman", "hp": 2.0, "armor": "none", "helmet": false, "speed": 0.85, "acc": 0.85, "weapon": "marksman_rifle", "sight": 700.0, "heat": 0, "tier": 2, "style": "snipe"},
	"boss": {"name": "Rival boss", "hp": 5.0, "armor": "heavy_vest", "helmet": true, "speed": 0.9, "acc": 0.8, "weapon": "deagle", "sight": 460.0, "heat": 0, "tier": 3},
}

const DEFAULT_WEAPON := {"name": "?", "class": "pistol", "dmg": 1.0, "rate": 3.0, "mag": 8, "reload": 1.4, "range": 450.0, "spread": 0.06, "jam": 0.02, "pen": 0, "noise": 2, "price": 120, "size": 1, "pellets": 1, "sold": []}
const DEFAULT_ENEMY := {"name": "Man", "hp": 2.0, "armor": "none", "helmet": false, "speed": 1.0, "acc": 0.4, "weapon": "pistol", "sight": 300.0, "heat": 0, "tier": 0, "style": "shoot"}
const DEFAULT_ARMOR := {"name": "No armor", "rating": 0, "absorb": 0.0, "head": 0.0, "speed": 1.0, "price": 0, "sold": []}

## Shops: id -> name, who may buy, and what is on the shelf (weapons and armor ids). Placement lives in the map table.
const STORES := {
	"gunshop": {"name": "Licensed gun shop", "permit": true, "note": "Legal, receipts, hunting and sport guns only."},
	"gunshop_lic": {"name": "Gun shop, back counter", "permit": true, "note": "Needs a permit and Sarge or a friendly cop vouching."},
	"pawn": {"name": "Pawn shop", "permit": false, "note": "Cheap odds and ends. Stock changes weekly."},
	"black": {"name": "Black-market dealer", "permit": false, "note": "Anything, at a markup. Silenced and automatic."},
	"armory": {"name": "Armory", "permit": false, "note": "Heavy gear. Needs rank Capo or a big favour."},
}
const BLACK_MARKUP := 1.25
## Older item ids from before this table.
const ALIAS := {"shotgun": "pump_shotgun"}


static func weapon(id: String) -> Dictionary:
	var d: Dictionary = DEFAULT_WEAPON.duplicate()
	d.merge(WEAPONS.get(ALIAS.get(id, id), {}), true)
	return d


static func armor(id: String) -> Dictionary:
	var d: Dictionary = DEFAULT_ARMOR.duplicate()
	d.merge(ARMOR.get(id, {}), true)
	return d


static func enemy(id: String) -> Dictionary:
	var d: Dictionary = DEFAULT_ENEMY.duplicate()
	d.merge(ENEMIES.get(id, {}), true)
	return d


static func price(id: String, store: String = "") -> int:
	var base: float = float(WEAPONS[id].price if WEAPONS.has(id) else ARMOR.get(id, {}).get("price", 0))
	if store == "black":
		base *= BLACK_MARKUP
	return int(round(base * PRICE_SCALE))


## Ids (weapons first, then armor) a store stocks.
static func stock(store: String) -> Array:
	var out: Array = []
	for t in [WEAPONS, ARMOR]:
		for id in t:
			if store in t[id].get("sold", []):
				out.append(id)
	return out


## Pellets per shot (1 unless a shotgun).
static func pellets(id: String) -> int:
	return int(weapon(id).get("pellets", 1))


## Share of a hit that armor soaks, 0..1. zone "head" uses the helmet, otherwise the torso/vest value.
static func soak(pen: int, armor_id: String, helmet: bool, zone: String) -> float:
	if zone == "limb":
		return 0.0
	var best := 0.0
	var pieces: Array = [armor_id]
	if helmet:
		pieces.append("helmet")
	for a in pieces:
		var ar: Dictionary = armor(str(a))
		var share: float = float(ar.head) if zone == "head" else float(ar.absorb)
		var rating: int = int(ar.rating)
		if share <= 0.0:
			continue
		if pen > rating:
			share = 0.0
		elif pen == rating:
			share *= 0.5
		best = maxf(best, share)
	return best


## HP lost by a target hit by one bullet of weapon id in zone ("head", "chest", "limb").
static func hit_damage(weapon_id: String, zone: String, armor_id: String = "none", helmet: bool = false) -> float:
	var w: Dictionary = weapon(weapon_id)
	var zmul: float = {"head": 2.0, "chest": 1.0, "limb": 0.5}.get(zone, 0.0)
	return float(w.dmg) * zmul * (1.0 - soak(int(w.pen), armor_id, helmet, zone))


## Bullets to bring down an enemy by chest shots (rough balance number).
static func shots_to_down(weapon_id: String, enemy_id: String, zone: String = "chest") -> int:
	var e: Dictionary = enemy(enemy_id)
	var per: float = hit_damage(weapon_id, zone, str(e.armor), bool(e.helmet))
	if per <= 0.0:
		return 999
	return int(ceil(float(e.hp) / per - 0.0001))


## City heat (0-100) -> police id that answers. Higher heat brings tougher units; roll 0..1 picks within the band.
static func police_for_heat(heat: float, roll: float = 0.5) -> String:
	if heat >= 85.0:
		return "swat_sniper" if roll > 0.8 else "swat_heavy" if roll > 0.4 else "swat"
	if heat >= 75.0:
		return "swat_heavy" if roll > 0.6 else "swat"
	if heat >= 50.0:
		return "swat" if roll > 0.3 else "detective"
	if heat >= 30.0:
		return "detective" if roll > 0.5 else "beat_cop"
	return "beat_cop"
