class_name Hideout
extends RefCounted
## Part 2: the Basement-style cutaway of your own building. Pure rules, no drawing.
## 3 basement floors x 4 room slots under the storefront. A slot is rubble until you dig it out, then holds
## one room. Production rooms are only a *view* of Production lines (Production.setup does the work and takes
## the money); bunk and gym are the only extra rooms. State: biz.hideout = {dug: ["f:s"], rooms: {"f:s": {kind, line}}}.

const FLOORS := 3
const SLOTS := 4
const FLOOR_NAMES := ["Basement 1", "Basement 2", "Basement 3"]
const UTILITY := {
	"bunk": {"name": "Bunk room", "price": 30000, "tip": "Crew sleep here. Everyone's mood recovers faster."},
	"gym": {"name": "Gym", "price": 40000, "tip": "Training days count double."},
}


static func st(b: Dictionary) -> Dictionary:
	if not b.has("hideout"):
		b.hideout = {"dug": ["0:0", "0:1"], "rooms": {}}
	return b.hideout


static func sid(f: int, s: int) -> String:
	return "%d:%d" % [f, s]


static func is_dug(b: Dictionary, f: int, s: int) -> bool:
	return sid(f, s) in st(b).dug


static func dig_cost(f: int) -> int:
	return 3000 + 4000 * f


## A slot can be dug when a dug neighbour is beside it, or the slot above it is dug (or it is on floor 0).
static func can_dig(b: Dictionary, f: int, s: int) -> bool:
	if is_dug(b, f, s):
		return false
	if f == 0:
		return is_dug(b, 0, s - 1) or is_dug(b, 0, s + 1)
	return is_dug(b, f - 1, s) or is_dug(b, f, s - 1) or is_dug(b, f, s + 1)


static func dig(b: Dictionary, game: Node, f: int, s: int) -> String:
	if not can_dig(b, f, s):
		return "Dig next to a room you already have."
	var c := dig_cost(f)
	if game.money < c:
		return "Digging out that slot costs $%s." % Retro.fmt(int(c))
	game._cash(-c, "Dig out a hideout room")
	st(b).dug.append(sid(f, s))
	return "The crew digs out a new room. Dust everywhere."


static func room_at(b: Dictionary, f: int, s: int) -> Dictionary:
	return st(b).rooms.get(sid(f, s), {})


## Put every Production line at the main site into a free dug slot (lines predate the cutaway).
static func sync(b: Dictionary) -> void:
	var h := st(b)
	var housed := []
	for k in h.rooms:
		if h.rooms[k].has("line"):
			housed.append(h.rooms[k].line)
	for l in Production.at_site(b, ""):
		if l.id in housed:
			continue
		var slot := _free_slot(b)
		if slot == "":
			return
		h.rooms[slot] = {"kind": l.product, "line": l.id}


static func _free_slot(b: Dictionary) -> String:
	var h := st(b)
	for f in FLOORS:
		for s in SLOTS:
			var k := sid(f, s)
			if k in h.dug and not h.rooms.has(k):
				return k
	return ""


static func has_kind(b: Dictionary, kind: String) -> bool:
	for r in st(b).rooms.values():
		if r.kind == kind:
			return true
	return false


## Shop tray entries: {kind, name, price, tip}. Production rooms use Production's own price.
static func tray() -> Array:
	var out := []
	for p in Production.PRODUCTS:
		var d: Dictionary = Production.PRODUCTS[p]
		out.append({"kind": p, "name": d.name, "price": int(d.cost), "tip": "Needs %s or bigger." % Business.STORAGE[int(d.min_storage)].name.to_lower()})
	for u in UTILITY:
		out.append({"kind": u, "name": UTILITY[u].name, "price": int(UTILITY[u].price), "tip": UTILITY[u].tip})
	return out


static func place(b: Dictionary, game: Node, f: int, s: int, kind: String) -> String:
	if not is_dug(b, f, s):
		return "Dig that slot out first."
	if not room_at(b, f, s).is_empty():
		return "Something is already built there."
	var h := st(b)
	if Production.PRODUCTS.has(kind):
		var before := Production.lines(b).size()
		var m := Production.setup(b, game, kind)
		if Production.lines(b).size() == before:
			return m
		h.rooms[sid(f, s)] = {"kind": kind, "line": Production.lines(b)[-1].id}
		return m
	if not UTILITY.has(kind):
		return "Unknown room."
	if has_kind(b, kind):
		return "You only need one %s." % UTILITY[kind].name.to_lower()
	var price := int(UTILITY[kind].price)
	if game.money < price:
		return "A %s costs $%s." % [UTILITY[kind].name.to_lower(), Retro.fmt(int(price))]
	game._cash(-price, "Built: " + UTILITY[kind].name)
	h.rooms[sid(f, s)] = {"kind": kind}
	return "You build a %s." % UTILITY[kind].name.to_lower()


## Status for the room's corner icon: "ok" running, "idle" nobody on it, "ready" harvest waiting, "none" utility.
static func status(b: Dictionary, f: int, s: int) -> String:
	var r := room_at(b, f, s)
	if r.is_empty() or not r.has("line"):
		return "none"
	for l in Production.lines(b):
		if l.id == r.line:
			if l.workers.is_empty():
				return "idle"
			if int(l.stage) >= Production.PRODUCTS[l.product].stages.size() - 1:
				return "ready"
			return "ok"
	return "none"


## Who is working in which slot: {"f:s": [ids]}.
static func crew_by_slot(b: Dictionary) -> Dictionary:
	var out := {}
	for k in st(b).rooms:
		var r: Dictionary = st(b).rooms[k]
		if r.has("line"):
			for l in Production.lines(b):
				if l.id == r.line:
					out[k] = l.workers.duplicate()
	return out


## Gym: training days count double.
static func train_mult(b: Dictionary) -> int:
	return 2 if b.has("hideout") and has_kind(b, "gym") else 1


static func has_bunk(b: Dictionary) -> bool:
	return b.has("hideout") and has_kind(b, "bunk")


## Weekly bunk effect (called with the weekly bills): a bunk room gives every living crew member +1 loyalty.
static func weekly(b: Dictionary, crew: Crew) -> String:
	if crew == null or not has_bunk(b) or crew.alive_ids().is_empty():
		return ""
	for id in crew.alive_ids():
		crew.members[id].loyalty = mini(100, int(crew.members[id].loyalty) + 1)
	return "The crew sleep better in the new bunks."
