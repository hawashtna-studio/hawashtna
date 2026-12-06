extends "res://scripts/demo.gd"

func _dc() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func _ready() -> void:
	main.iso_camera.target_pos = Vector3(11.5, 0, 11.5)
	main.iso_camera.target_size = 7.0
	await _wait(3.0)
	for c in main.get_children():
		if c is Node3D:
			c.visible = false
	await _wait(1.0)
	var base := _dc()
	print("BASE=", base)
	var a := Label.new()
	a.add_theme_font_override("font", UiFont.get_font())
	a.add_theme_font_size_override("font_size", 30)
	a.text = "مرحبا بالعالم"
	a.position = Vector2(10, 200)
	main.add_child(a)
	await _wait(0.8)
	print("VARIATION arabic13 = ", _dc() - base)
	var b := Label.new()
	b.add_theme_font_override("font", load("res://fonts/changa.ttf"))
	b.add_theme_font_size_override("font_size", 30)
	b.text = "مرحبا بالعالم"
	b.position = Vector2(10, 260)
	main.add_child(b)
	await _wait(0.8)
	print("PLAINTTF arabic13 = ", _dc() - base)
	var c2 := Label.new()
	c2.add_theme_font_size_override("font_size", 30)
	c2.text = "مرحبا بالعالم"
	c2.position = Vector2(10, 320)
	main.add_child(c2)
	await _wait(0.8)
	print("DEFAULTFONT arabic13 = ", _dc() - base)
	get_tree().quit()
