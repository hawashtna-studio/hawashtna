extends RefCounted
## core/economy.gd — مصدر الحقيقة الوحيد للمال.
## كل سعر وكل خصم وكل إضافة بيمرّوا من هنا. مفيش رقم مكتوب في الملف ده:
## كل القيم بتتقرا من نفس المصدر القديم (ItemDB / خطوات التوسيع)، فالاقتصاد
## نفسه ما اتغيّرش ولا جنيه — اللي اتغيّر إن القرار بقى في مكان واحد.
##
## حدود مقصودة: Economy مابيعرفش Orders ولا Quests ولا World ولا hud.
## بيعتمد على ItemDB (بيانات) وGameState (الخزنة) وبس — مفيش دورة اعتماد.

# ---------- الأسعار ----------
static func price_of(type_id: String) -> int:
	return int(ItemDB.def(type_id).get("price", 0))

static func sell_price_of(item_id: String) -> int:
	return ItemDB.sell_price(item_id)

static func seed_cost_of(crop_id: String) -> int:
	return int(ItemDB.crop(crop_id).get("seed_cost", 0))

static func expansion_cost(step_info: Dictionary) -> int:
	return int(step_info.get("cost", 0))

# ---------- الرصيد ----------
static func balance() -> int:
	return GameState.coins

static func can_afford(n: int) -> bool:
	return GameState.coins >= n

# ---------- نقطة الخصم الوحيدة ----------
## بترجّع false لو الرصيد مش كافي (وبتحافظ على الرصيد زي ما هو).
static func spend(n: int) -> bool:
	return GameState.spend_coins(n)

# ---------- نقطة الإضافة الوحيدة ----------
static func earn(n: int) -> void:
	GameState.add_coins(n)

# ---------- البيع ----------
## قيمة البيع المتوقعة — الواجهة بتعرضها، ومابتحسبهاش بنفسها.
static func sell_quote(item_id: String, n: int) -> int:
	return sell_price_of(item_id) * n

## تحقق + بيع + إضافة في عملية واحدة. مفيش بيع لنفس الكمية مرتين:
## GameState.sell بيرفض لو الكمية أكبر من المتاح (available = الإجمالي − المحجوز).
static func sell(item_id: String, n: int) -> bool:
	return GameState.sell(item_id, n)
