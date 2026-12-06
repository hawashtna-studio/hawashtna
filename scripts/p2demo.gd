extends "res://scripts/demo.gd"
## Part 2 demo: orders modal (mixed states) -> deliver -> animal feed/collect.

func _ready() -> void:
	await _wait(0.8)
	main.iso_camera.target_pos = Vector3(7, 0, 4)
	main.iso_camera.target_size = 9.0
	await _wait(2.0)
	GameState.add_item("corn", 2)
	GameState.add_item("molokhia", 2)
	Orders.slots = [
		{"order": Orders.make_custom("char", {"molokhia": 2})},
		{"order": Orders.make_custom("char3", {"corn": 6})},
		{"wait_until": Orders.now() + 42.0},
	]
	Orders.changed.emit()
	print("DBG slots=", Orders.slots.size(), " deliverable=", Orders.deliverable_count())
	_say("١) طلبات أهل القرية")
	main.hud._toggle_orders()
	await _wait(3.0)
	print("DBG panel=", main.hud.orders_panel.visible, " title=", main.hud.orders_panel._title.text)
	var pr: Rect2 = main.hud.orders_panel.get_child(1).get_child(0).get_child(0).get_global_rect()
	var br: Rect2 = main.hud.bottom_bar.get_global_rect()
	print("DBG geom panel=", pr, " bar=", br, " overlap=", pr.intersects(br))
	_say("٢) سلّم الطلب الجاهز")
	await _wait(2.0)
	var card = main.hud.orders_panel._card_row.get_child(0)
	var btn: Button = card.find_children("*", "Button", true, false)[0]
	print("DBG btn=", btn.text, " disabled=", btn.disabled, " rect=", btn.get_global_rect())
	var c0: int = GameState.coins
	await _click(btn.get_global_rect().get_center())
	await _wait(1.5)
	print("DBG delivered coins ", c0, "->", GameState.coins, " xp=", GameState.xp, " deliverable=", Orders.deliverable_count())
	await _wait(1.0)
	main.hud._toggle_orders()
	await _wait(0.8)
	_say("٣) الحيوان جعان — اضغط يتغذى")
	var chick = null
	var p := Vector2.ZERO
	for o in World.objects.values():
		if o.type == "chicken":
			var pp: Vector2 = main.iso_camera.cam.unproject_position(o.center())
			var hh = main._hit_asset(pp)
			if hh != null and hh.get("oid", -1) == o.id:
				chick = o
				p = pp
				break
	await _tap(p)
	await _wait(1.0)
	print("DBG fed=", chick.state, " corn_left=", GameState.count("corn"))
	chick.state["started_at"] = Livestock.now() - 9999.0
	World.notify_changed(chick)
	await _wait(1.5)
	_say("٤) جاهز — اضغط للجمع")
	await _wait(1.5)
	await _tap(p)
	await _wait(1.5)
	print("DBG collected inv=", GameState.inventory, " xp=", GameState.xp)
	SaveSystem.save_game()
	print("DBG saved=", FileAccess.file_exists("user://save.json"))
	get_tree().quit()
