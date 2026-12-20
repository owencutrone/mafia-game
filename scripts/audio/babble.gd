class_name Babble
extends Node
## Plays a short voiced blip per letter while dialogue types out (Animal Crossing style).
## The blip sound is synthesized from the person's row in Voices, so no audio files. Goes through
## the Effects bus; Settings.babble turns it off. Timing follows the text speed setting.

const RATE := 22050
const INSTANT_CPS := 26.0     ## at "Instant" text speed, a short burst plays instead of nothing
const INSTANT_MAX_LETTERS := 14
static var _cache := {}

var _player := AudioStreamPlayer.new()
var _id := ""
var _letters: Array = []      ## [time, semitones] for each blip still to play
var _t := 0.0
var _next := 0
var _last := -1.0


func _ready() -> void:
	_player.bus = "Effects" if AudioServer.get_bus_index("Effects") != -1 else "Master"
	_player.max_polyphony = 3
	add_child(_player)


func speak(id: String, text: String, cps: float) -> void:
	stop()
	if not Settings.babble or not Voices.has(id):
		return
	_id = id
	var v: Dictionary = Voices.of(id)
	var instant: bool = cps <= 0.0
	var rate: float = INSTANT_CPS if instant else cps
	var skip: int = maxi(1, int(v.skip))
	var pat: Array = v.pattern
	var n := 0          ## letter counter (voiced letters only)
	var t := 0.0
	var gap: float = v.ms / 1000.0 * 0.6
	var last_t := -10.0
	for i in text.length():
		var ch := text[i]
		t += 1.0 / rate
		var is_letter := ch.to_lower() != ch.to_upper() or ch.is_valid_int()
		if ch in ",;:":
			t += 0.12 / maxf(rate / 45.0, 0.5)
		elif ch in ".!?":
			t += 0.25 / maxf(rate / 45.0, 0.5)
		if not is_letter:
			continue
		n += 1
		if n % skip != 0 or t - last_t < gap:
			continue
		var code := ch.unicode_at(0)
		var semis: float = float(pat[n % pat.size()]) + ((float((code * 7919) % 13) / 6.0) - 1.0) * v.jitter
		if ch != ch.to_lower():
			semis += 2.0                 # capitals pop up a little
		if i + 1 < text.length() and text[i + 1] == "?":
			semis += 3.0
		_letters.append([t, semis])
		last_t = t
		if instant and _letters.size() >= INSTANT_MAX_LETTERS:
			break
	_t = 0.0
	_next = 0
	set_process(true)


func stop() -> void:
	_letters = []
	_next = 0
	_player.stop()
	set_process(false)


func _process(delta: float) -> void:
	_t += delta
	while _next < _letters.size() and _letters[_next][0] <= _t:
		if _t - _letters[_next][0] < 0.15:    # skip blips we fell behind on
			_blip(_letters[_next][1])
		_next += 1
	if _next >= _letters.size():
		set_process(false)


func _blip(semis: float) -> void:
	var v: Dictionary = Voices.of(_id)
	_player.stream = stream_for(_id)
	_player.pitch_scale = pow(2.0, semis / 12.0)
	_player.volume_db = linear_to_db(maxf(v.vol, 0.05)) - 9.0
	_player.play()


## The person's blip as a 16-bit mono WAV, built once.
static func stream_for(id: String) -> AudioStreamWAV:
	if _cache.has(id):
		return _cache[id]
	var v: Dictionary = Voices.of(id)
	var n: int = int(v.ms / 1000.0 * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var lp := 0.0
	var alpha: float = 0.12 + 0.85 * v.bright
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var wave: int = Voices.W[v.wave]
	for i in n:
		var t := float(i) / RATE
		var u := float(i) / n
		var f: float = v.hz * pow(2.0, v.glide * u / 12.0) * (1.0 + sin(TAU * v.vib * t) * 0.03 * (1.0 if v.vib > 0.0 else 0.0))
		phase = fmod(phase + f / RATE, 1.0)
		var s := 0.0
		match wave:
			0: s = sin(TAU * phase)
			1: s = 4.0 * absf(phase - 0.5) - 1.0
			2: s = 1.0 if phase < 0.5 else -1.0
			3: s = 2.0 * phase - 1.0
			4: s = 1.0 if phase < 0.25 else -1.0
			5: s = sin(TAU * phase + 2.2 * sin(TAU * phase * 2.0 + 0.5) * (1.0 - u))
		s = s * (1.0 - v.air) + rng.randf_range(-1.0, 1.0) * v.air
		lp += alpha * (s - lp)
		var env := minf(t / 0.005, 1.0) * pow(1.0 - u, 1.4)
		data.encode_s16(i * 2, int(clampf(lp * env * 0.8, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	_cache[id] = w
	return w
