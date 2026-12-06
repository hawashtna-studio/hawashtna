extends "res://scripts/demo.gd"
## Farm loop demo: plant -> wait -> harvest -> sell. Run with --farmdemo and HAW_SPEED=60.

func _field_point(o) -> Vector2:
	var p: Vector2 = main.iso_camera.cam.unproject_position(o.center())
	return p + Vector2(0, -20)

func _ready() -> void:
	await _wait(0.8)
	main.iso_camera.target_pos = Vector3(7, 0, 4)
	main.iso_camera.target_size = 9.0
	await _wait(3.0)
	var empty = null
	for o in World.objects.values():
		if o.type == "field" and Farm.is_empty(o):
			var h = main._hit_asset(_field_point(o))
			if h != null and h.get("oid", -1) == o.id:
				empty = o
				break
	print("DBG pt=", _field_point(empty), " hit=", main._hit_asset(_field_point(empty)).get("type_id", "?") if main._hit_asset(_field_point(empty)) != null else "none")
	print("DBG empty field ", empty.id if empty else -1, " coins=", GameState.coins)
	_say("١) اضغط حقل فاضي: قائمة الزراعة")
	await _tap(_field_point(empty))
	await _wait(1.0)
	print("DBG menu visible=", main.hud.plant_panel.visible)
	_say("٢) اختار ملوخية")
	var btn: Button = main.hud.plant_panel.get_child(0).get_child(0)
	await _click(btn.get_global_rect().get_center())
	await _wait(1.0)
	print("DBG planted state=", empty.state, " coins=", GameState.coins)
	_say("٣) بتكبر...")
	await _wait(3.0)
	_say("٤) جاهزة: اضغط للحصاد")
	await _wait(1.5)
	print("DBG ready=", Farm.is_ready(empty), " prog=", Farm.progress(empty))
	await _tap(_field_point(empty))
	await _wait(1.5)
	print("DBG harvested inv=", GameState.inventory, " xp=", GameState.xp, " coins=", GameState.coins)
	_say("٥) بيع الكل")
	await _click(main.hud.sell_btn.get_global_rect().get_center())
	await _wait(1.5)
	print("DBG sold coins=", GameState.coins, " inv=", GameState.inventory)
	SaveSystem.save_game()
	print("DBG saved ", FileAccess.file_exists("user://save.json"))
	get_tree().quit()
