extends RefCounted
## ui/ui_model.gd — قراءة لحظية للعرض فقط.
## قواعد صارمة: مفيش تخزين لأي حالة، مفيش مراجع دائمة للأنظمة، مفيش أي تغيير حالة.
## كل دالة بتقرا من النظام صاحبه في لحظة النداء وبترجّع Dictionary/Array جديد كل مرة.
## لو الشاشة عايزة تعمل حاجة، بتطلبها من الدالة الأصلية في main/Economy — مش من هنا.

const EconomyC := preload("res://core/economy.gd")

## أرقام غربية 0-9 زي ما مورا طلب — النص عربي والأرقام لاتينية.
static func ar_num(v: int) -> String:
	return str(v)

static func coins() -> int:
	return GameState.coins

static func level() -> int:
	return GameState.level

# ---------- المتجر ----------
## ترتيب عناصر المتجر زي القديم بالحرف: حسب السعر.
static func shop_item_ids() -> Array:
	var out := []
	for id in ItemDB.items.keys():
		var it: Dictionary = ItemDB.items[id]
		if it.get("shop", false) and String(it.get("category", "")) != "fence":
			out.append(id)
	out.sort_custom(func(a, b): return EconomyC.price_of(a) < EconomyC.price_of(b))
	return out

static func shop_entry(id: String) -> Dictionary:
	var it: Dictionary = ItemDB.def(id)
	var price: int = EconomyC.price_of(id)
	var lvl := int(it.get("unlock_level", 1))
	var active: bool = it.has("fence_kind") and String(it["fence_kind"]) == GameState.fence_kind
	return {
		"id": id,
		"name_ar": String(it.get("name_ar", id)),
		"price": price,
		"level": lvl,
		"locked": GameState.level < lvl,
		"affordable": EconomyC.can_afford(price),
		"active": active,
	}

static func fence_ids() -> Array:
	return ["fence_wood", "fence_mud", "fence_big"]

static func fence_entry(id: String) -> Dictionary:
	var fit: Dictionary = ItemDB.def(id)
	var lvl := int(fit.get("unlock_level", 1))
	return {
		"id": id,
		"name_ar": String(fit.get("name_ar", id)),
		"price": int(EconomyC.price_of(id)),
		"level": lvl,
		"locked": GameState.level < lvl,
		"active": String(fit.get("fence_kind", "")) == GameState.fence_kind,
		"empty": fit.is_empty(),
	}
