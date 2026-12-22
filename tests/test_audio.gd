extends Node
## Audio test: run as a Driver autoload in a copy of the repo (like test_help_settings.gd).
## Every sound file must load; every public Audio call must run without errors; loops must clean up.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	for dir in ["sfx", "ambience", "music"]:
		for f in DirAccess.get_files_at("res://assets/audio/" + dir):
			if f.ends_with(".ogg"):
				check(ResourceLoader.exists("res://assets/audio/%s/%s" % [dir, f]), "imported: %s/%s" % [dir, f])
	# unknown names must be silent no-ops, not errors
	Audio.play_sfx("does_not_exist")
	Audio.play_music("nope")
	Audio.set_district("ZZ")
	# Santo Perro scene beds: every place maps to a mood whose file exists; unknown places stay silent
	check(Audio.bed_for_place("barbershop") == "warm" and Audio.bed_for_place("funeral_home") == "sacred", "bed_for_place maps")
	check(Audio.bed_for_place("nowhere") == "", "unknown place has no bed")
	for mood in Audio.BED_OF:
		check(ResourceLoader.exists("res://assets/audio/music/bed_%s.ogg" % mood), "bed file %s" % mood)
	Audio.scene_place("warehouse"); check(Audio.bed_name() == "tense", "scene_place sets bed")
	Audio.scene_end(); check(Audio.bed_name() == "", "scene_end clears bed")
	for fn in ["menu_confirm", "menu_back", "menu_error", "tab_switch", "pickup", "car_door", "engine_start", "tire_screech", "explosion", "glass_break", "ricochet", "swing", "dry_fire", "reload_start", "reload_done", "clippers", "church_bell", "crowd_cheer", "heartbeat", "sizzle", "monitor_beep"]:
		check(Audio.has_method(fn), "Audio.%s exists" % fn); Audio.call(fn)
	for k in ["pistol", "revolver", "shotgun", "tommy", "rifle"]:
		Audio.gunshot(k)
	for fn in ["job_success", "job_fail", "popup", "ui_open", "ui_close", "letter_home", "letter_seal", "cash", "phone_ring",
			"reward", "bad", "step", "hit", "punch", "body_fall", "cash_count", "payday", "buy", "sell", "bad_batch",
			"light_flicker", "water_plants", "scissors", "box_tape", "crate_stack", "van_load", "van_drive_off",
			"slots_spin", "slots_win", "roulette", "chips", "cards_shuffle", "card_deal", "casino_big_win",
			"tell_breath", "tell_tap", "tell_cue", "poker_knock", "bus_travel"]:
		check(Audio.has_method(fn), "Audio.%s exists" % fn)
		Audio.call(fn)
	for t in ["title", "city", "chase"]:
		Audio.play_music(t)
	Audio.set_heat(90.0); await get_tree().process_frame
	Audio.set_heat(0.0); Audio.set_heat(500.0)
	check(Audio._heat_want <= -13.0 and Audio._heat_want >= -60.0, "heat layer volume in range")
	Audio.casino_on(); Audio.casino_on()
	check(Audio._loops.size() == 1, "casino loop not duplicated")
	Audio.casino_off()
	check(Audio._loops.is_empty(), "casino loop removed")
	Audio.alarm_start(); Audio.alarm_stop()
	Audio.heist_start(); Audio.set_heist_intensity(2.0); Audio.heist_end()
	for tod in ["night", "dawn", "day"]:
		Audio.set_time_of_day(tod)
	await get_tree().create_timer(0.5).timeout
	get_tree().quit(0 if ok else 1)
