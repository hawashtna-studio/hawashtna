extends SceneTree

func _init() -> void:
	await process_frame
	change_scene_to_file("res://scenes/main.tscn")
	for i in 8:
		await process_frame
	var main = current_scene
	var cam: Camera3D = null
	for n in main.find_children("*", "Camera3D", true, false):
		cam = n
		break
	print("cam=", cam)
	main.iso_camera.target_pos = Vector3(11.5, 0, 11.2)
	main.iso_camera.target_size = 3.0
	for i in 3:
		await process_frame
	for a in main.assets:
		var n = a.node
		if n is Sprite3D and n.texture != null:
			var p: Vector2 = cam.unproject_position(n.global_position)
			print("PROJ %-30s pos=%s center=(%d,%d)" % [n.texture.resource_path, n.global_position, p.x, p.y])
	quit()
