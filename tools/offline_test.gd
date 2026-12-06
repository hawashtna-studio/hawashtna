extends SceneTree
## Offline test: plant, save, rewind clock 20 min inside the save file, reload, check crop ready.
func _initialize() -> void:
	var SaveSystem = root.get_node("SaveSystem")
	var GameState = root.get_node("GameState")
	var World = root.get_node("World")
	var Farm = root.get_node("Farm")
	await process_frame
	await process_frame
	var fails := 0
	SaveSystem.delete_save()
	GameState.new_game()
	World.reset()
	var f = World.add_object("field", Vector2i(2, 2), {}, false)
	var ok1: bool = Farm.plant(f.id, "corn")
	print("T1 plant corn ok=", ok1, " coins=", GameState.coins, " ready=", Farm.is_ready(f))
	if not ok1 or Farm.is_ready(f): fails += 1
	SaveSystem.save_game()
	# simulate 20 minutes passing: rewind planted_at and last_exit_unix in the file
	var fh := FileAccess.open("user://save.json", FileAccess.READ)
	var data: Dictionary = JSON.parse_string(fh.get_as_text())
	fh.close()
	data["last_exit_unix"] = float(data["last_exit_unix"]) - 1200.0
	for od in data["world"]["objects"]:
		if od["type"] == "field":
			od["state"]["planted_at"] = float(od["state"]["planted_at"]) - 1200.0
	var fw := FileAccess.open("user://save.json", FileAccess.WRITE)
	fw.store_string(JSON.stringify(data))
	fw.close()
	# wipe live state, then load
	GameState.new_game()
	World.reset()
	var ok2: bool = SaveSystem.load_game()
	var g = World.object_at(Vector2i(2, 2))
	print("T2 load ok=", ok2, " field=", g != null, " coins=", GameState.coins, " offline_s=", int(GameState.offline_seconds))
	if not ok2 or g == null: fails += 1
	else:
		print("T3 corn ready after 20min offline (corn needs 900s): ", Farm.is_ready(g), " progress=", snappedf(Farm.progress(g), 0.01))
		if not Farm.is_ready(g): fails += 1
		var ok4: bool = Farm.harvest(g.id)
		print("T4 harvest ok=", ok4, " inv=", GameState.inventory, " xp=", GameState.xp)
		if not ok4: fails += 1
	# not-ready case: plant okra (1800s) rewound 20 min => should NOT be ready
	var h = World.add_object("field", Vector2i(6, 2), {}, false)
	GameState.add_coins(100)
	Farm.plant(h.id, "molokhia")
	h.state["planted_at"] = float(h.state["planted_at"]) - 60.0
	print("T5 molokhia 1min of 3min ready=", Farm.is_ready(h), " progress=", snappedf(Farm.progress(h), 0.01))
	if Farm.is_ready(h): fails += 1
	print("OFFLINE_TEST ", "PASS" if fails == 0 else "FAIL %d" % fails)
	quit()
