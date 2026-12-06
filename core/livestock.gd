extends Node
## Autoload: Livestock — الحيوانات والإنتاج. نفس منطق Farm: (إطعام) ← انتظار ← جمع.
## تعريف الإنتاج في items.json تحت "produce": {feed, product, seconds, amount, xp}
signal animal_fed(obj: PlacedObject)
signal product_ready(obj: PlacedObject)
signal product_collected(obj: PlacedObject, product_id: String, amount: int)
signal failed(reason: String)

var _notified: Dictionary = {}

func _ready() -> void:
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_tick)
	add_child(t)

func now() -> float:
	return Time.get_unix_time_from_system()

func produce_def(obj: PlacedObject) -> Dictionary:
	return ItemDB.def(obj.type).get("produce", {}) if obj else {}

func is_animal(obj: PlacedObject) -> bool:
	return obj != null and not produce_def(obj).is_empty()

func is_idle(obj: PlacedObject) -> bool:
	return is_animal(obj) and not obj.state.has("started_at")

func progress(obj: PlacedObject) -> float:
	if not obj.state.has("started_at"):
		return 0.0
	var total := maxf(1.0, float(produce_def(obj).get("seconds", 60)))
	return clampf(maxf(0.0, now() - float(obj.state["started_at"])) / total, 0.0, 1.0)

func is_ready(obj: PlacedObject) -> bool:
	return obj.state.has("started_at") and progress(obj) >= 1.0

func seconds_left(obj: PlacedObject) -> float:
	if not obj.state.has("started_at"):
		return 0.0
	return maxf(0.0, float(produce_def(obj).get("seconds", 60)) * (1.0 - progress(obj)))

# ---------- السعة (الزرائب) ----------
func capacity() -> int:
	var n := 0
	for o in World.objects.values():
		n += int(ItemDB.def(o.type).get("capacity", 0))
	return n

func animal_count() -> int:
	var n := 0
	for o in World.objects.values():
		if ItemDB.def(o.type).get("category", "") == "animal":
			n += 1
	return n

func free_slots() -> int:
	return capacity() - animal_count()

# ---------- الإجراءات ----------
func feed_text(obj: PlacedObject) -> String:
	var parts: Array = []
	var feed: Dictionary = produce_def(obj).get("feed", {})
	for id in feed:
		parts.append("%d %s" % [int(feed[id]), ItemDB.item_name(id)])
	return " + ".join(parts)

func can_feed(obj: PlacedObject) -> bool:
	if not is_idle(obj):
		return false
	var feed: Dictionary = produce_def(obj).get("feed", {})
	for id in feed:
		if GameState.count(id) < int(feed[id]):
			return false
	return true

func feed(obj_id: int) -> bool:
	var obj: PlacedObject = World.objects.get(obj_id, null)
	if not is_idle(obj):
		return false
	if not can_feed(obj):
		failed.emit(String(produce_def(obj).get("feed_label", "محتاج علف")) + ": " + feed_text(obj))
		return false
	var feed_def: Dictionary = produce_def(obj).get("feed", {})
	for id in feed_def:
		GameState.take_item(id, int(feed_def[id]))
	obj.state = {"started_at": now()}
	_notified.erase(obj.id)
	World.notify_changed(obj)
	animal_fed.emit(obj)
	return true

func collect(obj_id: int) -> bool:
	var obj: PlacedObject = World.objects.get(obj_id, null)
	if not is_animal(obj) or not is_ready(obj):
		return false
	var d := produce_def(obj)
	var product_id := String(d["product"])
	var amount := int(d.get("amount", 1))
	GameState.add_item(product_id, amount)
	GameState.add_xp(int(d.get("xp", 0)))
	obj.state = {}
	_notified.erase(obj.id)
	World.notify_changed(obj)
	product_collected.emit(obj, product_id, amount)
	return true

func _tick() -> void:
	for obj in World.objects.values():
		if is_animal(obj) and is_ready(obj) and not _notified.has(obj.id):
			_notified[obj.id] = true
			product_ready.emit(obj)
