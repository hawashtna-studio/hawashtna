extends "res://scripts/demo.gd"
## Shop demo: open shop -> buy palm -> place on ground. Run with --shopdemo.

func _find_free(type_id: String) -> Vector2i:
	for z in range(2, 19):
		for x in range(1, 19):
			var c := Vector2i(x, z)
			if World.can_place(type_id, World.origin_for_tap(type_id, c)):
				return c
	return Vector2i(-1, -1)

func _ready() -> void:
	await _wait(0.8)
	main.iso_camera.target_pos = Vector3(7, 0, 4)
	main.iso_camera.target_size = 9.0
	await _wait(2.5)
	_say("١) اضغط المتجر")
	await _wait(1.0)
	await _click(main.hud.shop_btn.get_global_rect().get_center())
	await _wait(1.2)
	print("DBG shop visible=", main.hud.shop_panel.visible, " coins=", GameState.coins)
	_say("٢) اختار نخلة (٣٠ عملة)")
	await _wait(1.2)
	var grid: GridContainer = main.hud.shop_body.get_child(1)
	var ids: Array = main.hud.shop_available()
	var idx: int = ids.find("palm")
	var btn: Button = grid.get_child(idx)
	await _click(btn.get_global_rect().get_center())
	await _wait(1.0)
	print("DBG placing=", main.placing, " coins=", GameState.coins, " shop=", main.hud.shop_panel.visible)
	_say("٣) اضغط على الأرض لبناء النخلة")
	await _wait(1.2)
	var c := _find_free("palm")
	var p: Vector2 = main.iso_camera.cam.unproject_position(World.cell_to_world(c))
	await _tap(p)
	await _wait(1.2)
	var n := 0
	for o in World.objects.values():
		if o.type == "palm":
			n += 1
	print("DBG palms=", n, " coins=", GameState.coins, " placed_at=", c, " views=", main.views.size())
	_say("٤) النخلة اتبنت — %d عملة" % GameState.coins)
	await _wait(1.5)
	SaveSystem.save_game()
	print("DBG saved=", FileAccess.file_exists("user://save.json"))
	get_tree().quit()
