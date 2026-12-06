extends "res://scripts/demo.gd"

func _ready() -> void:
	await _wait(0.8)
	main.iso_camera.target_pos = Vector3(main.nest_cell.x + 0.5, 0, main.nest_cell.y + 0.5)
	main.iso_camera.target_size = 3.0
	await _wait(0.6)
	var ch = null
	for o in World.objects.values():
		if o.type == "chicken":
			ch = o
			break
	ch.state["started_at"] = Livestock.now() - 9999.0
	World.notify_changed(ch)
	await _wait(4.2)
	print("DBG nest=", main.nest_cell, " egg_vis=", main.egg_node.visible)
	await _shot("/tmp/shot.png")
	await _wait(0.2)
	get_tree().quit()
