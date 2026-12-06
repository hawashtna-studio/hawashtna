extends "res://scripts/demo.gd"
## Step 4 check: print net/edge data + counts, save (fresh) or just verify (loaded).
func _ready() -> void:
	await _wait(1.0)
	main.iso_camera.target_pos = Vector3(7, 0, 4)
	main.iso_camera.target_size = 9.0
	await _wait(2.5)
	var ec := 0
	for a in main.assets:
		if a.get("edge", false):
			ec += 1
	print("DBG road=", World.net.road.size(), " canal=", World.net.canal.size(), " bridge=", World.net.bridge.size(), " edges=", World.edges.size(), " edge_sprites=", ec)
	if OS.get_cmdline_user_args().has("--s4save"):
		SaveSystem.save_game()
		print("DBG saved=", FileAccess.file_exists("user://save.json"))
	await _wait(6.0)
	get_tree().quit()
