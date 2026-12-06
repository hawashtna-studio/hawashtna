extends Node
## Autoload: ItemDB — بيانات ثابتة: أصول، محاصيل، منتجات، زبائن.
const ART_DIR := "res://art/"
var items: Dictionary = {}
var crops: Dictionary = {}
var products: Dictionary = {}
var customers: Dictionary = {}
var expansions: Dictionary = {}
var quests: Array = []
var sounds: Dictionary = {}
var _tex: Dictionary = {}

func _ready() -> void:
	items = _read_json("res://data/items.json")
	crops = _read_json("res://data/crops.json")
	var sp := float(OS.get_environment("HAW_SPEED")) if OS.get_environment("HAW_SPEED") != "" else 1.0
	if sp != 1.0:
		for k in crops:
			crops[k]["grow_seconds"] = float(crops[k]["grow_seconds"]) / sp
	products = _read_json("res://data/products.json")
	customers = _read_json("res://data/customers.json")
	expansions = _read_json("res://data/expansion.json")
	quests = _read_json("res://data/quests.json").get("quests", [])
	sounds = _read_json("res://data/sounds.json")

func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("ItemDB: cannot open %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return parsed
	push_error("ItemDB: bad JSON in %s" % path)
	return {}

func has_item(id: String) -> bool:
	return items.has(id)

func def(id: String) -> Dictionary:
	return items.get(id, {})

func crop(id: String) -> Dictionary:
	return crops.get(id, {})

func product(id: String) -> Dictionary:
	return products.get(id, {})

## أي سلعة قابلة للتخزين/البيع/الطلب (محصول أو منتج)
func is_goods(id: String) -> bool:
	return crops.has(id) or products.has(id)

func goods_def(id: String) -> Dictionary:
	return crops.get(id, products.get(id, {}))

func item_name(id: String) -> String:
	return String(goods_def(id).get("name_ar", def(id).get("name_ar", id)))

func sell_price(id: String) -> int:
	return int(goods_def(id).get("sell_price", 0))

func size_of(id: String) -> Vector2i:
	var s: Array = def(id).get("size", [1, 1])
	return Vector2i(int(s[0]), int(s[1]))

func texture(file: String) -> Texture2D:
	if file == "":
		return null
	if not _tex.has(file):
		_tex[file] = load(ART_DIR + file)
	return _tex[file]

func shop_item_ids() -> Array:
	var ids: Array = []
	for id in items:
		if items[id].get("shop", false):
			ids.append(id)
	ids.sort_custom(func(a, b): return int(items[a].get("unlock_level", 1)) < int(items[b].get("unlock_level", 1)))
	return ids
