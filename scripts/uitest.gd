extends "res://scripts/demo.gd"
## UI fixes test: modal blocks world taps, caption hides, ✕ closes, badge count.

func _ready() -> void:
	await _wait(0.8)
	main.iso_camera.target_pos = Vector3(7, 0, 4)
	main.iso_camera.target_size = 9.0
	await _wait(2.0)
	GameState.add_item("molokhia", 2)
	Orders.slots = [{"order": Orders.make_custom("char", {"molokhia": 2})},
		{"order": Orders.make_custom("char3", {"corn": 6})},
		{"wait_until": Orders.now() + 42.0}]
	Orders.changed.emit()
	main.hud._toggle_orders()
	await _wait(1.0)
	var n0: int = World.objects.size()
	print("T1 panel=", main.hud.orders_panel.visible, " caption=", main.hud.caption.visible)
	var r: Rect2 = main.hud.get_button_rect()
	print("T2 block rect covers screen=", r.has_point(Vector2(640, 300)) and r.has_point(Vector2(5, 5)))
	await _tap(Vector2(640, 300))
	await _wait(0.5)
	print("T3 tap in panel: selected=", main.selected, " objects ", n0, "->", World.objects.size(), " placing=", main.placing)
	var close: Button = main.hud.orders_panel.find_children("*", "Button", true, false)[0]
	await _click(close.get_global_rect().get_center())
	await _wait(0.8)
	print("T4 closed=", not main.hud.orders_panel.visible, " caption=", main.hud.caption.visible)
	var palm = null
	for o in World.objects.values():
		if o.type == "palm":
			palm = o
			break
	var pp: Vector2 = main.iso_camera.cam.unproject_position(palm.center())
	await _tap(pp)
	await _wait(0.5)
	print("T5 world tap again: selected_oid=", main.selected.oid if main.selected != null else -1, " palm_oid=", palm.id)
	main.hud.show_shop()
	await _wait(0.8)
	print("T6 shop open=", main.hud.shop_panel.visible, " blocks=", main.hud.get_button_rect().has_point(Vector2(640, 240)))
	var before = main.selected
	await _tap(Vector2(640, 240))
	await _wait(0.5)
	print("T7 tap on shop panel: selected_unchanged=", main.selected == before)
	main.hud.hide_shop()
	SaveSystem.save_game()
	get_tree().quit()
