extends "res://scripts/demo.gd"

func _mill():
	for o in World.objects.values():
		if o.type == "mill":
			return o
	return null

func _ready() -> void:
	await _wait(0.3)
	GameState.coins = 20000
	GameState.level = 10
	main.begin_place("mill")
	print("M1 before expand: placing='", main.placing, "' caption=", main.hud.caption.text)
	print("M1b expand1 msg='", World.expand(), "'")
	main.begin_place("mill")
	print("M1c after exp1 placing='", main.placing, "' caption=", main.hud.caption.text)
	print("M1d expand2 msg='", World.expand(), "'")
	main.begin_place("mill")
	print("M1e after exp2 placing='", main.placing, "' caption=", main.hud.caption.text)
	print("M1f expand3 msg='", World.expand(), "' unlocked=", World.unlocked)
	await _wait(0.5)
	var spot = World.find_free_spot("mill")
	main.begin_place("mill")
	print("M2 spot=", spot, " placing=", main.placing)
	main.iso_camera.target_pos = Vector3(spot.x + 1.0, 0, spot.y + 1.0)
	main.iso_camera.target_size = 6.0
	await _wait(0.5)
	var c0: int = GameState.coins
	var sp: Vector2 = main.iso_camera.cam.unproject_position(Vector3(spot.x + 1.5, 0, spot.y + 1.5))
	main.on_tap(sp)
	await _wait(0.3)
	var m = _mill()
	print("M3 placed=", m != null, " coins ", c0, "->", GameState.coins)
	Quests.daily["tasks"][0] = {"id": "d_grind", "text_ar": "x", "event": "grind", "count": 1, "coins": 45, "xp": 12, "progress": 0, "claimed": false}
	main.on_animal_tap(m)
	print("M4 no corn state=", m.state)
	GameState.add_item("corn", 2)
	main.on_animal_tap(m)
	print("M5 fed=", m.state, " corn=", GameState.count("corn"))
	m.state["started_at"] = Livestock.now() - 9999.0
	main.on_animal_tap(m)
	print("M6 flour=", GameState.count("flour"), " grind=", Quests.daily["tasks"][0]["progress"])
	GameState.add_item("corn", 2)
	main.on_animal_tap(m)
	var st: float = float(m.state["started_at"])
	SaveSystem.save_game()
	World.reset()
	var ok: bool = SaveSystem.load_game()
	var m2 = _mill()
	print("M7 load=", ok, " mill=", m2 != null, " same_start=", m2 != null and absf(float(m2.state.get("started_at", 0)) - st) < 0.01)
	main.iso_camera.target_pos = Vector3(spot.x + 1.0, 0, spot.y + 1.0)
	await _wait(0.3)
	get_tree().quit()
