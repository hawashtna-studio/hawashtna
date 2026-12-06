extends "res://scripts/demo.gd"

func _field_at(x: int, z: int):
	for o in World.objects.values():
		if o.type == "field" and o.origin == Vector2i(x, z):
			return o
	return null

func _well():
	for o in World.objects.values():
		if o.type == "well":
			return o
	return null

func _ready() -> void:
	await _wait(0.3)
	GameState.coins = 20000
	GameState.level = 10
	var empty = _field_at(9, 9)
	var grown1 = _field_at(6, 9)
	print("W0 jar=", Farm.jar, "/", Farm.water_cfg["jar_capacity"], " well=", Farm.well_stock, "/", Farm.water_cfg["well_capacity"], " regen=", Farm.water_cfg["well_regen_seconds"])
	print("W1 empty_field=", empty != null, " needs_water=", Farm.needs_water(empty), " grown1_prog=", snappedf(Farm.progress(grown1), 0.01), " grown1_needs=", Farm.needs_water(grown1))
	Farm.plant(empty.id, "molokhia")
	await _wait(0.1)
	print("W2 after plant: crop=", empty.state.get("crop", ""), " needs_water=", Farm.needs_water(empty), " prog=", snappedf(Farm.progress(empty), 0.001), " stage=", Farm.stage_of(empty))
	main.on_field_tap(empty)
	await _wait(0.1)
	print("W3 after water tap: jar=", Farm.jar, " wet=", empty.state.get("wet"), " needs=", Farm.needs_water(empty))
	var total: float = float(ItemDB.crop("molokhia").get("grow_seconds", 60))
	var stages: int = ItemDB.crop("molokhia").get("textures", []).size()
	var seg := total / float(stages)
	print("W4 crop molokhia total=", total, "s stages=", stages, " seg=", seg)
	empty.state["grown"] = seg - 0.2
	empty.state["last"] = Farm.now() - 1.0
	await _wait(0.2)
	print("W5 at stage end: wet=", empty.state.get("wet"), " grown=", snappedf(float(empty.state["grown"]), 0.01), " needs_water=", Farm.needs_water(empty), " stage=", Farm.stage_of(empty), " prog=", snappedf(Farm.progress(empty), 0.001))
	var jar_before: int = Farm.jar
	main.on_field_tap(empty)
	await _wait(0.1)
	print("W6 second watering: jar ", jar_before, "->", Farm.jar, " wet=", empty.state.get("wet"))
	Farm.jar = 0
	var ok0: bool = Farm.water(empty.id)
	print("W7 water with empty jar -> ", ok0, " (should be false)")
	var well = _well()
	print("W8 well=", well != null)
	Farm.well_stock = 10
	main.on_well_tap(well)
	await _wait(0.1)
	print("W9 one tap fill: jar=", Farm.jar, "/", Farm.water_cfg["jar_capacity"], " well=", Farm.well_stock)
	main.on_well_tap(well)
	print("W10 second tap with empty well: jar=", Farm.jar, " well=", Farm.well_stock, " next_in=", snappedf(Farm.well_seconds_to_next(), 0.1))
	Farm.well_last = Farm.now() - 15.0
	Farm.well_refill()
	print("W11 after 15s regen: well=", Farm.well_stock)
	Farm.well_last = Farm.now() - 300.0
	Farm.well_refill()
	print("W12 after 300s regen: well=", Farm.well_stock, " (cap ", Farm.water_cfg["well_capacity"], ")")
	var jar_s: int = Farm.jar
	var well_s: int = Farm.well_stock
	SaveSystem.save_game()
	World.reset()
	var ok: bool = SaveSystem.load_game()
	var e2 = _field_at(9, 9)
	print("W13 save/load ok=", ok, " jar ", jar_s, "->", Farm.jar, " well ", well_s, "->", Farm.well_stock, " field_crop=", (e2.state.get("crop", "") if e2 else "NONE"), " wet=", (e2.state.get("wet") if e2 else "-"), " needs=", (Farm.needs_water(e2) if e2 else "-"))
	print("W14 hud=", main.hud.water_lbl.text if main.hud.water_lbl else "no label")
	get_tree().quit()
