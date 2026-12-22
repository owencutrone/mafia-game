class_name Coach
## One-time contextual tips (no long tutorial text). Each key shows once per save, as a HUD news toast.
## Settings.tips (default true) can switch them off.

const TIPS := {
	"city": "WASD to drive. Click a place to be driven there. Follow the gold marker for your job.",
	"room": "WASD to walk, E to talk to the person next to you. Walk out the door to leave.",
	"phone": "The phone (P) has your jobs, contacts and money apps.",
	"biz": "Buy stock, sell it, end the day. More tabs open as your outfit grows.",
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
