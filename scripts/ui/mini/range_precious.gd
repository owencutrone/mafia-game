class_name RangePrecious
extends RefCounted
## Santo Perro, mission 5: six shots at Mr. Fish's targets with Precious. One lane of the gun range.
## It is a first try, so any result carries the story on.


static func play_mission(parent: Node, cfg: Dictionary) -> Dictionary:
	var r: Dictionary = await RangeGame.play(parent, {"kind": "paper", "title": "OUT BACK AT MR. FISH'S",
		"tip": "Walk up to the line (W), aim with the mouse, click to fire. Six shots.", "shots": int(cfg.get("shots", 6))})
	return {"ok": int(r.hits) >= 3, "why": "You hit %d of %d." % [int(r.hits), int(r.shots)], "flags": {"precious_hits": int(r.hits)}}
