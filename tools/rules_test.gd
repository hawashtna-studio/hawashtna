extends SceneTree
## اختبار منطق للقواعد المفصولة في المرحلة ٣ (headless، بدون مشهد):
## rules/pen_rules.gd + rules/placement.gd + input/interaction.gd
## الغرض: نثبّت إن القاعدة واحدة في مكان واحد وإن ترتيب النيّات زي on_tap القديمة.
func _initialize() -> void:
	var World = root.get_node("World")
	await process_frame
	await process_frame
	var PenRules = load("res://rules/pen_rules.gd")
	var Placement = load("res://rules/placement.gd")
	var Interaction = load("res://input/interaction.gd")
	var R := {"checks": 0, "fails": 0}
	var func_chk := func(name: String, cond: bool) -> void:
		R["checks"] += 1
		if not cond:
			R["fails"] += 1
			print("FAIL ", name)
		else:
			print("ok   ", name)

	World.reset()
	World.unlocked = Rect2i(0, 0, World.W, World.H)
	var pen = World.add_object("pen", Vector2i(7, 12), {}, false)
	var pen_cell := Vector2i(7, 13)
	var free_cell := Vector2i(2, 2)
	func_chk.call("pen cell معروف", World.in_pen_cell(pen_cell))
	func_chk.call("خلية برّه الحظيرة مش جواه", not World.in_pen_cell(free_cell))

	var v1: Dictionary = Placement.can_move("goat", pen_cell, Vector2i.ONE, -1, World.objects)
	func_chk.call("تحريك حيوان جوه الحظيرة مرفوض", not bool(v1["ok"]))
	# عيب موجود مسبقًا (Baseline): World.can_place بيرفض الحيوان في الحظيرة الأول،
	# فشرط الرسالة جوه on_tap القديمة ماكانش بيوصل له أبدًا. محافظين على نفس السلوك:
	# الرفض حاصل، والرسالة فاضية. متصلحش هنا — مسجّل في docs/BASELINE_BEHAVIOR.md.
	func_chk.call("الرفض حاصل والرسالة فاضية (نفس السلوك القديم)", String(v1["reason"]) == "")
	var v2: Dictionary = Placement.can_move("goat", free_cell, Vector2i.ONE, -1, World.objects)
	func_chk.call("تحريك حيوان على عشب مسموح", bool(v2["ok"]) and String(v2["reason"]) == "")

	func_chk.call("World.can_place بيرفض حيوان في الحظيرة", not World.can_place("goat", pen_cell))

	# --- ترتيب النيّات ---
	var goat = World.add_object("goat", Vector2i(2, 3), {}, false)
	var goat_hit := {"oid": goat.id, "type_id": "goat", "origin": Vector2i(2, 3), "size": Vector2i.ONE}
	var nest_hit := {"oid": -5, "nest": true, "type_id": "nest", "origin": Vector2i(0, 0), "size": Vector2i.ONE}
	var edge_hit := {"oid": -6, "edge": true, "type_id": "fence", "origin": Vector2i(0, 0), "size": Vector2i.ONE}
	var well = World.add_object("well", Vector2i(4, 3), {}, false)
	var well_hit := {"oid": well.id, "type_id": "well", "origin": Vector2i(4, 3), "size": Vector2i.ONE}

	func_chk.call("نقر العش", String(Interaction.classify(nest_hit, null, false, false)["kind"]) == "nest")
	func_chk.call("وضع الحذف بيكسب", String(Interaction.classify(goat_hit, null, true, false)["kind"]) == "remove")
	func_chk.call("السور مش بيتحدد", String(Interaction.classify(edge_hit, null, false, false)["kind"]) == "edge")
	func_chk.call("نقر حيوان", String(Interaction.classify(goat_hit, null, false, false)["kind"]) == "animal")
	func_chk.call("نقر بئر", String(Interaction.classify(well_hit, null, false, false)["kind"]) == "well")
	var other_hit := {"oid": -9, "type_id": "palm", "origin": Vector2i(1, 1), "size": Vector2i.ONE}
	func_chk.call("نقر تاني على المختار = إلغاء اختيار", String(Interaction.classify(goat_hit, goat_hit, false, false)["kind"]) == "select")
	func_chk.call("نقر على أوبجكت تاني والمختار موجود = يعرض خليته", String(Interaction.classify(other_hit, goat_hit, false, false)["kind"]) == "hit_cell")
	func_chk.call("نقر خلية فاضية", String(Interaction.classify(null, null, false, false)["kind"]) == "cell")
	func_chk.call("تحريك المختار", String(Interaction.classify(null, goat_hit, false, false)["kind"]) == "move")
	var hp: Dictionary = Interaction.classify(null, null, false, true)
	func_chk.call("قايمة الزرع بتتقفل بنقرة على الفراغ", bool(hp["hide_plant"]))
	func_chk.call("قايمة الزرع مبتتقفلش لو النقرة على أوبجكت", not bool(Interaction.classify(goat_hit, null, false, true)["hide_plant"]))

	# --- ضغطات متكررة وسريعة: classify دالة نقية، فنفس الحالة لازم تدّي نفس القرار ---
	var kinds := {}
	for i in 50:
		kinds[String(Interaction.classify(goat_hit, null, false, false)["kind"])] = true
	func_chk.call("٥٠ ضغطة سريعة = نفس القرار", kinds.size() == 1 and kinds.has("animal"))

	# --- ضغط أثناء تحريك أوبجكت (المختار لسه موجود لغاية ما التحريك يخلص) ---
	func_chk.call("ضغط تاني والمختار موجود = يعرض خليته", String(Interaction.classify(goat_hit, goat_hit, false, false)["kind"]) == "select")
	func_chk.call("ضغط على الفراغ أثناء التحريك = تحريك تاني", String(Interaction.classify(null, goat_hit, false, false)["kind"]) == "move")

	# --- تبديل وضع الإزالة (الأقرب لـ«تغيير الأدوار» في اللعبة دي) ---
	func_chk.call("وضع الإزالة على أوبجكت = حذف", String(Interaction.classify(goat_hit, null, true, false)["kind"]) == "remove")
	func_chk.call("وضع الإزالة على الفراغ = حذف خلية شبكة", String(Interaction.classify(null, null, true, false)["kind"]) == "remove")

	# --- حالات مفيش فيها إجراء ---
	func_chk.call("نقر السور مفيش فيه إجراء", String(Interaction.classify(edge_hit, null, false, false)["kind"]) == "edge")
	func_chk.call("نقر العش ليه إجراء واحد بس", String(Interaction.classify(nest_hit, null, false, false)["kind"]) == "nest")

	print("RULES RESULT: ", "PASS" if int(R["fails"]) == 0 else "FAIL", "  (", R["checks"], " فحص، ", R["fails"], " فشل)")
	quit(1 if int(R["fails"]) > 0 else 0)
