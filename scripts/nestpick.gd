extends "res://scripts/demo.gd"

func _ready() -> void:
	await _wait(0.8)
	var cells := [Vector2i(9, 13), Vector2i(10, 13), Vector2i(11, 13), Vector2i(12, 13), Vector2i(13, 11), Vector2i(9, 11)]
	for c in cells:
		main.add_asset("nest", c)
		print("PICK ", c, " occupied=", World.object_at(c) != null)
		var l := Label3D.new()
		l.text = "%d,%d" % [c.x, c.y]
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.pixel_size = 0.008
		l.font = UiFont.get_font()
		l.font_size = 48
		l.position = Vector3(c.x + 0.5, 0.75, c.y + 0.5)
		main.add_child(l)
	main.iso_camera.target_pos = Vector3(11.0, 0, 11.5)
	main.iso_camera.target_size = 6.0
	await _wait(3.0)
	print("PICK done")
	get_tree().quit()
