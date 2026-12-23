class_name Coach
## One-time contextual tips (no long tutorial text). Each key shows once per save, as a HUD news toast.
## Settings.tips (default true) can switch them off.

const TIPS := {
	"city": "WASD to drive, Space to handbrake-drift, F to get in or out of your car, E at a door to go in. Follow the gold marker for your job.",
	"room": "WASD to walk, E to talk to the person next to you. Walk out the door to leave.",
	"phone": "The phone (P) has your jobs, contacts and money apps.",
	"biz": "Buy stock, sell it, end the day. More tabs open as your outfit grows.",
	"fight": "FIGHT: WASD move, mouse aims, click shoots, R reloads, E dodges. Use the crates for cover.",
	"chase": "CHASE: WASD steers, Shift is a handbrake drift. Stay on the road and shake them.",
	"map": "T shows the territory map. H shows every control, with search.",
}


## Show the tip for key once. Returns true if it was shown.
static func once(key: String, hud: Node) -> bool:
	if not TIPS.has(key) or hud == null or not hud.has_method("show_news"):
		return false
	var seen: Dictionary = Game.facts.get("coach_seen", {})
	if seen.has(key):
		return false
	seen[key] = true
	Game.facts.coach_seen = seen
	hud.show_news("Tip: " + TIPS[key])
	return true


## Same tips for scenes that have no HUD: a line at the bottom of `parent` (a CanvasLayer or Control) that fades after a few seconds.
static func banner(parent: Node, key: String, pos: Vector2, secs := 9.0) -> bool:
	if not TIPS.has(key):
		return false
	var seen: Dictionary = Game.facts.get("coach_seen", {})
	if seen.has(key):
		return false
	seen[key] = true
	Game.facts.coach_seen = seen
	var l := Retro.label(TIPS[key], 18, Retro.TEXT, true)
	l.position = pos
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 5)
	parent.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(secs)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(l.queue_free)
	return true
