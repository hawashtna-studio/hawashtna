extends "res://scripts/demo.gd"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var path := "/tmp/shot.png"
	var cam := Vector3(10.0, 0.0, 9.0)
	var size := 9.5
	var show_hud := true
	for i in range(args.size()):
		if args[i] == "--shot" and i + 1 < args.size():
			path = args[i + 1]
		elif args[i] == "--cam" and i + 1 < args.size():
			var p: PackedStringArray = args[i + 1].split(",")
			cam = Vector3(float(p[0]), 0.0, float(p[1]))
		elif args[i] == "--size" and i + 1 < args.size():
			size = float(args[i + 1])
		elif args[i] == "--nohud":
			show_hud = false
	# أداة لقطات فقط: تجميد ساعة المحرك. مابيتشغّلش في اللعب العادي.
	var prev_time_scale := Engine.time_scale
	var freeze_mode := "start" if "--freeze0" in args else ("capture" if "--freeze" in args else "")
	if freeze_mode == "start":
		Engine.time_scale = 0.0
	if "--edges" in args:
		var ks := World.edges.keys()
		ks.sort()
		for k in ks:
			var e: Dictionary = World.edges[k]
			print("E ", k, " ", int(e.x), int(e.z), int(e.gx), int(e.gz))
		print("E unlocked=", World.unlocked, " count=", ks.size())
		Engine.time_scale = prev_time_scale
		get_tree().quit()
		return
	await _wait(1.2)
	main.hud.stats_on = false
	if not show_hud:
		main.hud.visible = false
		if main.get("ui_root") != null:
			main.ui_root.visible = false
	main.iso_camera.target_pos = cam
	main.iso_camera.target_size = size
	await _wait(1.6)
	if "--barn" in args:
		GameState.add_item("corn", 4); GameState.add_item("molokhia", 3); GameState.add_item("okra", 2)
		GameState.add_item("egg", 5); GameState.add_item("milk", 2); GameState.add_item("flour", 3)
		GameState.set_reserved({"corn": 2})
		main.hud.toggle_barn()
		main.hud._barn_sel = {"molokhia": true, "egg": true}
		main.hud._barn_refresh()
		if "--crops" in args:
			main.hud._barn_tab = "crops"; main.hud._barn_refresh()
	if "--millnew" in args:
		GameState.coins = 50000; GameState.level = 10
		var spot = null
		for st in 5:
			World.expand()
			await _wait(0.4)
			spot = World.find_free_spot("mill")
			print("MN step ", st + 1, " unlocked=", World.unlocked, " spot=", spot, " score=", World.last_spot_score)
			if World.last_spot_score >= 2:
				break
		var mo = World.add_object("mill", spot)
		GameState.add_item("corn", 2)
		Livestock.feed(mo.id)
		await _wait(1.0)
		mo.state["started_at"] = Livestock.now() - 5.0
		main.iso_camera.target_pos = Vector3(spot.x + 1.0, 0, spot.y + 1.2)
		await _wait(1.0)
	if "--mill" in args:
		GameState.add_item("corn", 6)
		for o in World.objects.values():
			if o.type == "mill":
				print("MILL feed=", Livestock.feed(o.id), " state=", o.state)
		await _wait(1.0)
		for o in World.objects.values():
			if o.type == "mill":
				o.state["started_at"] = Livestock.now() - 5.0
		await _wait(0.5)
		for k in main._smoke:
			var sp = main._smoke[k]
			print("SMOKE ", sp.visible)
	if "--shop" in args:
		main.hud.show_shop()
		await _wait(0.4)
	if "--fence" in args:
		var fi := args.find("--fence")
		if fi >= 0 and fi + 1 < args.size():
			GameState.fence_kind = args[fi + 1]
			main.refit_fence()
			await _wait(0.6)
	if "--dry" in args:
		var i := 0
		for o in World.objects.values():
			if o.type == "field" and o.state.has("crop"):
				o.state["crop"] = "molokhia"
				o.state["grown"] = float(ItemDB.crop("molokhia").get("grow_seconds", 60)) * 0.4
				o.state["wet"] = (i == 1) or ("--wet" in args)
				o.state["last"] = Farm.now()
				i += 1
		Farm.jar = 7
		Farm.well_stock = 4
		Farm.well_last = Farm.now() - 6.0
		await _wait(0.8)
	if "--nofield" in args:
		main.layers_hidden = {"fields": true}
		main.apply_layers()
		await _wait(0.5)
	if "--layers" in args:
		main.layers_hidden = {"trees": true, "fences": true}
		main.apply_layers()
		main.hud.toggle_hub()
		main.hud.toggle_layers()
	if "--orders" in args:
		# أداة لقطات فقط: بتفتح شاشة الطلبات للتصوير. مش بتتشاف في تشغيل اللعبة العادي.
		main.hud._toggle_orders()
		await _wait(0.4)
	if "--hub" in args:
		main.hud.toggle_hub()
	if "--daily" in args:
		var tk: Array = Quests.daily["tasks"]
		tk[0]["progress"] = tk[0]["count"]
		tk[1]["progress"] = tk[1]["count"]; tk[1]["claimed"] = true
		tk[2]["progress"] = 1
		main.hud.toggle_daily()
	if "--place" in args:
		var pi := args.find("--place")
		if pi >= 0 and pi + 1 < args.size():
			var spec: String = args[pi + 1]
			var parts: PackedStringArray = spec.split(",")
			var tid: String = parts[0]
			var spot = null
			if parts.size() >= 3:
				spot = Vector2i(int(parts[1]), int(parts[2]))
			else:
				spot = World.find_free_spot(tid)
			print("PLACE ", tid, " at ", spot, " score=", World.last_spot_score)
			if spot != null:
				var po = World.add_object(tid, spot, {}, false)
				print("PLACED ", po)
				await _wait(0.8)
				main.iso_camera.target_pos = Vector3(spot.x + 1.5, 0, spot.y + 1.5)
				await _wait(0.6)
	if "--goats" in args:
		var spots := [Vector2i(6, 12), Vector2i(7, 12), Vector2i(6, 13)]
		var gi := args.find("--goats")
		if gi >= 0 and gi + 1 < args.size():
			var list := args[gi + 1].split(";")
			spots = []
			for one in list:
				var xy: PackedStringArray = one.split(",")
				spots.append(Vector2i(int(xy[0]), int(xy[1])))
		for c in spots:
			var go = World.add_object("goat", c, {}, false)
			if go != null and "--quiet" in args:
				go.state = {"started_at": Livestock.now()}
			print("GOAT ", c, " -> ", go)
		await _wait(1.0)
		for o in World.objects.values():
			if o.type == "pen" or o.type == "goat":
				var v = main.views.get(o.id, null)
				print("POS ", o.type, " origin=", o.origin, " node=", (v.node.global_position if v != null else Vector3.ZERO), " z=", ((v.node.global_position.x + v.node.global_position.z) if v != null else -1.0))
	await _wait(0.8)
	if freeze_mode == "capture":
		# نجمّد بعد ما المشهد اكتمل وقبل اللقطة مباشرة.
		Engine.time_scale = 0.0
		await get_tree().process_frame
	await _shot(path)
	Engine.time_scale = prev_time_scale
	get_tree().quit()
