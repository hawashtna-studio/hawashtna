extends "res://scripts/demo.gd"
## لقطة مضبوطة على البوابة: بتستنى الكاميرا توصل لهدفها فعلاً (شرط، مش عدد فريمات)
## وبعدين بتصوّر — عشان الكادر يبقى هو هو في «قبل» و«بعد».
## الاستخدام: --gateshot --gout /tmp/x.png --cam 9.5,4 --size 4

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var path := "/tmp/gate.png"
	var cam := Vector3(9.5, 0.0, 4.0)
	var size := 4.0
	var keep_hud := false
	var hide_e := false
	for i in range(args.size()):
		if args[i] == "--gout" and i + 1 < args.size():
			path = args[i + 1]
		elif args[i] == "--cam" and i + 1 < args.size():
			var p: PackedStringArray = args[i + 1].split(",")
			cam = Vector3(float(p[0]), 0.0, float(p[1]))
		elif args[i] == "--size" and i + 1 < args.size():
			size = float(args[i + 1])
		elif args[i] == "--hidee":
			hide_e = true
		elif args[i] == "--hud":
			keep_hud = true
		elif args[i] == "--yaw" and i + 1 < args.size():
			main.iso_camera.rotation_degrees.y = float(args[i + 1])
		elif args[i] == "--fence" and i + 1 < args.size():
			GameState.fence_kind = args[i + 1]
			main.refit_fence()
	await _wait(1.2)
	main.hud.stats_on = false
	if not keep_hud:
		main.hud.visible = false
		if main.get("ui_root") != null:
			main.ui_root.visible = false
	main.iso_camera.target_pos = cam
	main.iso_camera.target_size = size
	var n := 0
	while n < 1200:
		await get_tree().process_frame
		n += 1
		var iso = main.iso_camera
		if iso.position.distance_to(iso.target_pos) < 0.01 and absf(iso.cam.size - iso.target_size) < 0.01:
			break
	print("GATESHOT settled frames=", n, " pos=", main.iso_camera.position, " target=", main.iso_camera.target_pos, " size=", main.iso_camera.cam.size)
	for a2 in main.assets:
		var nm2 := String(a2.get("name", ""))
		if nm2.find("gate") >= 0:
			var nd = a2.get("node", null)
			if nd != null:
				print("GATE ", nm2, " origin=", a2.get("origin"), " world=", nd.global_position, " screen=", main.iso_camera.cam.unproject_position(nd.global_position))
	for o in World.objects.values():
		var d2: float = Vector2(o.origin.x - 9, o.origin.y - 4).length()
		if d2 <= 2.5:
			print("NEAR ", o.type, " origin=", o.origin, " size=", o.size)
	if hide_e:
		for a3 in main.assets:
			if String(a3.get("name", "")).begins_with("e_") and a3.get("node", null) != null:
				a3.node.visible = false
		await _wait(0.2)
	await _wait(0.4)
	await _shot(path)
	get_tree().quit()
