extends "res://scripts/demo.gd"
## لقطة الشخصية جوه اللعبة: بتحط الأربع حركات جنب البيت وبتطبع طول كل واحدة بالبكسل.
## الاستخدام: --charshot --gout /tmp/x.png --cam 7,8 --size 5 [--clip idle|walk|jump|harvest] [--at 6,8]

const ActorC := preload("res://scripts/animated_actor.gd")

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var path := "/tmp/char.png"
	var cam := Vector3(7.0, 0.0, 8.0)
	var size := 5.0
	var clip := ""
	var at := Vector2i(6, 8)
	var ids: PackedStringArray = PackedStringArray(["char"])
	for i in range(args.size()):
		if args[i] == "--gout" and i + 1 < args.size():
			path = args[i + 1]
		elif args[i] == "--cam" and i + 1 < args.size():
			var p: PackedStringArray = args[i + 1].split(",")
			cam = Vector3(float(p[0]), 0.0, float(p[1]))
		elif args[i] == "--size" and i + 1 < args.size():
			size = float(args[i + 1])
		elif args[i] == "--clip" and i + 1 < args.size():
			clip = args[i + 1]
		elif args[i] == "--ids" and i + 1 < args.size():
			ids = args[i + 1].split(",")
		elif args[i] == "--at" and i + 1 < args.size():
			var q: PackedStringArray = args[i + 1].split(",")
			at = Vector2i(int(q[0]), int(q[1]))
	await _wait(1.2)
	main.hud.stats_on = false
	main.hud.visible = false
	if main.get("ui_root") != null:
		main.ui_root.visible = false
	var states := ["idle", "walk", "jump", "harvest"] if clip == "" else [clip]
	if clip == "none":
		states = []
	if "--nowalk" in args and main.get("walkers_mgr") != null:
		for w2 in main.walkers_mgr.walkers:
			w2.queue_free()
		main.walkers_mgr.walkers.clear()
		await _wait(0.3)
	if "--hidehouse" in args:
		for a2 in main.assets.duplicate():
			if String(a2.get("name","")) == "house" and a2.get("node") != null:
				a2.node.queue_free()
		await _wait(0.3)
	var made := []
	var list: Array = states if ids.size() == 1 else Array(ids)
	for k in list.size():
		var aid: String = ids[0] if ids.size() == 1 else ids[k]
		var a = ActorC.new()
		main.add_child(a)
		if not a.setup(aid):
			print("CHAR setup FAILED for ", aid)
			break
		a.position = World.cell_to_world(at + Vector2i((k % 3) * 2, (k / 3) * 2))
		var cl: String = states[0] if states.size() > 0 else "idle"
		if cl == "jump":
			a.play_once("jump")
		else:
			a.set_base(cl)
		made.append([aid + ":" + cl, a])
	main.iso_camera.target_pos = cam
	main.iso_camera.target_size = size
	var n := 0
	while n < 1200:
		await get_tree().process_frame
		n += 1
		var iso = main.iso_camera
		if iso.position.distance_to(iso.target_pos) < 0.01 and absf(iso.cam.size - iso.target_size) < 0.01:
			break
	# نستنى شوية عشان الحركة تبان في منتصفها
	await _wait(0.9)
	for m3 in made:
		var c3b: Camera3D = main.iso_camera.cam
		var inv: Transform3D = c3b.global_transform.affine_inverse()
		var az: float = (inv * m3[1].global_position).z
		print("DEPTH actor ", m3[0], " z=", snappedf(az, 0.0001))
		for a3 in main.assets:
			var o3 = a3.get("origin", null)
			if o3 == null:
				continue
			if absi(o3.x - at.x) <= 3 and absi(o3.y - at.y) <= 3 and a3.get("node") != null:
				var sz: float = (inv * a3.node.global_position).z
				print("DEPTH asset ", a3.get("name", "?"), " @", o3.x, ",", o3.y, " z=", snappedf(sz, 0.0001))
	var c3: Camera3D = main.iso_camera.cam
	for m in made:
		var r: Rect2 = m[1].screen_rect(c3)
		var wp: Vector3 = m[1].global_position
		print("CHAR ", m[0], " screen=", c3.unproject_position(wp), " rect=", r, " h_px=", snappedf(r.size.y, 0.1), " w_px=", snappedf(r.size.x, 0.1), " camsize=", snappedf(c3.size, 0.01))
	print("CHAR frames=", n, " camsize=", snappedf(c3.size, 0.01))
	if main.get("walkers_mgr") != null:
		for w in main.walkers_mgr.walkers:
			print("WALKER type=", w.type_id, " cell=", w.cell, " has_actor=", w.actor != null, " screen=", c3.unproject_position(w.global_position))
	for m2 in made:
		var sp = m2[1].sprite
		if sp != null:
			print("CLIP ", m2[0], " anim=", sp.animation, " frame=", sp.frame, " playing=", sp.is_playing())
	for bi in 3:
		await _wait(0.25)
		var pth := path if bi == 0 else path.replace(".png", "_%d.png" % (bi + 1))
		await _shot(pth)
		if made.size() > 0 and made[0][1].sprite != null:
			print("BURST ", bi + 1, " frame=", made[0][1].sprite.frame)
	get_tree().quit()
