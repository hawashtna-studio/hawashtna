extends Node
## Autoload: World — الشبكة + الأرض + سجل الأوبجكتس. بدون أي رسم.
signal object_added(obj: PlacedObject)
signal object_removed(obj: PlacedObject)
signal object_moved(obj: PlacedObject)
signal object_changed(obj: PlacedObject)
signal terrain_changed
signal unlocked_changed
signal expanded
signal world_reset      # بعد تحميل/لعبة جديدة: الـviews تعيد البناء

const PenRulesC := preload("res://rules/pen_rules.gd")
const EconomyC := preload("res://core/economy.gd")

const W := 20
const H := 20
const START_RECT := Rect2i(5, 5, 10, 10)
enum T { GRASS, DIRT, SAND, WATER, LEGACY_BLOCK }   # LEGACY_BLOCK مؤقت أثناء الترحيل

var terrain := PackedByteArray()
var objects: Dictionary = {}     # id -> PlacedObject
var occupied: Dictionary = {}    # Vector2i -> id
var unlocked := START_RECT
var expansion_step := 0
var net := {"road": {}, "canal": {}, "bridge": {}}
var edges: Dictionary = {}
var reserved: Dictionary = {}   # خلايا محجوزة (حلقة السور): مفيش أصل بيتحط عليها
var bulk_loading := false   # true أثناء وضع الأوبجكتس الابتدائية (Quests تتجاهلها)
var _next_id := 1

func _ready() -> void:
	reset()

func reset() -> void:
	terrain.resize(W * H)
	terrain.fill(T.GRASS)
	objects.clear()
	occupied.clear()
	_next_id = 1
	expansion_step = 0
	unlocked = START_RECT
	for k in net:
		net[k].clear()
	edges.clear()
	reserved.clear()

# ---------- إحداثيات ----------
func cell_to_world(c: Vector2i) -> Vector3:
	return Vector3(c.x + 0.5, 0.0, c.y + 0.5)

func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x), floori(p.z))

## origin الذي يجعل مركز الأوبجكت أقرب لخلية اللمس
func origin_for_tap(type: String, cell: Vector2i) -> Vector2i:
	var s := ItemDB.size_of(type)
	return cell - Vector2i(s.x >> 1, s.y >> 1)

## للترحيل: من مركز عالمي قديم (كما في _place_uv) إلى origin
func origin_from_center(type: String, center: Vector3) -> Vector2i:
	var s := ItemDB.size_of(type)
	return Vector2i(roundi(center.x - s.x * 0.5), roundi(center.z - s.y * 0.5))

# ---------- الأرض ----------
func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < W and c.y < H

func terrain_at(c: Vector2i) -> int:
	return terrain[c.y * W + c.x] if in_bounds(c) else T.LEGACY_BLOCK

func set_terrain(c: Vector2i, t: int) -> void:
	if in_bounds(c):
		terrain[c.y * W + c.x] = t

func apply_terrain_layers(d: Dictionary) -> void:
	var map := {"grass": T.GRASS, "dirt": T.DIRT, "sand": T.SAND, "water": T.WATER, "legacy_block": T.LEGACY_BLOCK}
	for key in map:
		for c in d.get(key, []):
			set_terrain(Vector2i(int(c[0]), int(c[1])), map[key])
	terrain_changed.emit()

# ---------- التحقق ----------
var last_spot_score := -1
var shore_check := Callable()   # (cell) -> bool: رمل/شط (من رسم الأرض)

func find_free_spot(type: String) -> Variant:
	var sz := ItemDB.size_of(type)
	var edge_cells := {}
	for k in edges:
		var pp: PackedStringArray = String(k).split("|")
		edge_cells[Vector2i(int(pp[1]), int(pp[2]))] = true
	var best: Variant = null
	var best_score := -1
	for z in range(unlocked.position.y, unlocked.end.y):
		for x in range(unlocked.end.x - 1, unlocked.position.x - 1, -1):
			var o := Vector2i(x, z)
			if not can_place(type, o):
				continue
			var ok := true
			var score := 99
			for dx in range(-3, sz.x + 3):
				for dz in range(-3, sz.y + 3):
					var c := o + Vector2i(dx, dz)
					var inside := dx >= 0 and dz >= 0 and dx < sz.x and dz < sz.y
					if inside:
						if edge_cells.has(c) or net.road.has(c) or net.canal.has(c):
							ok = false
						if shore_check.is_valid() and shore_check.call(c):
							ok = false
						continue
					var d := maxi(maxi(-dx, dx - sz.x + 1), maxi(-dz, dz - sz.y + 1))
					var bad := false
					if occupied.has(c):
						bad = true
					elif in_bounds(c) and terrain_at(c) in [T.WATER, T.SAND, T.LEGACY_BLOCK]:
						bad = true
					elif shore_check.is_valid() and shore_check.call(c):
						bad = true
					elif not in_bounds(c):
						bad = true
					if bad:
						score = mini(score, d)
						# مبنى/شجرة قدّام المطحنة (ناحية الكاميرا) بتغطيها
						if occupied.has(c) and dx >= 1 and dz >= 1 and dx <= sz.x + 2 and dz <= sz.y + 2 and not (dx < sz.x and dz < sz.y):
							ok = false
			if score < 2 or not ok:
				continue
			if score > best_score:
				best_score = score
				best = o
	last_spot_score = best_score
	if best == null:
		# fallback: any placeable spot (front first)
		for z in range(unlocked.end.y - 1, unlocked.position.y - 1, -1):
			for x in range(unlocked.position.x, unlocked.end.x):
				if can_place(type, Vector2i(x, z)):
					return Vector2i(x, z)
	return best

func in_pen_cell(c: Vector2i) -> bool:
	# خلية جوه حظيرة؟ (الحظيرة سبرايت واحد معتم، فأي حيوان جواها بيختفي)
	# القاعدة نفسها بقت في rules/pen_rules.gd — مكان واحد للتلات استخدامات.
	return PenRulesC.in_pen_cell(objects, c)

func can_place(type: String, origin: Vector2i, ignore_id: int = -1) -> bool:
	var need: String = ItemDB.def(type).get("terrain", "land")
	var s := ItemDB.size_of(type)
	var animal := String(ItemDB.def(type).get("category", "")) == "animal"
	for x in s.x:
		for y in s.y:
			var c := origin + Vector2i(x, y)
			if not in_bounds(c) or not unlocked.has_point(c):
				return false
			var t := terrain_at(c)
			if need == "water":
				if t != T.WATER:
					return false
			elif t == T.WATER or t == T.LEGACY_BLOCK:
				return false
			if reserved.has(c):
				return false
			if occupied.has(c) and occupied[c] != ignore_id:
				return false
			if animal and in_pen_cell(c):
				return false
	return true

# ---------- التعديل ----------
func add_object(type: String, origin: Vector2i, state: Dictionary = {}, check: bool = true, force_id: int = -1) -> PlacedObject:
	if not ItemDB.has_item(type):
		push_error("World.add_object: unknown type %s" % type)
		return null
	if check and not can_place(type, origin):
		return null
	var id := force_id if force_id >= 0 else _next_id
	_next_id = maxi(_next_id, id + 1)
	var obj := PlacedObject.new(id, type, origin, state)
	objects[id] = obj
	for c in obj.cells():
		occupied[c] = id
	object_added.emit(obj)
	return obj

func remove_object(id: int) -> void:
	if not objects.has(id):
		return
	var obj: PlacedObject = objects[id]
	for c in obj.cells():
		occupied.erase(c)
	objects.erase(id)
	object_removed.emit(obj)

func move_object(id: int, new_origin: Vector2i) -> bool:
	if not objects.has(id):
		return false
	var obj: PlacedObject = objects[id]
	if not can_place(obj.type, new_origin, id):
		return false
	for c in obj.cells():
		occupied.erase(c)
	obj.origin = new_origin
	for c in obj.cells():
		occupied[c] = id
	object_moved.emit(obj)
	return true

func notify_changed(obj: PlacedObject) -> void:
	object_changed.emit(obj)

func object_at(c: Vector2i) -> PlacedObject:
	return objects.get(occupied.get(c, -1), null)

# ---------- لعبة جديدة / حفظ ----------
func new_game() -> void:
	bulk_loading = true
	reset()
	if FileAccess.file_exists("res://data/terrain.json"):
		var f := FileAccess.open("res://data/terrain.json", FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			apply_terrain_layers(d)
	# كلها جوه START_RECT (x:5..14, z:5..14) — عدّل المواضع حسب خريطتك
	add_object("house", Vector2i(6, 5))
	add_object("field", Vector2i(6, 8))
	add_object("field", Vector2i(9, 8))
	add_object("palm", Vector2i(12, 6))
	add_object("well", Vector2i(11, 11))
	bulk_loading = false
	world_reset.emit()

# ---------- توسعة الأرض ----------
func steps() -> Array:
	return ItemDB.expansions.get("steps", [])

func rect_for_step(step: int) -> Rect2i:
	if step <= 0:
		return START_RECT
	if step > steps().size():
		return Rect2i(0, 0, W, H)
	var r: Array = steps()[step - 1]["rect"]
	return Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))

func next_expansion() -> Dictionary:
	return steps()[expansion_step] if expansion_step < steps().size() else {}

## يرجّع "" لو نجح، وإلا رسالة الخطأ
func expand() -> String:
	var n := next_expansion()
	if n.is_empty():
		return "الأرض كلها مفتوحة"
	if GameState.level < int(n.get("level", 1)):
		return "محتاج مستوى %d" % int(n.get("level", 1))
	if not EconomyC.spend(int(n.get("cost", 0))):
		return "العملات مش كفاية"
	expansion_step += 1
	unlocked = rect_for_step(expansion_step)
	unlocked_changed.emit()
	expanded.emit()
	return ""

func flip_object(id: int) -> void:
	if objects.has(id):
		var o: PlacedObject = objects[id]
		o.flipped = not o.flipped
		object_changed.emit(o)

func to_dict() -> Dictionary:
	var arr: Array = []
	for obj in objects.values():
		arr.append(obj.to_dict())
	return {
		"terrain": Marshalls.raw_to_base64(terrain),
		"expansion_step": expansion_step,
		"next_id": _next_id,
		"objects": arr,
		"net": _net_to_arr(),
		"edges": edges.duplicate(true),
	}

func _net_to_arr() -> Dictionary:
	var out := {}
	for kind in net:
		var a := []
		for c in net[kind]:
			a.append([c.x, c.y])
		out[kind] = a
	return out

func from_dict(d: Dictionary) -> void:
	reset()
	var t := Marshalls.base64_to_raw(String(d.get("terrain", "")))
	if t.size() == W * H:
		terrain = t
	expansion_step = int(d.get("expansion_step", 0))
	unlocked = rect_for_step(expansion_step)
	for od in d.get("objects", []):
		var obj := PlacedObject.from_dict(od)
		if not ItemDB.has_item(obj.type):
			continue   # أصل اتشال من الداتا؛ نتجاهله بدل ما نكسر الحفظ
		objects[obj.id] = obj
		for c in obj.cells():
			occupied[c] = obj.id
	_next_id = maxi(int(d.get("next_id", 1)), _next_id)
	var nd: Dictionary = d.get("net", {})
	for kind in ["road", "canal", "bridge"]:
		for pair in nd.get(kind, []):
			if pair is Array and pair.size() >= 2:
				net[kind][Vector2i(int(pair[0]), int(pair[1]))] = true
	var ed: Variant = d.get("edges", {})
	if ed is Dictionary:
		edges = ed.duplicate(true)
	terrain_changed.emit()
	unlocked_changed.emit()
	world_reset.emit()
