extends "res://scripts/demo.gd"

func _ready() -> void:
	await _wait(1.2)
	main.hud.stats_on = false
	main.iso_camera.target_pos = Vector3(8.0, 0, 15.5)
	main.iso_camera.target_size = 5.0
	await _wait(1.2)
	await _shot("/tmp/c_shore.png")
	main.iso_camera.target_pos = Vector3(9.5, 0, 6.0)
	main.iso_camera.target_size = 5.0
	await _wait(1.2)
	await _shot("/tmp/c_road.png")
	get_tree().quit()
