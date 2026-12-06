extends "res://scripts/demo.gd"

func _ready() -> void:
	await _wait(1.2)
	GameState.add_item("corn", 10)
	GameState.add_item("molokhia", 4)
	Orders.slots[0] = {"order": Orders.make_custom("char", {"corn": 3})}
	Orders.changed.emit()
	await _wait(0.4)
	print("BEFORE corn=%d reserved=%d avail=%d molokhia=%d" % [
		GameState.count("corn"), GameState.reserved("corn"), GameState.available("corn"), GameState.count("molokhia")])
	main.hud._confirm_sell_all()
	await _wait(0.6)
	print("HEADER ", main.hud.confirm_label.text)
	for k in GameState.inventory.keys():
		print("CHK ", k, " tot=", GameState.count(k), " avail=", GameState.available(k), " reserved()=", GameState.reserved(k))
	for r in main.hud.confirm_rows.get_children():
		var parts := []
		for l in r.get_children():
			parts.append(l.text)
		print("ROW ", parts)
	await _shot("/tmp/sell_confirm.png")
	main.hud._do_sell_all()
	await _wait(0.4)
	print("AFTER corn=%d reserved=%d molokhia=%d coins=%d" % [
		GameState.count("corn"), GameState.reserved("corn"), GameState.count("molokhia"), GameState.coins])
	await _shot("/tmp/sell_after.png")
	get_tree().quit()
