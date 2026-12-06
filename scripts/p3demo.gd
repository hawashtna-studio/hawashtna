extends "res://scripts/demo.gd"
## Part 3 demo: 10x10 start, quest tracker, plant advances quest, expand button.

func _ready() -> void:
	await _wait(0.8)
	main.iso_camera.target_pos = Vector3(9.5, 0, 9.5)
	main.iso_camera.target_size = 5.0
	await _wait(2.5)
	var q: Dictionary = Quests.current()
	print("DBG quest=", q.get("id", ""), " ", q.get("text_ar", ""), " prog=", Quests.progress, "/", q.get("count", 0))
	print("DBG unlocked=", World.unlocked, " objects=", World.objects.size(), " next_exp=", World.next_expansion())
	print("DBG expand_btn=", main.hud.expand_btn.text.replace("\n", " | "), " disabled=", main.hud.expand_btn.disabled)
	print("DBG bar size=", main.hud.bottom_bar.size, " kids=", main.hud.bottom_bar.get_child_count())
	for b in main.hud.bottom_bar.get_children():
		print("DBG  btn=", b.text.replace("\n", " "), " rect=", b.get_global_rect(), " vis=", b.visible)
	_say("١) البداية ١٠×١٠ + المهمة على الشمال")
	await _wait(2.0)
	var empty = null
	for o in World.objects.values():
		if o.type == "field" and Farm.is_empty(o):
			empty = o
			break
	if empty != null:
		var p: Vector2 = main.iso_camera.cam.unproject_position(empty.center())
		await _tap(p)
		await _wait(0.8)
		_say("٢) ازرع ملوخية")
		await _wait(0.8)
		var btn: Button = main.hud.plant_panel.get_child(0).get_child(0)
		await _click(btn.get_global_rect().get_center())
		await _wait(1.2)
	print("DBG after plant quest=", Quests.current().get("id", "done"), " prog=", Quests.progress, " coins=", GameState.coins)
	print("DBG quest_label=", main.hud.quest_label.text)
	_say("٣) المهمة اتقدمت")
	await _wait(2.0)
	(load("res://core/economy.gd")).earn(400)
	GameState.level = 2
	GameState.coins_changed.emit()
	await _wait(1.0)
	print("DBG expand_btn now=", main.hud.expand_btn.text.replace("\n", " | "), " disabled=", main.hud.expand_btn.disabled)
	_say("٤) وسّع الأرض")
	await _wait(1.5)
	await _click(main.hud.expand_btn.get_global_rect().get_center())
	await _wait(1.5)
	print("DBG expanded step=", World.expansion_step, " unlocked=", World.unlocked, " coins=", GameState.coins, " caption=", main.hud.caption.text)
	_say("٥) الأرض اتوسعت: " + str(World.unlocked))
	await _wait(2.5)
	SaveSystem.save_game()
	print("DBG saved=", FileAccess.file_exists("user://save.json"))
	get_tree().quit()
