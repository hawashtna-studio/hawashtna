extends "res://scripts/demo.gd"

func _ready() -> void:
	Input.emulate_mouse_from_touch = false
	await _wait(1.5)
	main.iso_camera.target_pos = Vector3(7, 0, 4)
	main.iso_camera.target_size = 9.0
	await _wait(1.2)
	var palm = null
	for o in World.objects.values():
		if o.type == "palm":
			palm = o
			break
	var pp: Vector2 = main.iso_camera.cam.unproject_position(palm.center())
	await _tap(pp)
	await _wait(0.5)
	print("U1 world tap selected=", main.selected.oid if main.selected != null else -1, " palm=", palm.id)
	await _tap(main.hud.shop_btn.get_global_rect().get_center())
	await _wait(0.6)
	print("U2 shop btn -> panel=", main.hud.shop_panel.visible)
	await _tap(main.hud.orders_btn.get_global_rect().get_center())
	await _wait(0.6)
	print("U3 orders btn -> panel=", main.hud.orders_panel.visible, " caption=", main.hud.caption.visible)
	await _tap(main.hud.orders_btn.get_global_rect().get_center())
	await _wait(0.6)
	print("U4 orders btn again -> panel=", main.hud.orders_panel.visible)
	await _tap(main.hud.button.get_global_rect().get_center())
	await _wait(0.4)
	print("U5 center btn ok (no crash)")
	get_tree().quit()
