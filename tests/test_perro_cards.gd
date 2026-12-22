extends Node
## Santo Perro story UI: redaction, reputation words, HUD hide reasons, cards play and close, choice keys 1 to 3, tags, no-timer setting.
## Run: tools/run_tests.sh test_perro_cards
var ok := true


func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)


func _ready() -> void:
	_run.call_deferred()


func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	return e


func _run() -> void:
	Game.new_game("jackson", "", false, "perro")
	check(PerroCards.redacted("due in [[nine]] days") == "due in \u2588\u2588\u2588\u2588 days", "redacted bars")
	check(PerroCards.redacted("no marks") == "no marks", "plain text untouched")
	check(PerroCards.rep_sentence() == "Who?", "starts as Who?")
	for k in PerroCards.ENDINGS:
		check(PerroCards.ENDINGS[k].lines.size() == 2, "ending lines " + k)

	var hud := Hud.new()
	add_child(hud)
	hud.hide_for("a")
	hud.hide_for("b")
	hud.show_for("a")
	check(not hud.visible, "still hidden for b")
	hud.show_for("b")
	check(hud.visible, "back when all lifted")
	hud.refresh()
	check(hud._rank_lbl.text == "Who?", "HUD shows the sentence")

	# mission card: 3 seconds, closes by itself
	var t0 := Time.get_ticks_msec()
	await PerroCards.mission(self, {"title": "Two Weeks", "chapter": 1})
	check(Time.get_ticks_msec() - t0 >= 2500, "mission card holds about 3 s")
	var t1 := Time.get_ticks_msec()
	await PerroCards.chapter(self, 3)
	check(Time.get_ticks_msec() - t1 >= 3500, "chapter card holds about 4 s")
	check(hud.visible, "HUD back after chapter card")

	# choice: key 2 picks the second option
	var step := {"do": "choice", "prompt": {"text": "Well?"}}
	var opts := [{"text": "Pay.", "style": "heart", "hint": "soft"}, {"text": "Push.", "style": "force"}, {"text": "The clipping.", "proof": "clipping"}]
	get_tree().create_timer(0.8).timeout.connect(func(): Input.parse_input_event(_key(KEY_2)))
	var pick: int = await PerroCards.choice(self, step, opts, {})
	check(pick == 1, "key 2 picks option 2, got %d" % pick)
	# timed with the setting off: no clock, key 3 works
	Settings.no_timer = true
	get_tree().create_timer(0.8).timeout.connect(func(): Input.parse_input_event(_key(KEY_3)))
	pick = await PerroCards.choice(self, {"timer": 60, "prompt": {"text": "?"}}, opts, {})
	check(pick == 2 and hud.visible, "no-timer: key 3, HUD untouched")
	Settings.no_timer = false

	# kee's page closes on a key
	get_tree().create_timer(1.0).timeout.connect(func(): Input.parse_input_event(_key(KEY_SPACE)))
	await PerroCards.kee_page(self)
	# ending card closes on a key
	get_tree().create_timer(9.0).timeout.connect(func(): Input.parse_input_event(_key(KEY_SPACE)))
	await PerroCards.ending(self, "the_ghost")
	check(hud.visible, "HUD back after ending")
	Game.delete_slot(Game.save_slot)
	print("PERRO CARDS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
