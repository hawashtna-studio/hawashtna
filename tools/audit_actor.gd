extends "res://scripts/demo.gd"
## إعداد المرجع مطابق للمدقق: الأكتور = walkers[0]، الباقي مخفي، الأنيميشن متوقف على فريم 0،
## كاميرا (10,0,10) حجم 11، 1280×576، main.tscn من غير args.
## --auditactor PREFIX [--magenta] [--adj]
##   --magenta : الأكتور بلون 255,0,255 (نفس الـsilhouette) لعدّ بكسلاته بالظبط
##   --adj     : خلايا ملاصقة لواجهة كل مبنى (لازم تبان) وخلفه (لازم تختفي)
## لكل خلية كادر بالأكتور (a1) وكادر من غيره (b1)، وكمان a2/b2 في الوضع العادي لشيل ضوضاء الأنيميشن.

const CELLS := [Vector2i(6, 6), Vector2i(6, 7), Vector2i(10, 6), Vector2i(11, 6), Vector2i(10, 7), Vector2i(11, 7),
	Vector2i(10, 12), Vector2i(11, 12), Vector2i(10, 13), Vector2i(11, 13)]

var _w0 = null
var _act = null

func _freeze_pose() -> void:
	_act.set_base("idle")
	await get_tree().process_frame
	if _act.sprite != null:
		_act.sprite.stop()
		_act.sprite.frame = 0

func _build_adj() -> Array:
	var out := []
	for nm in ["house", "raakooba", "qashlaq"]:
		for a in main.assets:
			if String(a.get("name", "")) == nm:
				var org: Vector2i = a.get("origin")
				var sz: Vector2i = a.get("size")
				for yy in range(org.y, org.y + sz.y):
					out.append({"label": "%s_fx_%d_%d" % [nm, org.x + sz.x, yy], "cell": Vector2i(org.x + sz.x, yy)})
				for xx in range(org.x, org.x + sz.x):
					out.append({"label": "%s_fz_%d_%d" % [nm, xx, org.y + sz.y], "cell": Vector2i(xx, org.y + sz.y)})
				out.append({"label": "%s_bx_%d_%d" % [nm, org.x - 1, org.y], "cell": Vector2i(org.x - 1, org.y)})
				out.append({"label": "%s_bz_%d_%d" % [nm, org.x, org.y - 1], "cell": Vector2i(org.x, org.y - 1)})
				break
	return out

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix := "/tmp/fz/aa"
	var magenta := false
	var adj := false
	var bonly := false
	for i in range(args.size()):
		if args[i] == "--auditactor" and i + 1 < args.size():
			prefix = args[i + 1]
		if args[i] == "--magenta":
			magenta = true
		if args[i] == "--adj":
			adj = true
		if args[i] == "--bonly":
			bonly = true
	print("AUDIT start prefix=", prefix, " magenta=", magenta, " adj=", adj)
	await _wait(1.2)
	var mgr = main.walkers_mgr
	for i in range(mgr.walkers.size()):
		var w = mgr.walkers[i]
		if i == 0:
			_w0 = w
		else:
			w.visible = false
	if _w0 == null:
		print("AUDIT NO WALKER")
		get_tree().quit()
		return
	_w0._alive = false
	await _wait(0.9)
	_act = _w0.actor
	if _act == null or _act.sprite == null:
		print("AUDIT NO ACTOR SPRITE")
		get_tree().quit()
		return
	await _freeze_pose()
	if magenta:
		var t: Texture2D = _act.sprite.sprite_frames.get_frame_texture(_act.sprite.animation, 0)
		var img := t.get_image()
		img.convert(Image.FORMAT_RGBA8)
		for yy in img.get_height():
			for xx in img.get_width():
				var cc := img.get_pixel(xx, yy)
				img.set_pixel(xx, yy, Color(1, 0, 1, cc.a))
		var mtex := ImageTexture.create_from_image(img)
		var nsf := SpriteFrames.new()
		nsf.add_animation("mag")
		nsf.set_animation_loop("mag", false)
		nsf.add_frame("mag", mtex)
		_act.sprite.sprite_frames = nsf
		_act.sprite.play("mag")
		_act.sprite.stop()
		_act.sprite.frame = 0
		print("AUDIT magenta on")
	main.iso_camera.target_pos = Vector3(10.0, 0.0, 10.0)
	main.iso_camera.target_size = 11.0
	var n := 0
	while n < 900:
		await get_tree().process_frame
		n += 1
		var iso = main.iso_camera
		if iso.position.distance_to(iso.target_pos) < 0.002 and absf(iso.cam.size - iso.target_size) < 0.002:
			break
	main.iso_camera.set_process(false)
	main.iso_camera.set_physics_process(false)
	print("AUDIT cam frames=", n, " pos=", main.iso_camera.position, " size=", main.iso_camera.cam.size)
	await _wait(0.4)
	_w0.visible = false
	await _wait(0.3)
	await _shot(prefix + "_g1.png")
	await _wait(0.3)
	await _shot(prefix + "_g2.png")
	for a in main.assets.duplicate():
		if a.get("node") != null:
			a.node.visible = false
	await _wait(0.4)
	await _shot(prefix + "_ground1.png")
	await _wait(0.3)
	await _shot(prefix + "_ground2.png")
	for a in main.assets.duplicate():
		if a.get("node") != null:
			a.node.visible = true
	await _wait(0.4)
	if bonly:
		for a in main.assets.duplicate():
			if a.get("node") != null and not (String(a.get("name", "")) in ["house", "raakooba", "qashlaq"]):
				a.node.visible = false
		await _wait(0.4)
		print("AUDIT buildings-only on")
	var targets := []
	if bonly:
		targets = [{"label": "10_8", "cell": Vector2i(10, 8)}, {"label": "11_8", "cell": Vector2i(11, 8)},
			{"label": "11_7", "cell": Vector2i(11, 7)}, {"label": "10_7", "cell": Vector2i(10, 7)}]
	elif adj:
		targets = _build_adj()
	else:
		for c in CELLS:
			targets.append({"label": "%d_%d" % [c.x, c.y], "cell": c})
	var inv: Transform3D = main.iso_camera.cam.global_transform.affine_inverse()
	for tg in targets:
		var c: Vector2i = tg["cell"]
		_w0.position = World.cell_to_world(c)
		await _freeze_pose()
		_w0.visible = true
		await _wait(0.3)
		await _shot("%s_%s_a1.png" % [prefix, tg["label"]])
		if not magenta:
			await _wait(0.3)
			await _shot("%s_%s_a2.png" % [prefix, tg["label"]])
		var ad: float = (inv * _w0.global_position).z
		var o := World.object_at(c)
		var bd := 0.0
		var bname := ""
		if o != null:
			for a2 in main.assets:
				if String(a2.get("name", "")) == o.type and a2.get("origin") == o.origin:
					bd = (inv * a2.node.global_position).z
					bname = String(o.type)
					break
		var nearer := []
		for a3 in main.assets:
			if a3.get("node") != null:
				var d3: float = (inv * a3.node.global_position).z
				if d3 > ad + 0.001 and d3 < ad + 3.0:
					nearer.append({"n": String(a3.get("name", "")), "d": d3})
		nearer.sort_custom(func(p1, p2): return p1["d"] < p2["d"])
		var ntxt := ""
		for k in mini(4, nearer.size()):
			ntxt += "%s:%.3f " % [nearer[k]["n"], nearer[k]["d"]]
		var solid: bool = mgr.is_solid(c)
		print("AUDITROW %s cell=%d,%d solid=%s obj=%s bdepth=%.3f adepth=%.3f nearer=%s" % [
			tg["label"], c.x, c.y, str(solid), bname, bd, ad, ntxt])
		var r: Rect2 = _act.screen_rect(main.iso_camera.cam)
		print("AUDITR %s %.1f %.1f %.1f %.1f" % [tg["label"], r.position.x, r.position.y, r.size.x, r.size.y])
		_w0.visible = false
		await _wait(0.3)
		await _shot("%s_%s_b1.png" % [prefix, tg["label"]])
		if not magenta:
			await _wait(0.3)
			await _shot("%s_%s_b2.png" % [prefix, tg["label"]])
	print("AUDIT end")
	get_tree().quit()
