extends SceneTree

func _init() -> void:
	await process_frame
	change_scene_to_file("res://scenes/main.tscn")
	for i in 8:
		await process_frame
	var main = current_scene
	if main == null:
		print("NO SCENE")
		quit()
		return
	_dump(main, "")
	quit()

func _dump(n: Node, ind: String) -> void:
	if n is Sprite3D:
		var t = n.texture
		var p := ""
		if t != null and t is Texture2D:
			p = t.resource_path
		print("%s%s tex=%s pos=%s vis=%s" % [ind, n.name, p, n.global_position, n.visible])
	elif n is MeshInstance3D:
		var mm = n.material_override
		var tp := ""
		if mm is StandardMaterial3D and mm.albedo_texture != null:
			tp = mm.albedo_texture.resource_path
		print("%s%s MESH tex=%s pos=%s vis=%s" % [ind, n.name, tp, n.global_position, n.visible])
	elif n is AnimatedSprite3D:
		print("%s%s ANIM pos=%s" % [ind, n.name, n.global_position])
	for c in n.get_children():
		_dump(c, ind + " ")
