class_name PerroKeep
extends RefCounted
## What the Santo Perro story keeps outside a save: the checkpoint at the start of mission 24 (The Cistern),
## so the heist and the ending can be replayed, and which endings have been seen (the title shows four silhouettes).

const CHECKPOINT_MISSION := "m24"
const CHECKPOINT := "user://perro_cistern.json"
const SEEN := "user://perro_endings.cfg"
const ENDINGS := {"the_terrace_saint": "THE TERRACE SAINT", "the_king_of_the_perro": "THE KING OF THE PERRO", "the_ghost": "THE GHOST", "the_bookkeeper": "THE BOOKKEEPER"}


## Called when a main mission starts. Copies the save at the start of The Cistern.
static func on_start(id: String) -> void:
	if id == CHECKPOINT_MISSION and Game.is_perro() and Game.save_game():
		DirAccess.copy_absolute(ProjectSettings.globalize_path(Game.slot_path(Game.save_slot)), ProjectSettings.globalize_path(CHECKPOINT))


static func has_checkpoint() -> bool:
	return FileAccess.file_exists(CHECKPOINT)


## Starts a fresh slot from the checkpoint. False if there is none or it will not load.
static func replay() -> bool:
	if not has_checkpoint():
		return false
	var slot := Game.free_slot()
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(CHECKPOINT), ProjectSettings.globalize_path(Game.slot_path(slot))) != OK:
		return false
	return Game.load_game(slot)


static func mark_ending(id: String) -> void:
	if not ENDINGS.has(id):
		return
	var c := ConfigFile.new()
	c.load(SEEN)
	c.set_value("seen", id, true)
	c.save(SEEN)


static func seen() -> Array:
	var c := ConfigFile.new()
	c.load(SEEN)
	return ENDINGS.keys().filter(func(k): return c.get_value("seen", k, false))
