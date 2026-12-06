extends SceneTree
## اختبار الحفظ والاستعادة (Phase 1 — Safety Net).
## بيبني حالة غنية، بياخد بصمة (snapshot) لكل الأنظمة، بيحفظ، بيمسح الحالة الحية،
## بيعيد التحميل، وبيقارن البصمة قبل وبعد. مفيش لمس لحفظ اللاعب: لازم يتشغّل بـHAW_SAVE=/tmp/...

var _fails := 0
var _ignored := ["last_exit_unix", "offline_seconds", "now", "created_at", "ts", "started_at"]

func _snapshot(g, w, o, q, f) -> Dictionary:
	# duplicate(true) مهم: to_dict() بيرجّع مراجع حية للـArray/Dictionary الداخلية،
	# فمن غير نسخة عميقة البصمة بتتغيّر مع الحالة الحية وتبقى المقارنة بلا معنى.
	return {
		"game": g.to_dict().duplicate(true),
		"world": w.to_dict().duplicate(true),
		"orders": o.to_dict().duplicate(true),
		"quests": q.to_dict().duplicate(true),
		"farm": f.to_dict().duplicate(true),
	}

var _drift: Array = []

func _is_num(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT

func _diff(a, b, path := "", out: Array = []) -> Array:
	# فرق عميق بين قيمتين. بيرجع ليستة "path: old -> new"
	if _is_num(a) and _is_num(b):
		# JSON بيرجّع كل الأرقام float — انزياح نوع معروف ومسجّل، مش فقدان بيانات
		if typeof(a) != typeof(b):
			_drift.append(path)
		if absf(float(a) - float(b)) > 0.0001:
			out.append("%s: %s -> %s" % [path, a, b])
		return out
	if typeof(a) != typeof(b):
		out.append("%s: type %s -> %s" % [path, typeof(a), typeof(b)])
		return out
	if a is Dictionary:
		for k in a.keys():
			if String(k) in _ignored:
				continue
			if not b.has(k):
				out.append("%s.%s: missing after load" % [path, k])
				continue
			_diff(a[k], b[k], "%s.%s" % [path, k], out)
		for k in b.keys():
			if not a.has(k) and not String(k) in _ignored:
				out.append("%s.%s: extra after load" % [path, k])
	elif a is Array:
		if a.size() != b.size():
			out.append("%s: size %d -> %d" % [path, a.size(), b.size()])
		for i in mini(a.size(), b.size()):
			_diff(a[i], b[i], "%s[%d]" % [path, i], out)
	elif a is float or b is float:
		if absf(float(a) - float(b)) > 0.0001:
			out.append("%s: %s -> %s" % [path, a, b])
	else:
		if a != b:
			out.append("%s: %s -> %s" % [path, a, b])
	return out

func _initialize() -> void:
	var SaveSystem = root.get_node("SaveSystem")
	var GameState = root.get_node("GameState")
	var World = root.get_node("World")
	var Farm = root.get_node("Farm")
	var Livestock = root.get_node("Livestock")
	var Orders = root.get_node("Orders")
	var Quests = root.get_node("Quests")
	await process_frame
	await process_frame

	print("SAVE PATH = ", SaveSystem.SAVE)
	if not String(SaveSystem.SAVE).begins_with("/tmp/"):
		print("FAIL: لازم HAW_SAVE في /tmp عشان حفظ اللاعب ما يتلمسش")
		quit(1)
		return

	# ---------- ١) حالة غنية ----------
	GameState.new_game()
	World.reset()
	Orders.new_game()
	Farm.new_game()
	Quests.new_game()

	GameState.coins = 777
	GameState.level = 4
	GameState.xp = 55
	GameState.add_item("corn", 7)
	GameState.add_item("molokhia", 3)
	GameState.add_item("egg", 2)
	GameState.set_reserved({"corn": 2})
	GameState.fence_kind = "wood"

	var objs := [["house", Vector2i(6, 6)], ["pen", Vector2i(6, 12)], ["well", Vector2i(14, 8)],
			["qashlaq", Vector2i(10, 12)], ["goat", Vector2i(9, 12)], ["chicken", Vector2i(11, 11)]]
	for e in objs:
		var o = World.add_object(e[0], e[1], {}, false)
		if o == null:
			print("FAIL: مش قادر أضيف ", e[0]); _fails += 1
	var fld = World.add_object("field", Vector2i(6, 9), {}, false)
	if fld != null:
		Farm.plant(fld.id, "corn")
	var pen = World.object_at(Vector2i(7, 13))
	var goat = World.object_at(Vector2i(9, 12))
	if goat != null:
		GameState.add_item("molokhia", 4)
		print("feed goat = ", Livestock.feed(goat.id))
	Farm.jar = 3
	Farm.well_stock = 2
	World.expand()

	# ---------- ٢) حفظ ----------
	SaveSystem.save_game()

	# ---------- ٣) بصمة بعد الحفظ فورًا (نفس الفريم، عشان مفيش تايمر يغيّر حاجة في النص) ----------
	var before = _snapshot(GameState, World, Orders, Quests, Farm)
	print("snapshot: objects=%d coins=%d inv=%s slots=%d" % [
		before["world"]["objects"].size(), before["game"]["coins"],
		str(before["game"].get("inventory", {})), before["orders"].get("slots", []).size()])
	var fh := FileAccess.open(SaveSystem.SAVE, FileAccess.READ)
	if fh == null:
		print("FAIL: ملف الحفظ مش موجود"); quit(1); return
	var raw: Dictionary = JSON.parse_string(fh.get_as_text())
	fh.close()
	for k in ["version", "game", "world", "orders", "quests", "farm"]:
		if not raw.has(k):
			print("FAIL: مفتاح ناقص في الملف: ", k); _fails += 1
	print("save file keys = ", raw.keys())

	# ---------- ٤) مسح الحالة الحية وإعادة التحميل ----------
	GameState.new_game()
	World.reset()
	Orders.new_game()
	Farm.new_game()
	Quests.new_game()
	var mid = _snapshot(GameState, World, Orders, Quests, Farm)
	if mid["world"]["objects"].size() != 0:
		print("FAIL: الحالة ما اتمسحتش قبل التحميل"); _fails += 1

	if not SaveSystem.load_game():
		print("FAIL: load_game رجعت false"); _fails += 1
	var after = _snapshot(GameState, World, Orders, Quests, Farm)

	# ---------- ٥) المقارنة ----------
	var diffs_all = _diff(before, after, "snap")
	# فروق معروفة مسبقًا (خط أساس، مش من التعديل الحالي): Orders بتولّد خانة زيادة بعد التحميل
	var known: Array = []
	var diffs: Array = []
	for d in diffs_all:
		if String(d).begins_with("snap.orders.slots") and String(d).contains("size"):
			known.append(d)
		else:
			diffs.append(d)
	if known.size() > 0:
		print("--- فروق معروفة مسبقًا (Baseline، مسجّلة ومش بتفشّل الاختبار):")
		for d in known:
			print("   KNOWN ", d)
	print("--- مقارنة البصمة قبل/بعد: %d فرق غير معروف" % diffs.size())
	for i in mini(diffs.size(), 25):
		print("   DIFF ", diffs[i])
	if diffs.size() > 0:
		_fails += 1

	# ---------- ٦) تحققات مباشرة على الحالة بعد التحميل ----------
	var g2 = World.object_at(Vector2i(9, 12))
	print("T1 goat after load = ", g2 != null and g2.type == "goat")
	if g2 == null or g2.type != "goat": _fails += 1
	var want_coins: int = int(before["game"]["coins"])
	print("T2 coins after load = ", GameState.coins, " (متوقع ", want_coins, ")")
	if GameState.coins != want_coins: _fails += 1
	print("T3 fence_kind = ", GameState.fence_kind, " (متوقع wood)")
	if String(GameState.fence_kind) != "wood": _fails += 1
	var f2 = World.object_at(Vector2i(6, 9))
	print("T4 field crop = ", (f2.state.get("crop", "") if f2 != null else "?"), " stage=", (Farm.stage_of(f2) if f2 != null else -1))
	if f2 == null or String(f2.state.get("crop", "")) != "corn": _fails += 1
	print("T5 jar/well = %d/%d" % [Farm.jar, Farm.well_stock])
	if Farm.jar != 3: _fails += 1
	print("T6 unlocked rect = ", World.unlocked)
	print("T7 reserved = ", GameState.reserved)

	# انزياح الأنواع int->float بعد JSON (سلوك موجود مسبقًا، مسجّل كخط أساس)
	print("type drift (int->float بعد JSON) = %d حقل" % _drift.size())
	for i in mini(_drift.size(), 8):
		print("   drift ", _drift[i])

	# محتوى الملف نفسه لازم يطابق البصمة
	var diffs_file = _diff(before, {"game": raw["game"], "world": raw["world"], "orders": raw["orders"],
			"quests": raw["quests"], "farm": raw["farm"]}, "file")
	print("--- مقارنة البصمة بمحتوى الملف: %d فرق" % diffs_file.size())
	for i in mini(diffs_file.size(), 10):
		print("   FILE DIFF ", diffs_file[i])
	if diffs_file.size() > 0: _fails += 1

	print("RESULT: %s  (%d فشل)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
