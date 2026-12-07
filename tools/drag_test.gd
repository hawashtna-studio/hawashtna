extends "res://scripts/demo.gd"
## اختبار السحب المتواصل (بند ٣).
##   D1 سحب أوبجكت لخلية فاضية = بيتنقل فعلاً
##   D2 سحب لخلية مشغولة = بيترفض والأوبجكت ما بيتحركش
##   D3 اللمسة الواحدة لسه بتختار (السحب ما لغاش السلوك القديم)

const PlacementC := preload("res://rules/placement.gd")
var _fails := 0

func _check(name: String, cond: bool, extra := "") -> void:
	if cond:
		print("ok   ", name, " ", extra)
	else:
		_fails += 1
		print("FAIL ", name, " ", extra)

func _cell_pt(cell: Vector2i) -> Vector2:
	var w: Vector3 = main.footprint_center(cell, Vector2i.ONE)
	return main.iso_camera.cam.unproject_position(w)

func _obj_pt(o) -> Vector2:
	var vw = main.views.get(o.id, null)
	var base: Vector2 = main.iso_camera.cam.unproject_position(vw.node.global_position) if vw != null else _cell_pt(o.origin)
	for dy in [0, -20, -40, -60, 20, 40, 60, -80, 80]:
		for dx in [0, -20, 20, -40, 40, -60, 60]:
			var p: Vector2 = base + Vector2(dx, dy)
			var h = main._hit_asset(p)
			if h != null and int(h.get("oid", -1)) == int(o.id):
				return p
	return base

func _drag_from_to(a: Vector2, b: Vector2, shots := "") -> void:
	_touch(0, a, true)
	await _wait(0.06)
	var n := 10
	var prev := a
	for i in range(1, n + 1):
		var p: Vector2 = a.lerp(b, float(i) / float(n))
		_drag(0, p, p - prev)
		prev = p
		await _wait(0.03)
		if shots != "" and (i == 3 or i == 6 or i == 9):
			await _shot("/tmp/dragf%d.png" % i)
	_touch(0, b, false)

func _ready() -> void:
	await _wait(0.6)
	var cam = main.iso_camera
	cam.target_pos = Vector3(8, 0, 8)
	cam.target_size = 12.0
	await _wait(0.8)

	var obj = null
	for o in World.objects.values():
		if o.type in ["field", "well"] or Livestock.is_animal(o):
			continue
		var t: Vector2i = Vector2i(o.origin) + Vector2i(0, 3)
		var v: Dictionary = PlacementC.can_move(String(o.type), t, o.size(), o.id, World.objects)
		if bool(v.get("ok", false)):
			obj = o
			break
	if obj == null:
		print("FAIL no movable object")
		get_tree().quit()
		return
	print("D0 object=", obj.type, " origin=", obj.origin, " id=", obj.id)

	cam.target_pos = Vector3(obj.origin.x + 0.5, 0, obj.origin.y + 0.5)
	cam.target_size = 8.0
	await _wait(0.9)

	var from_p: Vector2 = _obj_pt(obj)
	var hh = main._hit_asset(from_p)
	print("DX from_p=", from_p, " ui_hit=", main.hud.ui_hit(from_p))
	if hh == null:
		print("DX hit=null")
	else:
		print("DX hit=", hh.get("type_id", "?"), " oid=", hh.get("oid", -1))

	# D1: سحب لخلية فاضية
	var target: Vector2i = Vector2i(obj.origin) + Vector2i(0, 3)
	var vm: Dictionary = PlacementC.can_move(String(obj.type), target, obj.size(), obj.id, World.objects)
	print("D1 target=", target, " can_move=", vm.get("ok", false), " reason=", vm.get("reason", ""))
	if bool(vm.get("ok", false)):
		await _drag_from_to(from_p, _cell_pt(target), "yes")
		await _wait(1.2)
		_check("D1 drag moved object", obj.origin == target, "origin=" + str(obj.origin) + " expected=" + str(target))

	# D2: سحب لخلية مشغولة
	var other = null
	for o in World.objects.values():
		if o.id != obj.id and o.type != "field":
			other = o
			break
	if other != null:
		var before: Vector2i = Vector2i(obj.origin)
		var busy: Dictionary = PlacementC.can_move(String(obj.type), other.origin, obj.size(), obj.id, World.objects)
		print("D2 busy_cell=", other.origin, " other=", other.type, " can_move=", busy.get("ok", false), " reason=", busy.get("reason", ""))
		await _drag_from_to(_obj_pt(obj), _cell_pt(other.origin))
		await _wait(1.2)
		_check("D2 busy cell rejected", Vector2i(obj.origin) == before, "origin=" + str(obj.origin) + " before=" + str(before))

	# D3: اللمسة الواحدة لسه بتختار
	main._select(null, false)
	main.cursor.visible = false
	var p: Vector2 = _obj_pt(obj)
	_touch(0, p, true)
	_touch(0, p, false)
	await _wait(0.6)
	var sel_ok: bool = main.selected != null and int(main.selected.get("oid", -1)) == int(obj.id)
	_check("D3 tap still selects", sel_ok, "selected=" + (str(main.selected.get("oid", -1)) if main.selected != null else "null"))

	print("DRAG RESULT: ", ("PASS" if _fails == 0 else "FAIL"), " (", _fails, " فشل)")
	get_tree().quit()
