extends "res://scripts/demo.gd"
## فحص إشغال (أداة بس): بيطبع لكل خلية سبب رفض الأصل — تضاريس، حدود، محجوز، مشغول.
## الاستخدام: --occprobe

const SPECS := [
	["acacia", 12, 6], ["stall", 13, 12], ["eltayeb", 13, 10], ["field", 12, 9],
	["palm", 5, 5], ["sidr", 14, 11], ["well", 14, 8],
]

func _ready() -> void:
	await _wait(1.2)
	for sp in SPECS:
		var t: String = sp[0]
		var o := Vector2i(sp[1], sp[2])
		var s: Vector2i = ItemDB.size_of(t)
		var ok: bool = World.can_place(t, o)
		print("OCC ", t, " at ", o, " size=", s, " can_place=", ok)
		for x in s.x:
			for y in s.y:
				var c := o + Vector2i(x, y)
				var ter: String = World.terrain_name(World.terrain_at(c)) if World.has_method("terrain_name") else str(World.terrain_at(c))
				var ob = World.object_at(c)
				print("   cell ", c, " terrain=", ter, " unlocked=", World.unlocked.has_point(c), " reserved=", World.reserved.has(c), " object=", (ob.type if ob != null else "-"))
	# اقتراح أقرب خلية صالحة لكل أصل فشل، بالترتيب، مع تحديث الإشغال بينهم
	for sp in SPECS:
		var t2: String = sp[0]
		var o2 := Vector2i(sp[1], sp[2])
		if World.can_place(t2, o2):
			continue
		var best := Vector2i(-1, -1)
		var best_d := 1e9
		for z in range(World.unlocked.position.y, World.unlocked.end.y):
			for x in range(World.unlocked.position.x, World.unlocked.end.x):
				var c2 := Vector2i(x, z)
				if not World.can_place(t2, c2):
					continue
				var dd: float = Vector2(c2 - o2).length()
				if dd < best_d:
					best_d = dd
					best = c2
		if best.x >= 0:
			var made = World.add_object(t2, best, {}, true)
			print("MOVE ", t2, " from ", o2, " to ", best, " dist=", snappedf(best_d, 0.01), " placed=", made != null)
		else:
			print("MOVE ", t2, " from ", o2, " to NONE")
	get_tree().quit()
