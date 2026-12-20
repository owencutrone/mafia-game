class_name ProductionFloor
extends RefCounted
## A live production floor for the player's own hideout. Nothing completes by magic: workers walk to
## pots, water, plant, cut, hang, trim, box, stack and load the van. Plants wilt without water, lights break.
##
## Feed it from Game.facts.biz.lines via ProductionFloor.from_biz(biz) (production.gd owns that state), or directly:
##   {"product": "weed"|"guns"|..., "growth": 0.0..1.0 (this batch), "workers": [crew or hire ids], "care": 0..1}
## growth < 0.12 workers plant, up to 0.85 they water and tend, from 0.85 they harvest and process.
## Reset growth to 0 after the batch sells. Read the visible results from the sim if wanted:
##   sim.boxes (packed crates waiting), sim.loaded (crates in the van), sim.wilted_count().
## Sound hooks: signal sfx(kind) with water, cut, trim, pack, load, van, spark, fix, plant.
## Room data: "production": {"plants": [tiles], "lights": [tiles above rows], "bench", "rack", "pack", "crates", "van"}.

signal sfx(kind: String)

const TS := 48.0
const SPEED := 90.0
const PRODUCT_COLOR := {"weed": "5aa05a", "guns": "4a4a54", "cutting": "f4f4f0", "pills": "d8e0f0", "smuggling": "a8774a", "cash": "6aa86a"}
const FX_COLOR := {"weed": "5ab0e8", "guns": "ffd24a", "cutting": "f4f4f0", "pills": "bcd0ff", "smuggling": "d8c8a0"}

var cfg: Dictionary
var product := "weed"
var growth := 0.0
var care := 0.8
var pots: Array = []     # {pos, planted, wet, cut, claim}
var lights: Array = []   # {pos, broken, claim}
var workers: Array = []  # {id, look, pos, task, target, timer, carry, face, walking, claim}
var rack_n := 0
var trimmed_n := 0
var boxes := 0
var loaded := 0
var van_t := -1.0        # >=0 while the van is away
var t := 0.0
var breakin := false # a break-in in the last two days
var raided := false  # a raid in the last three days
var burned := false  # rival arson: stays until you repair (biz.burned)
var _last_growth := 0.0
var _rng := RandomNumberGenerator.new()
var _fx: Array = []      # {pos, vel, life, col}


## Turn Production lines into one floor state: first line's product, its progress, everyone's workers, mean care.
static func from_biz(b: Dictionary, site := "") -> Dictionary:
	var ls: Array = b.get("lines", []).filter(func(l): return str(l.get("site", "")) == site)
	if ls.is_empty():
		return {}
	var ids: Array = []
	var cr := 0.0
	for l in ls:
		ids.append_array(l.get("workers", []))
		cr += float(l.get("care", 0.8))
	return {"product": ls[0].product, "growth": float(ls[0].get("progress", 0.0)), "workers": ids, "care": cr / ls.size()}


func _init(room_cfg: Dictionary) -> void:
	cfg = room_cfg
	_rng.seed = 7
	for tile in cfg.plants:
		pots.append({"pos": _c(tile), "planted": false, "wet": _rng.randf_range(0.5, 1.0), "cut": false, "claim": ""})
	for tile in cfg.lights:
		lights.append({"pos": _c(tile) + Vector2(0, -TS * 0.55), "broken": false, "claim": ""})


func _c(tile: Vector2i) -> Vector2:
	return (Vector2(tile) + Vector2(0.5, 0.5)) * TS


## Sync from state. Call whenever facts.production may have changed (cheap).
func set_state(state: Dictionary, hires: Dictionary) -> void:
	product = state.get("product", "weed")
	growth = clampf(float(state.get("growth", 0.0)), 0.0, 1.0)
	care = clampf(float(state.get("care", 0.8)), 0.0, 1.0)
	if growth < _last_growth - 0.3: # a new batch started: empty pots, nothing carried over
		for p in pots:
			p.planted = false
			p.cut = false
		rack_n = 0
		trimmed_n = 0
	if growth > 0.2 and _last_growth <= 0.2: # started mid-batch (loading a save): pots are planted
		for p in pots:
			p.planted = true
	_last_growth = growth
	var ids: Array = state.get("workers", [])
	var have := {}
	for w in workers:
		have[w.id] = true
	for id in ids:
		if not have.has(id):
			var h: Dictionary = hires.get(id, {})
			var look: Dictionary = PixelPerson.look_for(id) if (Looks.CAST.has(id) or Game.PEOPLE.has(id)) else PixelPerson.look_extra(Color(h.get("suit", "5a4a3a")), Color(h.get("skin", "e0b48c")))
			workers.append({"id": id, "look": look, "pos": _c(Vector2i(cfg.crates)) + Vector2(0, 40), "task": "idle", "target": Vector2.ZERO,
				"timer": 0.0, "carry": "", "face": 0, "walking": false, "ref": null})
	workers = workers.filter(func(w): return w.id in ids)


## floor_events from Game.facts.biz: [{type: "break_in"|"raid", day}], today = Game.day.
func set_events(evs: Array, today: int) -> void:
	breakin = false
	raided = false
	burned = Game.facts.get("biz", {}).has("burned")
	for e in evs:
		var age: int = today - int(e.get("day", -99))
		if e.get("type", "") == "break_in" and age <= 2:
			breakin = true
		elif e.get("type", "") == "raid" and age <= 3:
			raided = true


func wilted_count() -> int:
	var n := 0
	for p in pots:
		if p.planted and not p.cut and p.wet < 0.12:
			n += 1
	return n


func step(dt: float) -> void:
	t += dt
	for p in pots:
		if p.planted and not p.cut:
			p.wet = maxf(0.0, p.wet - dt / 55.0 * (1.7 - care))
	if _rng.randf() < dt * 0.012: # a grow light burns out now and then
		var l: Dictionary = lights[_rng.randi() % lights.size()]
		if not l.broken:
			l.broken = true
			sfx.emit("spark")
	if van_t >= 0.0:
		van_t += dt
		if van_t > 7.0:
			van_t = -1.0
	for w in workers:
		_work(w, dt)
	for f in _fx:
		f.pos += f.vel * dt
		f.vel.y += 160.0 * dt
		f.life -= dt
	_fx = _fx.filter(func(f): return f.life > 0.0)


func _work(w: Dictionary, dt: float) -> void:
	if w.task == "idle":
		w.walking = false
		w.timer -= dt
		if w.timer > 0.0:
			return
		_pick(w)
		return
	var d: Vector2 = w.target - w.pos
	if d.length() > 3.0 and w.task.begins_with("go_"):
		w.pos += d.normalized() * minf(d.length(), SPEED * dt)
		w.walking = true
		w.face = (3 if d.x > 0 else 2) if absf(d.x) > absf(d.y) else (0 if d.y > 0 else 1)
		return
	w.walking = false
	if w.task.begins_with("go_"):
		w.task = w.task.substr(3) # arrived: start the work
		w.timer = {"water": 2.2, "plant": 1.4, "cut": 1.8, "fix": 3.0, "trim": 3.5, "pack": 2.6, "stack": 0.6, "load": 1.2, "hang": 0.8, "check": 2.0}.get(w.task, 1.0)
		w.face = 1 if w.task in ["water", "plant", "cut", "fix", "check"] else w.face
	w.timer -= dt
	_fx_for(w, dt)
	if w.timer > 0.0:
		return
	_finish(w)


func _fx_for(w: Dictionary, dt: float) -> void:
	if _rng.randf() > dt * 14.0:
		return
	match w.task:
		"water": _fx.append({"pos": w.pos + Vector2(0, -34), "vel": Vector2(_rng.randf_range(10, 30), 20), "life": 0.5, "col": Color(FX_COLOR.get(product, "5ab0e8"))})
		"trim": _fx.append({"pos": w.pos + Vector2(10, -20), "vel": Vector2(_rng.randf_range(-30, 30), -50), "life": 0.5, "col": Color(PRODUCT_COLOR.get(product, "4a9a4a")).lightened(0.1)})
		"cut": _fx.append({"pos": w.pos + Vector2(0, -24), "vel": Vector2(_rng.randf_range(-30, 30), -40), "life": 0.5, "col": Color("3a7a3a")})
		"fix": _fx.append({"pos": w.pos + Vector2(0, -40), "vel": Vector2(_rng.randf_range(-40, 40), -60), "life": 0.4, "col": Color("ffd24a")})


func _go(w: Dictionary, task: String, at: Vector2, ref = null) -> void:
	w.task = "go_" + task
	w.target = at
	w.ref = ref
	if ref is Dictionary:
		ref.claim = w.id


func _pick(w: Dictionary) -> void:
	w.timer = _rng.randf_range(0.4, 1.2)
	# 1. broken light
	for l in lights:
		if l.broken and l.claim == "":
			return _go(w, "fix", l.pos + Vector2(0, TS * 1.1), l)
	# 2. process harvest: carry on whatever is waiting, nearest the end of the chain first
	if loaded >= 1 and boxes == 0 and van_t < 0.0 and _anything_left() == false:
		van_t = 0.0
		loaded = 0
		sfx.emit("van")
	if boxes > 0 and van_t < 0.0 and w.carry == "":
		boxes -= 1
		w.carry = "box"
		return _go(w, "load", _c(Vector2i(cfg.van)) + Vector2(-TS, 0))
	if trimmed_n > 0 and w.carry == "":
		trimmed_n -= 1
		return _go(w, "pack", _c(Vector2i(cfg.pack)) + Vector2(0, TS * 0.8))
	if rack_n > 0 and w.carry == "":
		rack_n -= 1
		return _go(w, "trim", _c(Vector2i(cfg.bench)) + Vector2(0, TS * 0.8))
	# 3. harvest
	if growth >= 0.85:
		for p in pots:
			if p.planted and not p.cut and p.claim == "":
				return _go(w, "cut", p.pos + Vector2(0, TS * 0.7), p)
	# 4. plant a fresh batch
	if growth < 0.15:
		for p in pots:
			if not p.planted and p.claim == "":
				return _go(w, "plant", p.pos + Vector2(0, TS * 0.7), p)
	# 5. water the driest pot
	var best: Dictionary = {}
	for p in pots:
		if p.planted and not p.cut and p.claim == "" and p.wet < 0.55 and (best.is_empty() or p.wet < best.wet):
			best = p
	if not best.is_empty():
		return _go(w, "water", best.pos + Vector2(0, TS * 0.7), best)
	# 6. nothing to do: look over a plant, otherwise stand by the crates
	if _rng.randf() < 0.6:
		var p: Dictionary = pots[_rng.randi() % pots.size()]
		return _go(w, "check", p.pos + Vector2(0, TS * 0.7), null)
	_go(w, "check", _c(Vector2i(cfg.crates)) + Vector2(TS * 0.6, 0), null)


func _anything_left() -> bool:
	if boxes > 0 or trimmed_n > 0 or rack_n > 0:
		return true
	for w in workers:
		if w.carry != "" or w.task.begins_with("go_") and w.task != "go_check":
			return true
	return false


func _finish(w: Dictionary) -> void:
	var r = w.ref
	match w.task:
		"water":
			r.wet = 1.0
			r.claim = ""
			sfx.emit("water")
		"plant":
			r.planted = true
			r.cut = false
			r.wet = 0.9
			r.claim = ""
			sfx.emit("plant")
		"fix":
			r.broken = false
			r.claim = ""
			sfx.emit("fix")
		"cut":
			r.cut = true
			r.claim = ""
			w.carry = "bundle"
			sfx.emit("cut")
			w.task = "go_hang"
			w.target = _c(Vector2i(cfg.rack)) + Vector2(0, TS * 0.8)
			return
		"hang":
			rack_n += 1
			w.carry = ""
		"trim":
			w.carry = "trimmed"
			sfx.emit("trim")
			w.task = "go_pack"
			w.target = _c(Vector2i(cfg.pack)) + Vector2(0, TS * 0.8)
			return
		"pack":
			w.carry = "box"
			sfx.emit("pack")
			w.task = "go_stack"
			w.target = _c(Vector2i(cfg.crates)) + Vector2(0, TS * 0.6)
			return
		"stack":
			boxes += 1
			w.carry = ""
		"load":
			loaded += 1
			w.carry = ""
			sfx.emit("load")
	w.task = "idle"
	w.timer = 0.0


# ------------------------------------------------------------------ drawing
func draw_under(ci: CanvasItem) -> void:
	var col := Color(PRODUCT_COLOR.get(product, "5aa05a"))
	for l in lights:
		var lp: Vector2 = l.pos
		ci.draw_rect(Rect2(lp + Vector2(-TS * 0.9, -4), Vector2(TS * 1.8, 8)), Color("3a3a42") if not l.broken else Color("2a2a2e"))
		if l.broken:
			if int(t * 6.0 + lp.x) % 7 == 0:
				ci.draw_rect(Rect2(lp + Vector2(-3, 4), Vector2(6, 6)), Color("ffe080"))
		elif product == "weed":
			for i in 3:
				ci.draw_circle(lp + Vector2(0, TS * 0.9), TS * (1.3 - i * 0.3), Color(0.9, 0.35, 0.9, 0.04))
	for p in pots:
		_draw_pot(ci, p, col)
	# drying rack and bench / pack table / crate stack
	var rk := _c(Vector2i(cfg.rack))
	ci.draw_rect(Rect2(rk + Vector2(-TS * 0.9, -TS * 0.4), Vector2(TS * 1.8, 6)), Color("6a4a2a"))
	for i in mini(0 if raided else rack_n, 8):
		ci.draw_rect(Rect2(rk + Vector2(-TS * 0.8 + i * 11, -TS * 0.4 + 6), Vector2(6, 16)), col.darkened(0.2))
	var bn := _c(Vector2i(cfg.bench))
	Pal.box(ci, Rect2(bn + Vector2(-TS * 0.9, -TS * 0.25), Vector2(TS * 1.8, TS * 0.5)), Color("8a6a3a"), 6.0)
	for i in mini(rack_n + 1, 5):
		ci.draw_circle(bn + Vector2(-26 + i * 7, -6), 4, col.lightened(0.1))
	var pk := _c(Vector2i(cfg.pack))
	Pal.box(ci, Rect2(pk + Vector2(-TS * 0.9, -TS * 0.25), Vector2(TS * 1.8, TS * 0.5)), Color("a8a8a0"), 6.0)
	for i in mini(trimmed_n, 4):
		ci.draw_rect(Rect2(pk + Vector2(-30 + i * 14, -8), Vector2(10, 8)), col)
	var cs := _c(Vector2i(cfg.crates))
	for i in mini(0 if raided else boxes, 9):
		var o := cs + Vector2((i % 3) * 22 - 22, -(i / 3) * 14 - 4)
		Pal.box(ci, Rect2(o, Vector2(20, 14)), Color("b08850"), 3.0, false)
		ci.draw_rect(Rect2(o + Vector2(3, 3), Vector2(14, 3)), col)
	_draw_aftermath(ci)
	_draw_ambient(ci)
	# the van
	var vp := _c(Vector2i(cfg.van))
	var away := van_t >= 0.0
	var vx := 0.0 if not away else (van_t * 140.0 if van_t < 3.0 else (3.0 * 140.0 if van_t < 5.0 else (7.0 - van_t) * 210.0))
	if not away or van_t < 5.0 or van_t > 6.0:
		var a := 1.0 - clampf(vx / 420.0, 0.0, 1.0)
		var vr := Rect2(vp + Vector2(-TS * 0.9 + vx, -TS * 0.55), Vector2(TS * 1.9, TS * 1.2))
		Pal.box(ci, vr, Color("2a9d8f", a), 8.0)
		ci.draw_rect(Rect2(vr.position + Vector2(vr.size.x - 14, 6), Vector2(10, 16)), Color("bde0ff", a))
		for i in mini(loaded, 6):
			ci.draw_rect(Rect2(vr.position + Vector2(6 + i * 8, 6), Vector2(6, 8)), Color("b08850", a))


func _draw_ambient(ci: CanvasItem) -> void:
	var hr: float = Game.hour() if Game.has_method("hour") else 12.0
	if cfg.has("clock"):
		var c := _c(Vector2i(cfg.clock)) + Vector2(0, -6)
		ci.draw_circle(c, 12, Color("2a1d14"))
		ci.draw_circle(c, 10, Color("f4ead5"))
		var ha := (fmod(hr, 12.0) / 12.0) * TAU - PI / 2.0
		var ma := (fmod(hr, 1.0)) * TAU - PI / 2.0
		ci.draw_line(c, c + Vector2(cos(ha), sin(ha)) * 5.0, Color("2a1d14"), 2.0)
		ci.draw_line(c, c + Vector2(cos(ma), sin(ma)) * 8.0, Color("2a1d14"), 1.0)
	if cfg.has("radio"):
		var r := _c(Vector2i(cfg.radio))
		ci.draw_rect(Rect2(r + Vector2(-12, -6), Vector2(24, 14)), Color("6a4a2a"))
		ci.draw_rect(Rect2(r + Vector2(-9, -3), Vector2(10, 8)), Color("2a2a2e"))
		ci.draw_circle(r + Vector2(6, 1), 3, Color("d8c8a0"))
		var on := hr >= 7.0 and hr < 23.5
		ci.draw_rect(Rect2(r + Vector2(8, -6), Vector2(2, 2)), Color("ff4a3a") if on or int(t) % 2 == 0 else Color("3a1a1a"))
		if on:
			ci.draw_rect(Rect2(r + Vector2(-6, 8), Vector2(10, 2)), Color("e9c46a", 0.5 + 0.4 * sin(t * 9.0)))
			for i in 2:
				var ph := fmod(t * 0.7 + i * 0.5, 1.0)
				var q := r + Vector2(-4 + i * 9 + sin(t * 3.0 + i) * 4.0, -10 - ph * 26.0)
				ci.draw_rect(Rect2(q, Vector2(3, 5)), Color("f4ead5", 1.0 - ph))
				ci.draw_rect(Rect2(q + Vector2(3, 0), Vector2(3, 2)), Color("f4ead5", 1.0 - ph))
	if cfg.has("coffee"):
		var k := _c(Vector2i(cfg.coffee))
		ci.draw_rect(Rect2(k + Vector2(-8, -4), Vector2(16, 14)), Color("3a3a42"))
		ci.draw_rect(Rect2(k + Vector2(-6, -2), Vector2(12, 8)), Color("bde0ff", 0.55))
		var brewed := (hr >= 5.0 and hr < 11.0) or (hr >= 14.0 and hr < 18.0)
		if brewed:
			ci.draw_rect(Rect2(k + Vector2(-6, 2), Vector2(12, 4)), Color("3a2210"))
			for i in 3:
				var ph2 := fmod(t * 0.5 + i * 0.33, 1.0)
				ci.draw_rect(Rect2(k + Vector2(-3 + i * 3 + sin(t * 2.0 + i) * 2.0, -8 - ph2 * 22.0), Vector2(2, 3)), Color(1, 1, 1, 0.5 * (1.0 - ph2)))
	if cfg.has("hatch"): # false floor: a hatch you can see, ajar while the crew is busy
		var h := _c(Vector2i(cfg.hatch))
		ci.draw_rect(Rect2(h + Vector2(-TS * 0.45, -TS * 0.45), Vector2(TS * 0.9, TS * 0.9)), Color("1a1410"))
		ci.draw_rect(Rect2(h + Vector2(-TS * 0.45, -TS * 0.45), Vector2(TS * 0.9, TS * 0.2)), Color("5a4a3a"))
		ci.draw_rect(Rect2(h + Vector2(-5, 8), Vector2(10, 4)), Color("c8ccd2"))


func _draw_aftermath(ci: CanvasItem) -> void:
	var door := _c(Vector2i(cfg.van)) + Vector2(0, -TS * 0.0)
	var cr := _c(Vector2i(cfg.crates))
	if breakin:
		# drag marks from the crate spot toward the door, a crowbar and splintered lock
		for i in 4:
			var o := cr + Vector2(-6 + i * 5, 10 + i * 7)
			ci.draw_rect(Rect2(o, Vector2(34, 3)), Color(0, 0, 0, 0.22))
		ci.draw_rect(Rect2(cr + Vector2(26, 34), Vector2(26, 4)), Color("5a5a62"))
		ci.draw_rect(Rect2(cr + Vector2(48, 30), Vector2(4, 8)), Color("5a5a62"))
		for i in 5:
			ci.draw_rect(Rect2(cr + Vector2(-20 + i * 9, 40 + (i % 2) * 4), Vector2(5, 2)), Color("a8774a"))
	if burned:
		# scorched floor, charred crates and a few flames
		for i in 14:
			var o := cr + Vector2(-90 + (i * 37) % 200, -30 + (i * 23) % 120)
			ci.draw_rect(Rect2(o, Vector2(26 + i % 3 * 8, 14 + i % 4 * 6)), Color(0.05, 0.04, 0.04, 0.55))
		for i in 6:
			var f := cr + Vector2(-60 + i * 38, 20 + (i % 3) * 18)
			var h := 10.0 + 6.0 * sin(t * 9.0 + i)
			ci.draw_rect(Rect2(f + Vector2(0, -h), Vector2(8, h)), Color("e76f51"))
			ci.draw_rect(Rect2(f + Vector2(2, -h * 0.6), Vector2(4, h * 0.6)), Color("ffd24a"))
	if raided:
		var ex := Vector2(cfg.get("tape_from", Vector2i(2, 1))) * TS
		var ey := Vector2(cfg.get("tape_to", Vector2i(18, 7))) * TS
		for k in 2:
			var a := ex + Vector2(0, k * TS * 3.2)
			var b := Vector2(ey.x, a.y + 20)
			for i in 24:
				var u := lerpf(a.x, b.x, i / 24.0)
				ci.draw_rect(Rect2(Vector2(u, lerpf(a.y, b.y, i / 24.0)), Vector2(14, 5)), Color("ffd24a") if i % 2 == 0 else Color("1c1c20"))


## Non-weed work stations: a bench per pot, drawn per product so each line reads differently.
func _draw_station(ci: CanvasItem, p: Dictionary, col: Color, s: float, wilt: float) -> void:
	var c: Vector2 = p.pos
	ci.draw_rect(Rect2(c + Vector2(-22, -2), Vector2(44, 22)), Color("7a5a32"))
	ci.draw_rect(Rect2(c + Vector2(-22, -2), Vector2(44, 4)), Color("a8814a"))
	match product:
		"guns":
			if s < 0.4: # loose parts
				for i in 4:
					ci.draw_rect(Rect2(c + Vector2(-18 + i * 10, 2 + (i % 2) * 4), Vector2(7, 3)), Color("3a3a42"))
			elif s < 0.8: # rifle taking shape, a muzzle flash at the test range stage
				ci.draw_rect(Rect2(c + Vector2(-18, -2), Vector2(32, 4)), Color("2a2a30"))
				ci.draw_rect(Rect2(c + Vector2(-6, 2), Vector2(8, 8)), Color("2a2a30"))
				ci.draw_rect(Rect2(c + Vector2(-20, 0), Vector2(8, 6)), Color("6a4a2a"))
				if int(t * 5.0 + c.x) % 9 == 0 and s > 0.6:
					ci.draw_rect(Rect2(c + Vector2(14, -4), Vector2(6, 8)), Color("ffe080"))
			else: # crated
				Pal.box(ci, Rect2(c + Vector2(-16, -12), Vector2(32, 18)), Color("b08850"), 3.0, false)
				ci.draw_rect(Rect2(c + Vector2(-12, -8), Vector2(24, 3)), Color("2a2a30"))
		"cutting":
			ci.draw_rect(Rect2(c + Vector2(-16, -8), Vector2(10, 10)), Color("8a8e94")) # scales
			ci.draw_circle(c + Vector2(-11, -9), 5, Color("c8ccd2"))
			var mound := 3.0 + s * 8.0
			ci.draw_circle(c + Vector2(6, 2 - mound * 0.4), mound, Color("f4f4f0").darkened(wilt * 0.3))
			for i in int(s * 4.0):
				ci.draw_rect(Rect2(c + Vector2(-2 + i * 5, 10), Vector2(4, 5)), Color("e8eaf0"))
		"pills":
			ci.draw_rect(Rect2(c + Vector2(-16, -16), Vector2(24, 20)), Color("8a9098")) # the press
			ci.draw_rect(Rect2(c + Vector2(-16, -16), Vector2(24, 4)), Color("c8ccd2"))
			var pist := absf(sin(t * 3.0 + c.x)) * 6.0 * (1.0 if wilt < 0.5 else 0.0)
			ci.draw_rect(Rect2(c + Vector2(-8, -14 + pist), Vector2(8, 10)), Color("5a5e66"))
			var cols := [Color("e76f51"), Color("f4ead5"), Color("2a6a8a")]
			for i in 1 + int(s * 5.0):
				ci.draw_rect(Rect2(c + Vector2(10 + (i % 3) * 5, 4 + (i / 3) * 5), Vector2(4, 4)), cols[i % 3])
		_:
			for i in 1 + int(s * 3.0):
				Pal.box(ci, Rect2(c + Vector2(-18 + i * 12, -10), Vector2(11, 12)), Color("a8774a"), 2.0, false)
	if wilt > 0.5: # needs attention: a blinking red mark
		if int(t * 3.0) % 2 == 0:
			ci.draw_rect(Rect2(c + Vector2(-2, -30), Vector2(4, 10)), Color("e03030"))
			ci.draw_rect(Rect2(c + Vector2(-2, -18), Vector2(4, 4)), Color("e03030"))


func _draw_pot(ci: CanvasItem, p: Dictionary, col: Color) -> void:
	var c: Vector2 = p.pos
	if product != "weed":
		var sc := clampf(growth / 0.85, 0.08, 1.0) if (p.planted and not p.cut) else 0.0
		_draw_station(ci, p, col, sc, clampf(1.0 - p.wet / 0.2, 0.0, 1.0) if p.planted else 0.0)
		return
	ci.draw_rect(Rect2(c + Vector2(-13, 6), Vector2(26, 14)), Color("6a3a22"))
	ci.draw_rect(Rect2(c + Vector2(-13, 6), Vector2(26, 4)), Color("8a4a2a"))
	ci.draw_rect(Rect2(c + Vector2(-11, 8), Vector2(22, 3)), Color("3a2a1a").lerp(Color("2a1a10"), p.wet))
	if not p.planted:
		return
	var s := clampf(growth / 0.85, 0.08, 1.0)
	if p.cut:
		ci.draw_rect(Rect2(c + Vector2(-2, 0), Vector2(4, 8)), Color("4a7a3a"))
		return
	var wilt: float = clampf(1.0 - p.wet / 0.2, 0.0, 1.0)
	var leaf := col.lerp(Color("8a7a3a"), wilt)
	var h := 5.0 + s * 28.0
	var sway := sin(t * 1.6 + c.x) * (1.5 + wilt * 3.0) * s
	ci.draw_rect(Rect2(c + Vector2(-2 + sway * 0.5, 6 - h), Vector2(4, h)), leaf.darkened(0.2))
	var n := 1 + int(s * 4.0)
	for i in n:
		var ly := 6.0 - h * (0.25 + 0.7 * float(i) / maxf(1.0, n)) + wilt * 5.0
		var lw := 6.0 + s * 8.0
		ci.draw_rect(Rect2(c + Vector2(-lw - 1 + sway, ly), Vector2(lw, 4)), leaf)
		ci.draw_rect(Rect2(c + Vector2(1 + sway, ly - 1), Vector2(lw, 4)), leaf.lightened(0.1))
	if s > 0.6 and wilt < 0.5: # flowering buds, then shiny when ready
		var bud := Color("c070d0") if s < 0.97 else Color("f0d8f8")
		for i in 3:
			ci.draw_circle(c + Vector2(-5 + i * 5 + sway, 6 - h + 2 + (i % 2) * 5), 2.5, bud)
		if s >= 0.97 and int(t * 3.0 + c.x) % 4 == 0:
			ci.draw_rect(Rect2(c + Vector2(-8 + (int(t * 5.0 + c.x) % 16), 6 - h), Vector2(2, 2)), Color.WHITE)
	if wilt > 0.5:
		ci.draw_rect(Rect2(c + Vector2(-3, -26), Vector2(6, 6)), Color("5ab0e8", 0.6)) # a thirsty drop


## Workers are drawn in the room's y-sorted pass. Returns [[y, worker], ...].
func sorted_workers() -> Array:
	var out: Array = []
	for w in workers:
		out.append([w.pos.y + 10.0, w])
	return out


func draw_worker(ci: CanvasItem, w: Dictionary) -> void:
	var p: Vector2 = w.pos
	var busy: bool = w.task in ["water", "plant", "cut", "fix", "trim", "pack", "stack", "load", "hang"]
	var jig := Vector2(0, -1.0 if busy and int(t * 8.0) % 2 == 0 else 0.0)
	PixelPerson.draw(ci, p + jig, w.look, w.face, t * 12.0 if w.walking else 0.0, w.walking)
	var o := p + Vector2(0, -22)
	match w.carry:
		"bundle": ci.draw_rect(Rect2(o + Vector2(-6, 0), Vector2(12, 8)), Color("4a9a4a"))
		"trimmed": ci.draw_rect(Rect2(o + Vector2(-6, 0), Vector2(12, 8)), Color("6ab86a"))
		"box": Pal.box(ci, Rect2(o + Vector2(-9, -2), Vector2(18, 14)), Color("b08850"), 2.0, false)
	if w.task == "water":
		ci.draw_rect(Rect2(p + Vector2(8, -28), Vector2(8, 6)), Color("5a8ab0"))
	elif w.task == "fix":
		ci.draw_rect(Rect2(p + Vector2(-2, -50), Vector2(4, 8)), Color("ffd24a"))


func draw_fx(ci: CanvasItem) -> void:
	for f in _fx:
		ci.draw_rect(Rect2(f.pos, Vector2(3, 3)), f.col)
