extends Node
## Autoload: GameState — العملة، XP، المستوى، المخزن.
signal coins_changed(value: int)
signal xp_changed(xp: int, needed: int)
signal level_up(level: int)
signal inventory_changed
signal goods_sold(id: String, n: int, coins: int)

const START_COINS := 200

var coins: int = START_COINS
var xp: int = 0
var level: int = 1
var inventory: Dictionary = {}      # crop_id -> count
var fence_kind := "fence"           # fence=خشب (افتراضي)، wall=طين، wallz=الكبير
var _reserved: Dictionary = {}      # crop_id -> محجوز لطلبات الزباين
var last_exit_unix: float = 0.0
var offline_seconds: float = 0.0    # يتحسب عند التحميل (للرسالة "أهلا بعودتك")

func new_game() -> void:
	coins = START_COINS
	xp = 0
	level = 1
	inventory = {}
	_reserved = {}
	coins_changed.emit(coins)
	xp_changed.emit(xp, xp_needed())
	inventory_changed.emit()

func xp_needed() -> int:
	return 40 * level + 10 * level * level   # 50, 120, 210, ...

func add_xp(n: int) -> void:
	xp += n
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		level_up.emit(level)
	xp_changed.emit(xp, xp_needed())

func add_coins(n: int) -> void:
	coins += n
	coins_changed.emit(coins)

func spend_coins(n: int) -> bool:
	if coins < n:
		return false
	coins -= n
	coins_changed.emit(coins)
	return true

func add_item(id: String, n: int = 1) -> void:
	inventory[id] = int(inventory.get(id, 0)) + n
	inventory_changed.emit()

func count(id: String) -> int:
	return int(inventory.get(id, 0))

func reserved(id: String) -> int:
	return int(_reserved.get(id, 0))

func available(id: String) -> int:
	return maxi(0, count(id) - reserved(id))

func set_reserved(m: Dictionary) -> void:
	if m == _reserved:
		return
	_reserved = m.duplicate()
	inventory_changed.emit()

func take_item(id: String, n: int = 1) -> bool:
	if count(id) < n:
		return false
	inventory[id] -= n
	if inventory[id] <= 0:
		inventory.erase(id)
	inventory_changed.emit()
	return true

func sell(id: String, n: int) -> bool:
	var price := ItemDB.sell_price(id)
	if price <= 0 or n <= 0 or n > available(id):
		return false
	if not take_item(id, n):
		return false
	add_coins(price * n)
	goods_sold.emit(id, n, price * n)
	return true

func to_dict() -> Dictionary:
	return {"coins": coins, "xp": xp, "level": level, "inventory": inventory, "fence_kind": fence_kind}

func from_dict(d: Dictionary) -> void:
	coins = int(d.get("coins", START_COINS))
	xp = int(d.get("xp", 0))
	level = int(d.get("level", 1))
	fence_kind = String(d.get("fence_kind", "fence"))
	inventory = {}
	for k in d.get("inventory", {}):
		inventory[k] = int(d["inventory"][k])
	coins_changed.emit(coins)
	xp_changed.emit(xp, xp_needed())
	inventory_changed.emit()
