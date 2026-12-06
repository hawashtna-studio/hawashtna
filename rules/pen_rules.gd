extends RefCounted
## rules/pen_rules.gd — قاعدة واحدة في مكان واحد: الحيوانات مبتقفش جوه خلية حظيرة.
## بيستخدمها World.can_place (وقت التخطيط)، وmain._on_obj_added (وقت الإضافة)،
## وmain وقت التحريك (عبر rules/placement.gd).
## قبل كده كانت القاعدة متكررة في ٣ أماكن، فأي تعديل كان لازم يتعمل في التلاتة.

static func in_pen_cell(objects: Dictionary, c: Vector2i) -> bool:
	for o in objects.values():
		if o.type != "pen":
			continue
		for cc in o.cells():
			if cc == c:
				return true
	return false
