class_name PlacedObject extends RefCounted
## الحقيقة الوحيدة عن أي أوبجكت في العالم. الـNode بيقرا منه فقط.
var id: int
var type: String
var origin: Vector2i          # أصغر خلية (x,z) في الـfootprint
var flipped: bool = false
var state: Dictionary = {}    # حقل: {crop, planted_at}

func _init(p_id: int, p_type: String, p_origin: Vector2i, p_state: Dictionary = {}) -> void:
	id = p_id
	type = p_type
	origin = p_origin
	state = p_state

func size() -> Vector2i:
	return ItemDB.size_of(type)

func cells_at(o: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var s := size()
	for x in s.x:
		for y in s.y:
			out.append(o + Vector2i(x, y))
	return out

func cells() -> Array[Vector2i]:
	return cells_at(origin)

## مركز الـfootprint بالعالم (x, 0, z)
func center() -> Vector3:
	var s := size()
	return Vector3(origin.x + s.x * 0.5, 0.0, origin.y + s.y * 0.5)

func to_dict() -> Dictionary:
	return {"id": id, "type": type, "origin": [origin.x, origin.y], "flipped": flipped, "state": state}

static func from_dict(d: Dictionary) -> PlacedObject:
	var o: Array = d["origin"]
	var obj := PlacedObject.new(int(d["id"]), String(d["type"]), Vector2i(int(o[0]), int(o[1])), d.get("state", {}))
	obj.flipped = bool(d.get("flipped", false))
	return obj
