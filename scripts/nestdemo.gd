extends "res://scripts/demo.gd"

func _ready() -> void:
	await _wait(0.8)
	print("DBG nest_cell=", main.nest_cell, " egg_node=", main.egg_node != null)
	main.iso_camera.target_pos = Vector3(main.nest_cell.x + 0.5, 0, main.nest_cell.y + 0.5)
	main.iso_camera.target_size = 3.2
	await _wait(1.5)
	print("DBG egg_vis0=", main.egg_node.visible)
	var ch = null
	for o in World.objects.values():
		if o.type == "chicken":
			ch = o
			break
	ch.state["started_at"] = Livestock.now() - 9999.0
	World.notify_changed(ch)
	await _wait(2.5)
	print("DBG ready=", Livestock.is_ready(ch), " egg_vis1=", main.egg_node.visible)
	var npos: Vector3 = main.nest_a.node.global_position
	var epos: Vector3 = main.egg_node.global_position
	var av = main.views.get(ch.id, null)
	var cpos: Vector3 = av.node.global_position if av != null else Vector3.ZERO
	print("DBG npos=", npos, " epos=", epos, " cpos=", cpos)
	print("DBG nscr=", main.iso_camera.cam.unproject_position(npos), " escr=", main.iso_camera.cam.unproject_position(epos), " cscr=", main.iso_camera.cam.unproject_position(cpos))
	print("DBG actor=", (main.views[ch.id]["actor"].position if main.views.has(ch.id) else "none"))
	print("DBG nest_off=", main.nest_a.node.offset, " px=", main.nest_a.node.pixel_size, " wh=", main.nest_a.wh, " ww=", main.nest_a.ww)
	_say("البيضة في العش")
	await _wait(2.0)
	main._tap_nest()
	print("DBG egg_inv=", int(GameState.inventory.get("egg", 0)), " egg_vis2=", main.egg_node.visible)
	await _wait(1.5)
	print("DBG done")
	get_tree().quit()
