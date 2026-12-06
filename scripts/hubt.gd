extends "res://scripts/demo.gd"

func _ctr(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func _btns(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button and c.visible:
			out.append(c)
		_btns(c, out)

func _vis_panels() -> Array:
	var h = main.hud
	var r := []
	for p in [h.shop_panel, h.barn_panel, h.daily_panel, h.hub_panel, h.layers_panel, h.orders_panel]:
		if p != null and p.visible:
			r.append(p.name)
	return r

func _close_visible() -> bool:
	var h = main.hud
	if h.shop_panel.visible:
		await _tap(_ctr(h.shop_btn))
		return true
	for p in [h.barn_panel, h.daily_panel, h.layers_panel, h.orders_panel]:
		if p != null and p.visible:
			var bs := []
			_btns(p, bs)
			for b in bs:
				var t: String = b.text
				if "إغلاق" in t or "رجوع" in t or "✕" in t or "×" in t or t == "X":
					await _tap(_ctr(b))
					return true
	return false

func _ready() -> void:
	await _wait(0.25)
	main.iso_camera.target_pos = Vector3(10, 0, 10)
	await _wait(0.25)
	var h = main.hud
	var names := ["shop", "barn", "daily", "orders", "expand", "layers", "remove"]
	var layout := []
	for i in range(int(OS.get_environment("HSTART") if OS.get_environment("HSTART") != "" else "0"), 7):
		await _tap(_ctr(h.hub_btn))
		await _wait(0.2)
		if not h.hub_panel.visible:
			print("H", i, " hub did not open"); continue
		var cards: Array = h._hub_grid.get_children()
		if i == 0:
			for c in cards: layout.append(c.get_global_rect())
			print("H layout ", layout)
		await _tap(_ctr(cards[i]))
		await _wait(0.3)
		print("H", i, " ", names[i], " opened=", _vis_panels(), " remove_mode=", main.remove_mode, " layers_hidden=", main.layers_hidden)
		if i == 5:
			var bs := []
			_btns(h.layers_panel, bs)
			await _tap(_ctr(bs[1]))
			await _wait(0.3)
			print("H5 toggled one layer: ", main.layers_hidden, " shown=", main.layers_shown())
			await _shot("/tmp/hubt_layers.png")
			bs = []
			_btns(h.layers_panel, bs)
			await _tap(_ctr(bs[1]))
			await _wait(0.3)
			print("H5 toggled back: ", main.layers_hidden, " shown=", main.layers_shown())
		var closed := await _close_visible()
		await _wait(0.2)
		print("H", i, " close_btn_found=", closed, " visible_after=", _vis_panels())
		if i == 4 or i == 6:
			pass
		if main.remove_mode:
			main.set_remove_mode(false)
	get_tree().quit()
