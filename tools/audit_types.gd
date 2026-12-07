extends "res://scripts/demo.gd"
## عدّ أنواع الأصول الظاهرة في المشهد + كشف أي سبرايت ثابت من نوع npc.
## الاستخدام: --audittypes

func _ready() -> void:
	await _wait(1.0)
	var by_type := {}
	var npc := []
	for o in World.objects.values():
		by_type[o.type] = int(by_type.get(o.type, 0)) + 1
		var cat := String(ItemDB.def(o.type).get("category", ""))
		if cat == "npc":
			npc.append("%s@%d,%d" % [o.type, o.origin.x, o.origin.y])
	print("TYPES ", by_type)
	print("NPC_COUNT ", npc.size(), " ", npc)
	var stat := 0
	var anim := 0
	for a in main.assets:
		if a.get("oid", null) != null:
			if a.get("actor", null) != null:
				anim += 1
			else:
				stat += 1
	print("ASSETS_ANIM ", anim, " ASSETS_STATIC ", stat)
	var walker_static := 0
	if main.get("walkers_mgr") != null:
		for w in main.walkers_mgr.walkers:
			if w.actor == null:
				walker_static += 1
	print("WALKER_STATIC ", walker_static, " WALKERS ", main.walkers_mgr.walkers.size() if main.get("walkers_mgr") != null else -1)
	get_tree().quit()
