class_name EnemyAI
extends RefCounted
## Enemy behaviour for open fights (street_fight.gd): advance, flank, retreat to cover, call backup. Pure functions on
## plain dicts so tests can drive them. e = {pos, hp, max_hp, state, id, ...}; me = the player dict {pos}.
## Stats come from Arms.enemy(id) if the weapons table exists, else defaults here.

const DEFAULT := {"hp": 2, "speed": 70.0, "acc": 0.35, "sight": 420.0, "armor": 0, "helmet": false}

static func stats(kind: String) -> Dictionary:
	var out: Dictionary = DEFAULT.duplicate()
	var arms = load("res://scripts/world/arms.gd") if ResourceLoader.exists("res://scripts/world/arms.gd") else null
	if arms != null and arms.has_method("enemy"):
		var d: Dictionary = arms.enemy(kind)
		for k in d:
			out[k] = d[k]
	return out


## Choose the enemy's state this tick. Rules, in order: badly hurt -> retreat; a wing man (odd id) with a clear picture of
## the player flanks while the others keep pressure; otherwise advance.
static func choose(e: Dictionary, me: Dictionary, allies_alive: int) -> String:
	if e.hp <= 1 and e.max_hp >= 2 and e.get("retreated", 0) < 2:
		return "retreat"
	if int(e.id) % 2 == 1 and allies_alive >= 2 and e.pos.distance_to(me.pos) > 140.0:
		return "flank"
	return "advance"


## Where he wants to walk. `cover` is an Array of Rect2 crates.
static func goal(e: Dictionary, me: Dictionary, cover: Array) -> Vector2:
	var to: Vector2 = me.pos - e.pos
	match e.state:
		"retreat":
			var best: Vector2 = e.pos
			var bd: float = 99999.0
			for r in cover: # nearest crate, then the far side of it from the player
				var c: Vector2 = r.get_center()
				var behind: Vector2 = c + (c - me.pos).normalized() * (maxf(r.size.x, r.size.y) * 0.5 + 18.0)
				var d: float = e.pos.distance_to(behind)
				if d < bd:
					bd = d
					best = behind
			return best
		"flank":
			var side: Vector2 = to.normalized().rotated(PI / 2.0 * (1.0 if int(e.id) % 4 == 1 else -1.0))
			return me.pos + side * 170.0
		_:
			return me.pos - to.normalized() * (150.0 if to.length() > 150.0 else to.length())


## True once, when enough of them have fallen or run, so the boss yells for friends.
static func wants_backup(alive: int, started: int, called: bool) -> bool:
	return not called and started >= 3 and alive <= started / 2
