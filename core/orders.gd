extends Node
## Autoload: Orders — زبائن القرية يطلبون محاصيل ومنتجات بمكافأة.
## slot = {"order": {...}} أو {"wait_until": unix}
signal changed
const EconomyC := preload("res://core/economy.gd")
signal order_delivered(order: Dictionary)

const BASE_SLOTS := 3
const MAX_SLOTS := 6
const REFILL_AFTER_DELIVER := 60.0
const REFILL_AFTER_SKIP := 120.0

var slots: Array = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	GameState.level_up.connect(func(_l): _ensure_slots())
	changed.connect(_push_reserved)
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_tick)
	add_child(t)

func reserved_map() -> Dictionary:
	# كل صنف محجوز لطلبات لسه موجودة — بيمنع "بيع الكل" إنه يبيع حاجة الزبون مستنيها
	var m := {}
	for s in slots:
		if s.has("order"):
			var lines: Dictionary = s["order"]["lines"]
			for id in lines:
				m[id] = int(m.get(id, 0)) + int(lines[id])
	return m

func _push_reserved() -> void:
	GameState.set_reserved(reserved_map())

func now() -> float:
	return Time.get_unix_time_from_system()

func slot_count() -> int:
	return mini(BASE_SLOTS + floori(GameState.level / 4.0), MAX_SLOTS)

func new_game() -> void:
	slots.clear()
	_ensure_slots()
	# أول طلب مضمون وبسيط للـonboarding
	if not slots.is_empty():
		slots[0] = {"order": make_custom("char", {"molokhia": 2}), }
	changed.emit()

func _ensure_slots() -> void:
	while slots.size() < slot_count():
		var o := _generate()
		slots.append({"order": o} if not o.is_empty() else {"wait_until": now() + 30.0})
	changed.emit()

# ---------- توليد ----------
func _pool() -> Array:
	var pool: Array = []
	for id in ItemDB.crops:
		var c: Dictionary = ItemDB.crops[id]
		if int(c.get("unlock_level", 1)) <= GameState.level:
			pool.append({"id": id, "price": int(c["sell_price"]), "max": 3 if int(c["grow_seconds"]) >= 3600 else 4})
	var owned := {}
	for o in World.objects.values():
		owned[o.type] = true
	for id in ItemDB.products:
		var p: Dictionary = ItemDB.products[id]
		if int(p.get("unlock_level", 1)) <= GameState.level and owned.has(p.get("producer", "")):
			pool.append({"id": id, "price": int(p["sell_price"]), "max": 3})
	return pool

func _pick_customer() -> String:
	var used: Array = []
	for s in slots:
		if s.has("order"):
			used.append(s["order"]["customer"])
	var ok: Array = []
	for id in ItemDB.customers:
		if int(ItemDB.customers[id].get("min_level", 1)) <= GameState.level and not used.has(id):
			ok.append(id)
	if ok.is_empty():
		ok = ItemDB.customers.keys()
	return ok[_rng.randi() % ok.size()] if not ok.is_empty() else ""

func _generate() -> Dictionary:
	var pool := _pool()
	if pool.is_empty():
		return {}
	pool.shuffle()
	var n := mini(_rng.randi_range(1, mini(1 + floori(GameState.level / 3.0), 3)), pool.size())
	var lines := {}
	var value := 0
	for i in n:
		var e: Dictionary = pool[i]
		var q := _rng.randi_range(1, int(e["max"]))
		lines[e["id"]] = q
		value += q * int(e["price"])
	return _finish(_pick_customer(), lines, value)

func make_custom(customer: String, lines: Dictionary) -> Dictionary:
	var value := 0
	for id in lines:
		value += int(lines[id]) * ItemDB.sell_price(id)
	return _finish(customer, lines, value)

func _finish(customer: String, lines: Dictionary, value: int) -> Dictionary:
	var greet: Array = ItemDB.customers.get(customer, {}).get("lines", [""])
	return {
		"customer": customer,
		"greeting": greet[_rng.randi() % greet.size()],
		"lines": lines,
		"coins": int(round(value * 1.4)) + 5,
		"xp": maxi(1, int(round(value / 6.0))),
	}

# ---------- تسليم / رمي ----------
func can_deliver(i: int) -> bool:
	if i < 0 or i >= slots.size() or not slots[i].has("order"):
		return false
	var lines: Dictionary = slots[i]["order"]["lines"]
	for id in lines:
		if GameState.count(id) < int(lines[id]):
			return false
	return true

func deliver(i: int) -> bool:
	if not can_deliver(i):
		return false
	var o: Dictionary = slots[i]["order"]
	for id in o["lines"]:
		GameState.take_item(id, int(o["lines"][id]))
	EconomyC.earn(int(o["coins"]))
	GameState.add_xp(int(o["xp"]))
	slots[i] = {"wait_until": now() + REFILL_AFTER_DELIVER}
	order_delivered.emit(o)
	changed.emit()
	return true

func skip(i: int) -> void:
	if i >= 0 and i < slots.size() and slots[i].has("order"):
		slots[i] = {"wait_until": now() + REFILL_AFTER_SKIP}
		changed.emit()

func deliverable_count() -> int:
	var n := 0
	for i in slots.size():
		if can_deliver(i):
			n += 1
	return n

func wait_left(slot: Dictionary) -> float:
	return maxf(0.0, float(slot.get("wait_until", 0.0)) - now())

func _tick() -> void:
	var dirty := false
	for i in slots.size():
		var s: Dictionary = slots[i]
		if s.has("wait_until") and now() >= float(s["wait_until"]):
			var o := _generate()
			slots[i] = {"order": o} if not o.is_empty() else {"wait_until": now() + 30.0}
			dirty = true
	if dirty:
		changed.emit()

# ---------- حفظ ----------
func to_dict() -> Dictionary:
	return {"slots": slots}

func from_dict(d: Dictionary) -> void:
	slots.clear()
	for s in d.get("slots", []):
		if s.has("order"):
			var o: Dictionary = s["order"]
			var lines := {}
			for id in o["lines"]:
				if ItemDB.is_goods(id):          # تجاهل سلعة اتشالت من الداتا
					lines[id] = int(o["lines"][id])
			if lines.is_empty():
				slots.append({"wait_until": now()})
				continue
			o["lines"] = lines
			o["coins"] = int(o["coins"])
			o["xp"] = int(o["xp"])
			slots.append({"order": o})
		else:
			slots.append({"wait_until": float(s.get("wait_until", 0.0))})
	_ensure_slots()
