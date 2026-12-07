extends "res://scripts/demo.gd"
## إعداد المرجع بتاع المدقق: main.tscn من غير args، level 1، كاميرا (10,0,10) حجم 11، 1280×576.
## بيصوّر كادر فاضي، وبعدها بيحط أكتور على فريم 0 في كل خلية ويصوّرها.
## الاستخدام: HAW_FRESH=1 HAW_SAVE=/tmp/ao.json -- --auditactor /tmp/fz/aa

const ActorC := preload("res://scripts/animated_actor.gd")
const CELLS := [Vector2i(6, 6), Vector2i(6, 7), Vector2i(10, 6), Vector2i(11, 6), Vector2i(10, 7), Vector2i(11, 7),
	Vector2i(10, 12), Vector2i(11, 12), Vector2i(10, 13), Vector2i(11, 13)]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix := "/tmp/fz/aa"
	for i in range(args.size()):
		if args[i] == "--auditactor" and i + 1 < args.size():
			prefix = args[i + 1]
	await _wait(1.2)
	main.hud.visible = false
	if main.get("ui_root") != null:
		main.ui_root.visible = false
	if main.get("walkers_mgr") != null:
		for w in main.walkers_mgr.walkers:
			w.queue_free()
		main.walkers_mgr.walkers.clear()
	for a in main.assets:
		var act = a.get("actor", null)
		if act != null and act.sprite != null:
			act.sprite.stop()
			act.sprite.frame = 0
	main.iso_camera.target_pos = Vector3(10.0, 0.0, 10.0)
	main.iso_camera.target_size = 11.0
	var n := 0
	while n < 1200:
		await get_tree().process_frame
		n += 1
		var iso = main.iso_camera
		if iso.position.distance_to(iso.target_pos) < 0.01 and absf(iso.cam.size - iso.target_size) < 0.01:
			break
	await _wait(0.5)
	await _shot(prefix + "_base.png")
	print("AUDIT base ", prefix + "_base.png")
	for c in CELLS:
		var a = ActorC.new()
		main.add_child(a)
		if not a.setup("char"):
			print("AUDIT setup FAILED")
			break
		a.position = Vector3(float(c.x) + 0.5, 0.0, float(c.y) + 0.5)
		a.set_base("idle")
		await _wait(0.2)
		if a.sprite != null:
			a.sprite.stop()
			a.sprite.frame = 0
		await _wait(0.15)
		var p := "%s_%d_%d.png" % [prefix, c.x, c.y]
		await _shot(p)
		print("AUDIT cell ", c.x, ",", c.y, " ", p)
		a.queue_free()
		await _wait(0.15)
	get_tree().quit()
