extends "res://scripts/demo.gd"

func _ready() -> void:
	await _wait(1.2)
	main.iso_camera.target_pos = Vector3(10.0, 0, 9.0)
	main.iso_camera.target_size = 9.5
	main.hud.stats_on = false
	await _wait(2.0)
	await _shot("/tmp/wide.png")
	get_tree().quit()
