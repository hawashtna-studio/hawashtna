extends "res://scripts/demo.gd"
## فحص قياس (أداة بس): بيطبع مكان كل قطعة سور/حيطة على الشاشة في كادر اللقطة
## عشان سكربت القياس يعرف ياخد شريط تحت كل قطعة. الاستخدام:
##   --eprobe --cam 10,10 --size 12

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var cam := Vector3(10.0, 0.0, 10.0)
	var size := 12.0
	for i in range(args.size()):
		if args[i] == "--cam" and i + 1 < args.size():
			var p: PackedStringArray = args[i + 1].split(",")
			cam = Vector3(float(p[0]), 0.0, float(p[1]))
		elif args[i] == "--size" and i + 1 < args.size():
			size = float(args[i + 1])
	await _wait(1.2)
	main.iso_camera.target_pos = cam
	main.iso_camera.target_size = size
	var n := 0
	while n < 1200:
		await get_tree().process_frame
		n += 1
		var iso = main.iso_camera
		if iso.position.distance_to(iso.target_pos) < 0.01 and absf(iso.cam.size - iso.target_size) < 0.01:
			break
	var c3: Camera3D = main.iso_camera.cam
	for a in main.assets:
		var nm := String(a.get("name", ""))
		if not nm.begins_with("e_"):
			continue
		var nd = a.get("node", null)
		if nd == null:
			continue
		var wp: Vector3 = nd.global_position
		var sp: Vector2 = c3.unproject_position(wp)
		print("EPIECE ", nm, " origin=", a.get("origin"), " screen=", sp, " ww=", a.get("ww"), " wh=", a.get("wh"), " shadow=", (a.get("shadow") != null))
	print("EPROBE done pieces=", main.assets.size())
	get_tree().quit()
