extends Node
## Autoload: Quests — مهام الـonboarding بالترتيب (data/quests.json). الجوائز تتسلّم تلقائي.
signal changed
signal quest_completed(quest: Dictionary)
const EconomyC := preload("res://core/economy.gd")

var index := 0
var progress := 0

func _ready() -> void:
	Farm.crop_planted.connect(func(o): _event("plant", String(o.state.get("crop", ""))))
	Farm.crop_harvested.connect(func(_o, id, _n): _event("harvest", id))
	Orders.order_delivered.connect(func(_o): _event("order", ""))
	World.object_added.connect(func(o): if not World.bulk_loading: _event("place", o.type))
	World.expanded.connect(func(): _event("expand", ""))
	Livestock.animal_fed.connect(func(_o): _event("feed", ""))
	Livestock.product_collected.connect(func(_o, _id, _n):
		if _id == "flour":
			_event("grind", "")
		else:
			_event("collect", ""))
	GameState.goods_sold.connect(func(_id, _n, _c): _event("sell", ""))
	GameState.level_up.connect(func(_l): _event("level", ""))

func new_game() -> void:
	index = 0
	progress = 0
	daily = {"day": "", "tasks": []}
	_daily_roll()
	_check_level()
	changed.emit()

func is_done() -> bool:
	return index >= ItemDB.quests.size()

func current() -> Dictionary:
	return {} if is_done() else ItemDB.quests[index]

func _event(ev: String, arg: String) -> void:
	_daily_event(ev, arg)
	_quest_event(ev, arg)

func _quest_event(ev: String, arg: String) -> void:
	var q := current()
	if q.is_empty() or q["event"] != ev:
		return
	if ev == "level":
		_check_level()
		return
	var want := String(q.get("arg", ""))
	if want != "" and want != arg:
		return
	progress += 1
	if progress >= int(q["count"]):
		_complete(q)
	else:
		changed.emit()

func _check_level() -> void:
	var q := current()
	if not q.is_empty() and q["event"] == "level":
		progress = GameState.level
		if progress >= int(q["count"]):
			_complete(q)

func _complete(q: Dictionary) -> void:
	EconomyC.earn(int(q.get("coins", 0)))
	GameState.add_xp(int(q.get("xp", 0)))
	index += 1
	progress = 0
	quest_completed.emit(q)
	_check_level()
	changed.emit()

func to_dict() -> Dictionary:
	return {"index": index, "progress": progress, "daily": daily}

func from_dict(d: Dictionary) -> void:
	index = int(d.get("index", 0))
	progress = int(d.get("progress", 0))
	daily = d.get("daily", {"day": "", "tasks": []})
	_daily_roll()
	changed.emit()

# ---- مهام اليوم: 3 مهام من data/daily.json، بتتجدد كل يوم، والجايزة بتتستلم بزرار ----
var daily := {"day": "", "tasks": []}
const DAILY_COUNT := 3

func _today() -> String:
	var f := OS.get_environment("HAW_FAKE_DAY")
	return f if f != "" else Time.get_date_string_from_system()

func _daily_pool() -> Array:
	var f := FileAccess.open("res://data/daily.json", FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed.get("pool", []) if parsed is Dictionary else []

func _daily_roll() -> void:
	var today := _today()
	if String(daily.get("day", "")) == today and (daily.get("tasks", []) as Array).size() == DAILY_COUNT:
		return
	var pool := _daily_pool()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(today)
	var idx := range(pool.size())
	var tasks := []
	while tasks.size() < DAILY_COUNT and not idx.is_empty():
		var k: int = idx.pop_at(rng.randi() % idx.size())
		var t: Dictionary = (pool[k] as Dictionary).duplicate()
		t["progress"] = 0
		t["claimed"] = false
		tasks.append(t)
	daily = {"day": today, "tasks": tasks}
	changed.emit()

func _daily_event(ev: String, _arg: String) -> void:
	_daily_roll()
	var hit := false
	for t in daily["tasks"]:
		if t["event"] == ev and int(t["progress"]) < int(t["count"]):
			t["progress"] = int(t["progress"]) + 1
			hit = true
	if hit:
		changed.emit()

func daily_ready(i: int) -> bool:
	var t: Dictionary = daily["tasks"][i]
	return int(t["progress"]) >= int(t["count"]) and not t["claimed"]

func daily_ready_count() -> int:
	var n := 0
	for i in daily["tasks"].size():
		if daily_ready(i):
			n += 1
	return n

func claim_daily(i: int) -> bool:
	_daily_roll()
	if i < 0 or i >= daily["tasks"].size() or not daily_ready(i):
		return false
	var t: Dictionary = daily["tasks"][i]
	t["claimed"] = true
	EconomyC.earn(int(t["coins"]))
	GameState.add_xp(int(t["xp"]))
	changed.emit()
	return true
