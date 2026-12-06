extends RefCounted
## rules/placement.gd — قرارات «ينفع أحط/أحرّك هنا؟» في مكان واحد.
## ملاحظة مقصودة: مفيش أي خصم أو تسعير أو تعديل اقتصاد هنا — ده مش نطاق المرحلة دي.

const PenRulesC := preload("res://rules/pen_rules.gd")

## هل ينفع نحرّك أوبجكت موجود للـorigin ده؟ بترجّع {ok, reason}.
## reason فاضي = مفيش رسالة للمستخدم (نفس سلوك on_tap القديم بالحرف).
static func can_move(type_id: String, origin: Vector2i, size: Vector2i, oid: int, objects: Dictionary) -> Dictionary:
	var ok: bool = World.can_place(type_id, origin, oid)
	var reason := ""
	if ok and String(ItemDB.def(type_id).get("category", "")) == "animal" and PenRulesC.in_pen_cell(objects, origin):
		reason = "الحيوانات مبتقفش جوه الحظيرة"
		ok = false
	return {"ok": ok, "reason": reason}
