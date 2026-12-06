extends "res://scripts/demo.gd"
## Walkers demo: count, A* path check, DIRT weight, movement over time.

func _ready() -> void:
	await _wait(1.0)
	main.iso_camera.target_pos = Vector3(9.5, 0, 9.5)
	main.iso_camera.target_size = 7.0
	await _wait(1.5)
	var mgr = main.walkers_mgr
	print("DBG walkers=", mgr.walkers.size(), " desired=", mgr.desired_count())
	for w in mgr.walkers:
		print("DBG  walker ", w.type_id, " cell=", w.cell, " has_sprite=", w._sprite != null)
	var from := Vector2i(7, 11)
	var to := Vector2i(13, 10)
	mgr._dirty = true
	mgr.ensure_fresh()
	print("DBG astar in_bounds(7,11)=", mgr.astar.is_in_boundsv(Vector2i(7, 11)), " solid(7,11)=", mgr.astar.is_point_solid(Vector2i(7, 11)), " solid(13,10)=", mgr.astar.is_point_solid(Vector2i(13, 10)))
	print("DBG astar free(8,8)=", not mgr.astar.is_point_solid(Vector2i(8, 8)), " path(8,8)->(9,11)=", mgr.astar.get_id_path(Vector2i(8, 8), Vector2i(9, 11)).size())
	var path: Array = mgr.find_path(from, to)
	var all_free := true
	for c in path:
		if mgr.is_solid(c):
			all_free = false
	print("DBG path ", from, "->", to, " len=", path.size(), " all_free=", all_free)
	mgr._dirty = true
	mgr.ensure_fresh()
	var wt := []
	for c in [Vector2i(9, 5), Vector2i(9, 12), Vector2i(9, 13), Vector2i(12, 10), Vector2i(7, 11)]:
		wt.append("%s t=%d solid=%s w=%.1f" % [c, World.terrain_at(c), mgr.astar.is_point_solid(c), mgr.astar.get_point_weight_scale(c)])
	print("DBG weights ", wt)
	print("DBG solid_outside=", mgr.is_solid(Vector2i(1, 1)), " solid_inside=", mgr.is_solid(Vector2i(9, 9)))
	print("DBG net road=", World.net.road.size(), " canal=", World.net.canal.size(), " terrain(9,10)=", World.terrain_at(Vector2i(9, 10)), " DIRT=", World.T.DIRT)
	_say("١) الشخصيات بتتمشى في القرية")
	var c0 := []
	for w in mgr.walkers:
		c0.append(w.cell)
	await _wait(6.0)
	var moved := 0
	for i in mgr.walkers.size():
		if mgr.walkers[i].cell != c0[i]:
			moved += 1
	print("DBG moved_after_6s=", moved, "/", mgr.walkers.size(), " cells=", mgr.walkers.map(func(w): return w.cell))
	_say("٢) بتتحرك على المسارات")
	await _wait(5.0)
	print("DBG cells2=", main.walkers_mgr.walkers.map(func(w): return w.cell))
	SaveSystem.save_game()
	get_tree().quit()
