extends "res://scripts/demo.gd"

func _ctr(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func _ready() -> void:
	await _wait(0.25)
	var cam = main.iso_camera
	var ok := true
	# 1) tap in screen centre (old bug: merged rect swallowed it)
	cam.target_pos = Vector3(7, 0, 4); cam.target_size = 9.0
	await _wait(0.25)
	var palm = null
	for o in World.objects.values():
		if o.type == "palm":
			palm = o; break
	var pp: Vector2 = cam.cam.unproject_position(palm.center())
	print("T1 palm screen=", pp, " ui_hit=", main.hud.ui_hit(pp))
	cam.tapped.connect(func(q): print("T1 tapped signal ", q))
	var t0 := Time.get_ticks_msec()
	_touch(0, pp, true)
	_touch(0, pp, false)
	print("T1 tap duration ms ", Time.get_ticks_msec() - t0)
	await _wait(0.25)
	print("T1 selected=", main.selected.oid if main.selected != null else -1, " palm=", palm.id)
	# 2) pinch + drag
	if OS.get_environment("T1ONLY") != "":
		get_tree().quit()
		return
	var s0: float = cam.target_size
	await _pinch(Vector2(640, 288), 150, 420, 0.3)
	await _wait(0.25)
	print("T2 pinch size ", s0, " -> ", cam.target_size)
	var p0: Vector3 = cam.target_pos
	await _swipe(Vector2(700, 250), Vector2(500, 300), 0.3)
	await _wait(0.25)
	print("T2 drag pos ", p0, " -> ", cam.target_pos)
	# 3) barn: open by touch, select row, sell
	GameState.add_item("egg", 5); GameState.add_item("corn", 3)
	var c0: int = GameState.coins
	await _tap(_ctr(main.hud.sell_btn))
	await _wait(0.25)
	print("T3 barn visible=", main.hud.barn_panel.visible)
	var rows: Array = main.hud._barn_list.get_children()
	print("T3 rows=", rows.size())
	await _tap(_ctr(rows[0]))
	await _wait(0.25)
	print("T3 selected=", main.hud._barn_sel)
	await _shot("/tmp/tt_barn_sel.png")
	# sell-selected button = first Button in the last HBox of the panel's box
	var foot: HBoxContainer = main.hud.barn_panel.get_child(0).get_child(main.hud.barn_panel.get_child(0).get_child_count() - 1)
	await _tap(_ctr(foot.get_child(0)))
	await _wait(0.25)
	print("T3 coins ", c0, " -> ", GameState.coins, " eggs=", GameState.count("egg"), " corn=", GameState.count("corn"))
	await _tap(_ctr(main.hud.barn_panel.get_child(0).get_child(0).get_child(1)))
	await _wait(0.25)
	print("T3 barn closed=", not main.hud.barn_panel.visible)
	# 4) daily: claim by touch
	var tk: Array = Quests.daily["tasks"]
	tk[0]["progress"] = tk[0]["count"]
	Quests.changed.emit()
	var c1: int = GameState.coins
	await _tap(_ctr(main.hud.daily_btn))
	await _wait(0.25)
	print("T4 daily visible=", main.hud.daily_panel.visible)
	var claim: Button = main.hud._daily_list.get_child(0).get_child(0).get_child(1)
	await _tap(_ctr(claim))
	await _wait(0.25)
	print("T4 claimed=", Quests.daily["tasks"][0]["claimed"], " coins ", c1, " -> ", GameState.coins)
	await _shot("/tmp/tt_daily.png")
	# 5) renewal: persisted state + new day
	var saved: Dictionary = Quests.to_dict()
	var ids_old: Array = []
	for t in saved["daily"]["tasks"]: ids_old.append(t["id"])
	OS.set_environment("HAW_FAKE_DAY", "2099-01-02")
	Quests.from_dict(saved.duplicate(true))
	var ids_new: Array = []
	var prog_new := 0
	for t in Quests.daily["tasks"]:
		ids_new.append(t["id"]); prog_new += int(t["progress"]) + (1 if t["claimed"] else 0)
	print("T5 day ", saved["daily"]["day"], " -> ", Quests.daily["day"], " ids ", ids_old, " -> ", ids_new, " progress+claimed after=", prog_new)
	OS.set_environment("HAW_FAKE_DAY", "")
	Quests.from_dict(saved.duplicate(true))
	var same := true
	for i in 3:
		same = same and Quests.daily["tasks"][i]["id"] == ids_old[i]
	print("T5 same-day reload keeps tasks=", same, " claimed0=", Quests.daily["tasks"][0]["claimed"])
	get_tree().quit()
