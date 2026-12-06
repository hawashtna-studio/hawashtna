extends Node
## Autoload: Farm — الزراعة بالوقت الحقيقي (planted_at بالـUnix). الأوفلاين مجاني.
signal crop_planted(obj: PlacedObject)
const EconomyC := preload("res://core/economy.gd")
signal crop_ready(obj: PlacedObject)
signal crop_harvested(obj: PlacedObject, crop_id: String, amount: int)
signal failed(reason: String)

var _notified: Dictionary = {}   # id -> true (حتى ما نكرر إشارة الجاهزية)

func _ready() -> void:
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_tick)
	add_child(t)

func now() -> float:
	return Time.get_unix_time_from_system()

func is_field(obj: PlacedObject) -> bool:
	return obj != null and obj.type == "field"

func is_empty(obj: PlacedObject) -> bool:
	return is_field(obj) and not obj.state.has("crop")

# ---------- السقي ----------
# حالة الحقل: crop, grown (ثواني نمو متراكمة), last (آخر تحديث unix), wet (بيكبر دلوقتي؟)
# كل مرحلة نمو محتاجة سقية: الحقل بيكبر وهو مسقي لحد حد المرحلة الجاية وبعدين يرجع ناشف.
var water_cfg := {"jar_capacity": 5, "well_capacity": 5, "well_regen_seconds": 120, "start_jar": 5, "start_well": 5}
var jar := 5
var well_stock := 5
var well_last := 0.0
signal water_changed
signal field_dried(obj: PlacedObject)

func _load_cfg() -> void:
	var f := FileAccess.open("res://data/water.json", FileAccess.READ)
	if f != null:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d:
				water_cfg[k] = d[k]

func new_game() -> void:
	_load_cfg()
	jar = int(water_cfg["start_jar"])
	well_stock = int(water_cfg["start_well"])
	well_last = now()
	water_changed.emit()

func to_dict() -> Dictionary:
	return {"jar": jar, "well_stock": well_stock, "well_last": well_last}

func from_dict(d: Dictionary) -> void:
	_load_cfg()
	jar = int(d.get("jar", water_cfg["start_jar"]))
	well_stock = int(d.get("well_stock", water_cfg["start_well"]))
	well_last = float(d.get("well_last", now()))
	well_refill()
	water_changed.emit()

func well_refill() -> void:
	var cap := int(water_cfg["well_capacity"])
	var step := maxf(1.0, float(water_cfg["well_regen_seconds"]))
	if well_stock >= cap:
		well_last = now()
		return
	var n := int(floor((now() - well_last) / step))
	if n > 0:
		well_stock = mini(cap, well_stock + n)
		well_last = now() if well_stock >= cap else well_last + n * step

func well_seconds_to_next() -> float:
	if well_stock >= int(water_cfg["well_capacity"]):
		return 0.0
	return maxf(0.0, float(water_cfg["well_regen_seconds"]) - (now() - well_last))

## لمسة على البئر: يعبّي الجرة من مخزون البئر. يرجّع عدد السقيات اللي اتحطت.
func fill_jar() -> int:
	well_refill()
	var room := int(water_cfg["jar_capacity"]) - jar
	var take := mini(room, well_stock)
	if take > 0:
		var was_full := well_stock >= int(water_cfg["well_capacity"])
		jar += take
		well_stock -= take
		if was_full:
			well_last = now()
		water_changed.emit()
	return take

func _stages_of(obj: PlacedObject) -> int:
	return maxi(1, ItemDB.crop(String(obj.state.get("crop", ""))).get("textures", []).size())

func _total_of(obj: PlacedObject) -> float:
	return maxf(1.0, float(ItemDB.crop(String(obj.state.get("crop", ""))).get("grow_seconds", 60)))

## يرجّع {grown, wet} الحالية من غير ما يكتب في الحالة. بيرحّل الشكل القديم (planted_at).
func _eff(obj: PlacedObject) -> Dictionary:
	if not obj.state.has("crop"):
		return {"grown": 0.0, "wet": false}
	var total := _total_of(obj)
	if not obj.state.has("grown"):
		var g0 := clampf(now() - float(obj.state.get("planted_at", now())), 0.0, total)
		return {"grown": g0, "wet": false}
	var grown := float(obj.state["grown"])
	var wet := bool(obj.state.get("wet", false))
	if wet:
		grown += maxf(0.0, now() - float(obj.state.get("last", now())))
		var seg := total / float(_stages_of(obj))
		var cap := minf(total, (floorf(float(obj.state["grown"]) / seg + 0.0001) + 1.0) * seg)
		if grown >= cap:
			grown = cap
			wet = false
	return {"grown": minf(grown, total), "wet": wet}

func _commit(obj: PlacedObject) -> void:
	var e := _eff(obj)
	obj.state["grown"] = e["grown"]
	obj.state["wet"] = e["wet"]
	obj.state["last"] = now()
	obj.state.erase("planted_at")

func progress(obj: PlacedObject) -> float:
	if not obj.state.has("crop"):
		return 0.0
	return clampf(float(_eff(obj)["grown"]) / _total_of(obj), 0.0, 1.0)

func is_ready(obj: PlacedObject) -> bool:
	return obj.state.has("crop") and progress(obj) >= 1.0

## ناشف ومحتاج سقية (مش جاهز للحصاد)
func needs_water(obj: PlacedObject) -> bool:
	return is_field(obj) and obj.state.has("crop") and not is_ready(obj) and not bool(_eff(obj)["wet"])

func water(obj_id: int) -> bool:
	var obj: PlacedObject = World.objects.get(obj_id, null)
	if not needs_water(obj):
		return false
	if jar <= 0:
		failed.emit("الجرة فاضية، املاها من البئر")
		return false
	_commit(obj)
	obj.state["wet"] = true
	obj.state["last"] = now()
	jar -= 1
	water_changed.emit()
	World.notify_changed(obj)
	return true

func seconds_left(obj: PlacedObject) -> float:
	if not obj.state.has("crop"):
		return 0.0
	return maxf(0.0, _total_of(obj) - float(_eff(obj)["grown"]))

## رقم الـtexture المعروض (0..stages-1)
func stage_of(obj: PlacedObject) -> int:
	var c := ItemDB.crop(String(obj.state.get("crop", "")))
	var stages: int = c.get("textures", []).size()
	if stages == 0:
		return 0
	return mini(int(progress(obj) * stages + 0.0001), stages - 1)

func plant(obj_id: int, crop_id: String) -> bool:
	var obj: PlacedObject = World.objects.get(obj_id, null)
	var c := ItemDB.crop(crop_id)
	if not is_empty(obj) or c.is_empty():
		failed.emit("مش ينفع تزرع هنا")
		return false
	if GameState.level < int(c.get("unlock_level", 1)):
		failed.emit("محتاج مستوى %d" % int(c.get("unlock_level", 1)))
		return false
	if not EconomyC.spend(int(c.get("seed_cost", 0))):
		failed.emit("العملات مش كفاية")
		return false
	obj.state = {"crop": crop_id, "grown": 0.0, "wet": false, "last": now()}
	_notified.erase(obj.id)
	World.notify_changed(obj)
	crop_planted.emit(obj)
	return true

func harvest(obj_id: int) -> bool:
	var obj: PlacedObject = World.objects.get(obj_id, null)
	if not is_field(obj) or not is_ready(obj):
		return false
	var crop_id := String(obj.state["crop"])
	var c := ItemDB.crop(crop_id)
	var amount := int(c.get("yield", 1))
	GameState.add_item(crop_id, amount)
	GameState.add_xp(int(c.get("xp", 0)))
	obj.state = {}
	_notified.erase(obj.id)
	World.notify_changed(obj)
	crop_harvested.emit(obj, crop_id, amount)
	return true

func _tick() -> void:
	well_refill()
	water_changed.emit()
	for obj in World.objects.values():
		if is_field(obj) and obj.state.has("crop") and bool(obj.state.get("wet", false)) and not bool(_eff(obj)["wet"]):
			_commit(obj)
			World.notify_changed(obj)
			field_dried.emit(obj)
		if is_field(obj) and is_ready(obj) and not _notified.has(obj.id):
			_notified[obj.id] = true
			crop_ready.emit(obj)
