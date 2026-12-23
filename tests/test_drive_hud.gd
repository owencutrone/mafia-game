extends Node
## Driving HUD test (Driver autoload): speedometer reads mph from car speed, wanted stars follow the pursuit,
## the camera pulls back with speed while following and returns to the chosen zoom after.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	var d := DriveHud.new()
	add_child(d)
	var car := CarPhysics.new()
	var pu := Pursuit.new()
	d.update_from(car, false, pu)
	check(not d.visible, "hidden on foot with no cops")
	car.speed = 150.0
	d.update_from(car, true, pu)
	check(d.visible and d.mph() == 60, "60 mph at 150 px/s (%d)" % d.mph())
	pu.stars = 3; pu.phase = "search"
	d.update_from(car, false, pu)
	check(d.visible and d.stars == 3 and d.phase == "search", "stars shown on foot while wanted")
	var cam: Camera2D = load("res://scripts/view/camera_controller.gd").new()
	add_child(cam)
	cam.zoom = Vector2(1, 1)
	cam.user_zoom = 1.0
	cam.follow = true
	cam.drive_speed = 300.0
	for i in 120:
		cam._speed_zoom(0.1)
	check(cam.zoom.x < 0.85 and cam.zoom.x > 0.75, "zooms out at speed (%.2f)" % cam.zoom.x)
	cam.drive_speed = 0.0
	for i in 120:
		cam._speed_zoom(0.1)
	check(absf(cam.zoom.x - 1.0) < 0.01, "returns to chosen zoom (%.2f)" % cam.zoom.x)
	if ok:
		print("test_drive_hud OK")
	get_tree().quit(0 if ok else 1)
