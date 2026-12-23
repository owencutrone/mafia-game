class_name PlayerGear
extends RefCounted
## What you actually carry (Inventory "carry" bag plus the Kevlar vest from the shops) turned into fight stats, so the guns and
## armor you buy matter in street fights, raids and heists. Pure rules: street_fight.gd and heist.gd ask, nothing is stored.
## Pistol is the default; "hand_me_down" and "pistol" both mean the starter pistol (fixed stats in the fight scenes).

const GUN_CLASSES := ["pistol", "revolver", "smg", "rifle", "sniper", "lmg", "shotgun"]
const ARMOR_ORDER := ["riot_gear", "heavy_vest", "vest"]


## How good a gun is in a firefight: damage per second at range, a little for magazine, a lot less for slow snipers up close.
static func score(id: String) -> float:
	var w: Dictionary = Arms.weapon(id)
	var shots := minf(float(w.get("rate", 1.0)), 5.0) # the fight scenes cap how fast a click can fire
	var per := float(w.get("dmg", 1.0)) * float(w.get("pellets", 1)) * (0.5 if str(w["class"]) == "shotgun" else 1.0)
	return per * shots * (0.7 + 0.3 * minf(float(w.get("range", 400.0)) / 500.0, 1.5)) * (1.0 - 1.5 * float(w.get("spread", 0.05)))


## The best gun in your pockets; "pistol" when you carry nothing better. heist: no shotguns (one hitscan ray per shot there).
static func weapon(game: Node, heist := false) -> String:
	var best := "pistol"
	var bs := score("pistol")
	for id in Inventory.items_in(game, "carry"):
		if not Arms.WEAPONS.has(id) or Inventory.ITEMS[id].kind != "gun":
			continue
		if not str(Arms.weapon(id)["class"]) in GUN_CLASSES or (heist and str(Arms.weapon(id)["class"]) == "shotgun"):
			continue
		var s := score(id)
		if s > bs:
			best = id
			bs = s
	return best


## The best armor id you wear: a carried vest/heavy vest/riot gear, or the Kevlar vest from the clothes shop.
static func armor(game: Node) -> String:
	var owned: Array = game.facts.get("shop", {}).get("owned", [])
	for id in ARMOR_ORDER:
		if Inventory.count(game, "carry", id) > 0 or (id == "vest" and "vest" in owned):
			return id
	return "none"


## True when your armor soaks one hit from this kind of enemy (probability = the armor's absorb, halved at equal penetration).
static func soaks(game: Node, rng: RandomNumberGenerator, enemy_kind: String) -> bool:
	var a: String = armor(game)
	if a == "none":
		return false
	var ar: Dictionary = Arms.armor(a)
	var wid := str(Arms.enemy(enemy_kind).get("weapon", "pistol"))
	var pen: int = int(Arms.weapon(wid).get("pen", 0)) if Arms.WEAPONS.has(wid) else 0
	var rating := int(ar.rating)
	var p := float(ar.absorb) * (1.0 if pen < rating else (0.5 if pen == rating else 0.0))
	return rng.randf() < p * SOAK_SCALE


const MEDKIT_HP := 2
const SOAK_SCALE := 0.7 ## armor soaks a bit less than its table says: a vest is not a force field


static func medkits(game: Node) -> int:
	return Inventory.count(game, "carry", "medkit")


## Use one medkit (key M): true if you had one. The caller adds MEDKIT_HP, capped at your starting HP.
static func use_medkit(game: Node) -> bool:
	if medkits(game) <= 0:
		return false
	return Inventory._take(game, "carry", "medkit")
