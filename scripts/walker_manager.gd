extends Node3D
## شخصيات القرية بتتمشى على الشبكة (AStarGrid2D): بتتجنب الأوبجكتس والأرض المقفولة،
## وبتفضّل أرض DIRT (الطرق) وبتروح بجنب الحقول اللي فيها محاصيل.
const WalkerC := preload("res://scripts/walker.gd")
const IDS := ["char", "char2", "eltayeb", "abulqasim", "char3", "char4"]
var astar := AStarGrid2D.new()
var walkers: Array = []
var _dirty := true

func _ready() -> void:
	World.object_added.connect(_mark)
	World.object_removed.connect(_mark)
	World.object_moved.connect(_mark)
	World.unlocked_changed.connect(_mark)
	World.terrain_changed.connect(_mark)
	World.world_reset.connect(respawn)
	GameState.level_up.connect(func(_l): _top_up())

func _mark(_a = null) -> void:
	_dirty = true

func desired_count() -> int:
	return mini(2 + floori(GameState.level / 3.0), IDS.size())

func respawn() -> void:
	for w in walkers:
		w.queue_free()
	walkers.clear()
	_top_up()

func _top_up() -> void:
	ensure_fresh()
	while walkers.size() < desired_count():
		var w = WalkerC.new()
		add_child(w)
		w.setup(self, IDS[walkers.size()], random_free_near(Vector2i(10, 10), 5))
		walkers.append(w)

func ensure_fresh() -> void:
	if not _dirty:
		return
	_dirty = false
	astar.region = Rect2i(0, 0, World.W, World.H)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in World.H:
		for x in World.W:
			var c := Vector2i(x, y)
			var t := World.terrain_at(c)
			var solid := not World.unlocked.has_point(c) or t == World.T.WATER \
					or t == World.T.LEGACY_BLOCK or World.occupied.has(c)
			astar.set_point_solid(c, solid)
			if not solid and t == World.T.DIRT:
				astar.set_point_weight_scale(c, 0.4)      # الطرق أرخص

func is_solid(c: Vector2i) -> bool:
	ensure_fresh()
	return not astar.is_in_boundsv(c) or astar.is_point_solid(c)

func find_path(from: Vector2i, to: Vector2i) -> Array:
	ensure_fresh()
	if is_solid(from) or is_solid(to):
		return []
	return astar.get_id_path(from, to)

func random_free_near(c: Vector2i, radius: int) -> Vector2i:
	ensure_fresh()
	for i in 30:
		var p := c + Vector2i(randi_range(-radius, radius), randi_range(-radius, radius))
		if not is_solid(p):
			return p
	return nearest_free(c)

func nearest_free(c: Vector2i) -> Vector2i:
	ensure_fresh()
	for r in range(0, 8):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var p := c + Vector2i(dx, dy)
				if not is_solid(p):
					return p
	return c

func next_to_growing_field(c: Vector2i) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var o := World.object_at(c + d)
		if o and Farm.is_field(o) and o.state.has("crop"):
			return true
	return false

func pick_target(from: Vector2i) -> Vector2i:
	if randf() < 0.5:
		var fields: Array = []
		for o in World.objects.values():
			if Farm.is_field(o) and o.state.has("crop"):
				fields.append(o)
		if not fields.is_empty():
			var f: PlacedObject = fields[randi() % fields.size()]
			var ring: Array[Vector2i] = []
			var s := f.size()
			for x in range(-1, s.x + 1):
				for y in range(-1, s.y + 1):
					if x >= 0 and x < s.x and y >= 0 and y < s.y:
						continue
					var c := f.origin + Vector2i(x, y)
					if not is_solid(c):
						ring.append(c)
			if not ring.is_empty():
				return ring[randi() % ring.size()]
	return random_free_near(from, 6)
