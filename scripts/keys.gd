class_name Keys
## Rebindable city controls. Defaults here; the player's choices live in Settings.binds (saved in settings.cfg).
## Use Keys.held("forward"), Keys.pressed(event, "enter"), Keys.name_of("handbrake") for text.

const ACTIONS := [
	["forward", "Accelerate / walk up", KEY_W],
	["back", "Brake, reverse / walk down", KEY_S],
	["left", "Steer / walk left", KEY_A],
	["right", "Steer / walk right", KEY_D],
	["handbrake", "Handbrake (drift)", KEY_SPACE],
	["enter", "Enter a door / talk", KEY_E],
	["vehicle", "Get out / get in the car", KEY_F],
]


static func code(action: String) -> int:
	var b: Dictionary = Settings.binds
	if b.has(action):
		return int(b[action])
	for a in ACTIONS:
		if a[0] == action:
			return a[2]
	return KEY_NONE


static func held(action: String) -> bool:
	return Input.is_physical_key_pressed(code(action) as Key)


static func pressed(event: InputEvent, action: String) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == code(action)


static func name_of(action: String) -> String:
	var c := code(action)
	if c == KEY_SPACE:
		return "Space"
	return OS.get_keycode_string(c as Key)


## Bind a key; any other action using that key swaps to the old key of this one so nothing is left doubled.
static func rebind(action: String, key: int) -> void:
	var old := code(action)
	for a in ACTIONS:
		if a[0] != action and code(a[0]) == key:
			Settings.binds[a[0]] = old
	Settings.binds[action] = key
	Settings.save()


static func reset() -> void:
	Settings.binds.clear()
	Settings.save()
