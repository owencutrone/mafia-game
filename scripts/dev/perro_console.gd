class_name PerroConsole
extends CanvasLayer
## Debug console for Santo Perro (from Owen's Engineering Bible, section 37). Only with --dev or MADEMAN_DEV=1, never for players.
## The ` key (left of 1) opens it. Type help. run() works without a screen, so bots and tests can use it too.

const HELP := """mission <id> [step]   jump to a mission      win / lose   end this step
state   where the story is                     go <place> [room]   be there now
choice <key> <value>   remember a choice       flag <name> [false]
proof <clipping|silence|ball>                  style <force|finesse|heart> <n>
money <n>   time <hour>   day <n>   help"""

var _out := Retro.label("", 16)
var _in := LineEdit.new()


static func allowed() -> bool:
	return OS.get_cmdline_user_args().has("--dev") or OS.get_cmdline_args().has("--dev") or OS.get_environment("MADEMAN_DEV") == "1"


func _ready() -> void:
	layer = 100
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var p := Retro.panel()
	p.position = Vector2(20, 120)
	add_child(p)
	var col := VBoxContainer.new()
	p.add_child(col)
	_out.custom_minimum_size = Vector2(760, 0)
	_out.text = HELP
	col.add_child(_out)
	_in.text_submitted.connect(func(t: String):
		_in.clear()
		_out.text = "> %s\n%s" % [t, run(t)]
		if Missions.take_move():
			get_tree().paused = false # this console goes away with the old scene
			Missions.leave(get_tree()))
	col.add_child(_in)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_QUOTELEFT:
		visible = not visible
		get_tree().paused = visible
		if visible:
			_in.grab_focus()
		get_viewport().set_input_as_handled()


## Runs one command and says what happened.
static func run(line: String) -> String:
	var a := line.strip_edges().split(" ", false)
	if a.is_empty():
		return ""
	var n := a.size()
	var s := Missions.st()
	match a[0]:
		"help":
			return HELP
		"state":
			return "%s step %d %s\ndone %s\nstyle %s  proofs %s\nflags %s" % [s.mission if s.mission != "" else "no mission", int(s.step), JSON.stringify(Missions.step()).left(160), s.done, s.style, s.proofs, s.flags]
		"mission" when n > 1:
			if not Missions.all().has(a[1]):
				return "No mission %s. There are: %s" % [a[1], ", ".join(Missions.all().keys())]
			s.parked = {}
			s.done.erase(a[1])
			Missions.start(a[1])
			if n > 2:
				Missions._goto(clampi(int(a[2]), 0, Missions.mission(a[1]).steps.size() - 1))
			return "On %s, step %d." % [s.mission, int(s.step)]
		"win", "lose":
			return "Played: %s. Now on %s step %d." % [Missions.sim_step(0, a[0] == "win"), s.mission, int(s.step)]
		"go" when n > 1:
			if not City.PLACE_DEFS.has(a[1]):
				return "No place %s." % a[1]
			Missions.apply({"at": {"place": a[1], "room": a[2] if n > 2 else ""}})
			return "Going to %s." % City.PLACE_DEFS[a[1]].name
		"choice" when n > 2:
			Missions.apply({"flags": {a[1]: a[2]}})
			return "%s = %s" % [a[1], a[2]]
		"flag" when n > 1:
			Missions.apply({"flags": {a[1]: n < 3 or a[2] != "false"}})
			return "%s = %s" % [a[1], Missions.flag(a[1])]
		"proof" when n > 1:
			if not Missions.PROOFS.has(a[1]):
				return "Proofs are: %s" % ", ".join(Missions.PROOFS.keys())
			Missions.apply({"proof": a[1]})
			return "Proofs: %s" % [s.proofs]
		"style" when n > 2:
			if not a[1] in Missions.STYLES:
				return "Styles are: %s" % ", ".join(Missions.STYLES)
			s.style[a[1]] = int(a[2])
			return "%s" % [s.style]
		"money" when n > 1:
			Game.money = maxi(0, int(a[1]))
			Game.changed.emit()
			return "$%d" % Game.money
		"time" when n > 1:
			Game.facts.hour = clampf(float(a[1]), 0.0, 23.9)
			return "It is %s o'clock." % a[1]
		"day" when n > 1:
			s.story_day = int(a[1])
			return Missions.day_label()
	return "Unknown or incomplete: %s. Type help." % line
