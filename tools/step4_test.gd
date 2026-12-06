extends SceneTree
## Step 4 test: roads / canal / bridges / fences+walls live in World and survive save+load.
func _initialize() -> void:
	var SaveSystem = root.get_node("SaveSystem")
	var World = root.get_node("World")
	await process_frame
	await process_frame
	var fails := 0
	SaveSystem.delete_save()
	World.reset()
	for z in range(8, 12):
		World.net.road[Vector2i(5, z)] = true
	for x in range(3, 7):
		World.net.canal[Vector2i(x, 14)] = true
	World.net.bridge[Vector2i(5, 14)] = true
	World.edges["fence|4|9"] = {"x": true, "z": false, "gx": false, "gz": false}
	World.edges["wall|6|6"] = {"x": true, "z": true, "gx": false, "gz": false}
	World.add_object("palm", Vector2i(9, 3), {}, false)
	print("BEFORE road=", World.net.road.size(), " canal=", World.net.canal.size(), " bridge=", World.net.bridge.size(), " edges=", World.edges.size())
	SaveSystem.save_game()
	World.reset()
	print("AFTER reset road=", World.net.road.size(), " edges=", World.edges.size())
	if World.net.road.size() != 0 or World.edges.size() != 0: fails += 1
	var ok: bool = SaveSystem.load_game()
	print("T1 load ok=", ok)
	if not ok: fails += 1
	var ok2: bool = World.net.road.has(Vector2i(5, 10)) and World.net.canal.has(Vector2i(3, 14)) and World.net.bridge.has(Vector2i(5, 14))
	var ok3: bool = World.edges.has("fence|4|9") and World.edges["wall|6|6"]["z"] == true
	var ok4: bool = World.objects.size() == 1
	print("T2 roads/canal/bridge back=", ok2, " T3 fences/walls back=", ok3, " T4 objects back=", ok4)
	print("T5 counts road=", World.net.road.size(), " canal=", World.net.canal.size(), " bridge=", World.net.bridge.size(), " edges=", World.edges.size())
	if not ok2: fails += 1
	if not ok3: fails += 1
	if not ok4: fails += 1
	print("STEP4 RESULT ", "PASS" if fails == 0 else "FAIL %d" % fails)
	quit()
