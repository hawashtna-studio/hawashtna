extends "res://scripts/demo.gd"

func _ready() -> void:
	await _wait(1.5)
	main.iso_camera.target_pos = Vector3(7, 0, 4)
	main.iso_camera.target_size = 9.0
	await _wait(1.5)
	var palm = null
	for o in World.objects.values():
		if o.type == "palm":
			palm = o
			break
	var pp: Vector2 = main.iso_camera.cam.unproject_position(palm.center())
	main.iso_camera.tapped.connect(func(pos): print("TAP signal fired at ", pos))
	print("TAP target screen=", pp, " covered=", main.hud.get_button_rect().has_point(pp))
	await _tap(pp)
	await _wait(0.6)
	print("TAP block_rect=", main.hud.get_button_rect())
	print("TAP selected=", main.selected.oid if main.selected != null else -1, " palm=", palm.id)
	get_tree().quit()
