class_name SideRange
extends RefCounted
## Santo Perro side mission "Fish's Babies": the first six rounds through Sweetheart. Any result carries the story on.


static func play_mission(parent: Node, cfg: Dictionary) -> Dictionary:
	var r: Dictionary = await RangeGame.play(parent, {"kind": "paper", "title": "SWEETHEART", "tip": "She whispers. Walk up to the line (W), aim with the mouse, click to fire.", "shots": int(cfg.get("shots", 6))})
	return {"ok": true, "why": "You hit %d of %d." % [int(r.hits), int(r.shots)], "flags": {"sweetheart_hits": int(r.hits)}}
