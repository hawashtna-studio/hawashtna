extends "res://scripts/demo.gd"

func _dc() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func _ready() -> void:
	main.iso_camera.target_pos = Vector3(11.5, 0, 11.5)
	main.iso_camera.target_size = 7.0
	main.hud.stats_on = false
	await _wait(3.0)
	var arr: Array = []
	for i in 40:
		await get_tree().process_frame
		arr.append(_dc())
	arr.sort()
	print("PERF idle median=", arr[arr.size() / 2], " min=", arr[0], " max=", arr[-1])
	if main.hud.svp != null:
		main.hud.svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var arr2: Array = []
	for i in 40:
		await get_tree().process_frame
		arr2.append(_dc())
	arr2.sort()
	print("PERF hud_every_frame median=", arr2[arr2.size() / 2], " min=", arr2[0], " max=", arr2[-1])
	if main.hud.svp != null:
		main.hud.svp.render_target_update_mode = SubViewport.UPDATE_ONCE
	get_tree().quit()
