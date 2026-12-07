extends "res://scripts/demo.gd"
## إعداد المرجع مطابق للمدقق: الأكتور = walkers[0] (مش ActorC خام)، الباقي مخفي،
## الأنيميشن متوقف على فريم 0، كاميرا (10,0,10) حجم 11، 1280×576، main.tscn من غير args.
## لكل خلية: كادرين بالأكتور (a1,a2) وكادرين من غيره (b1,b2) — كده ضوضاء الأنيميشن
## (ماء/نخل/فراخ) بتتشال من القياس بدل ما تتحسب تسريب.
## الاستخدام: HAW_FRESH=1 HAW_SAVE=/tmp/ao.json -- --auditactor /tmp/fz/aa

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

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix := "/tmp/fz/aa"
	var magenta := false
	for i in range(args.size()):
		if args[i] == "--auditactor" and i + 1 < args.size():
			prefix = args[i + 1]
		if args[i] == "--magenta":
			magenta = true
	print("AUDIT start prefix=", prefix)
	await _wait(1.2)
	var mgr = main.walkers_mgr
	print("AUDIT walkers=", mgr.walkers.size())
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
	print("AUDIT actor=", _act != null, " type=", _w0.type_id)
	if _act == null or _act.sprite == null:
		print("AUDIT NO ACTOR SPRITE")
		get_tree().quit()
		return
	print("AUDIT sprite tex=", _act.sprite.sprite_frames.get_frame_texture(_act.sprite.animation, 0).get_size() if _act.sprite.animation != "" else Vector2.ZERO)
	await _freeze_pose()
	main.iso_camera.target_pos = Vector3(10.0, 0.0, 10.0)
	main.iso_camera.target_size = 11.0
	var n := 0
	while n < 900:
		await get_tree().process_frame
		n += 1
		var iso = main.iso_camera
		if iso.position.distance_to(iso.target_pos) < 0.002 and absf(iso.cam.size - iso.target_size) < 0.002:
			break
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
	for c in CELLS:
		_w0.position = World.cell_to_world(c)
		await _freeze_pose()
		_w0.visible = true
		await _wait(0.3)
		await _shot("%s_%d_%d_a1.png" % [prefix, c.x, c.y])
		if not magenta:
			await _wait(0.3)
			await _shot("%s_%d_%d_a2.png" % [prefix, c.x, c.y])
		var inv: Transform3D = main.iso_camera.cam.global_transform.affine_inverse()
		var ad: float = (inv * _w0.global_position).z
		var near := ""
		for a in main.assets:
			if a.get("node") != null:
				var d2: float = (inv * a.node.global_position).z
				if absf(d2 - ad) < 4.0:
					near += "%s:%.3f " % [String(a.get("name", "")), d2]
		print("AUDITDEPTH %d,%d actor=%.3f near=%s" % [c.x, c.y, ad, near])
		var r: Rect2 = _act.screen_rect(main.iso_camera.cam)
		print("AUDITR %d,%d %.1f %.1f %.1f %.1f" % [c.x, c.y, r.position.x, r.position.y, r.size.x, r.size.y])
		_w0.visible = false
		await _wait(0.3)
		await _shot("%s_%d_%d_b1.png" % [prefix, c.x, c.y])
		if not magenta:
			await _wait(0.3)
			await _shot("%s_%d_%d_b2.png" % [prefix, c.x, c.y])
		var occ := ""
		for o in World.objects.values():
			var s2: Vector2i = o.size()
			if c.x >= o.origin.x and c.x < o.origin.x + s2.x and c.y >= o.origin.y and c.y < o.origin.y + s2.y:
				occ += "%s@%d,%d " % [o.type, o.origin.x, o.origin.y]
		print("AUDITOBJ %d,%d %s" % [c.x, c.y, occ])
		print("AUDIT cell ", c.x, ",", c.y)
	print("AUDIT end")
	get_tree().quit()
