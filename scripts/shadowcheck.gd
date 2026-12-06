extends "res://scripts/demo.gd"

func _ready() -> void:
	await _wait(1.2)
	main.hud.stats_on = false
	# قاعدة البيت الكبير
	main.iso_camera.target_pos = Vector3(6.0, 0, 6.0)
	main.iso_camera.target_size = 5.0
	await _wait(1.2)
	await _shot("/tmp/sh_house.png")
	# قاعدة النخلة + الحطة
	main.iso_camera.target_pos = Vector3(4.5, 0, 11.0)
	main.iso_camera.target_size = 5.0
	await _wait(1.2)
	await _shot("/tmp/sh_palm.png")
	get_tree().quit()
