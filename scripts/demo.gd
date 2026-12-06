extends Node

var main

func _touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i; e.position = p; e.pressed = down
	Input.parse_input_event(e)

func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i; e.position = p; e.relative = rel
	Input.parse_input_event(e)

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height())

func _wait(sec: float) -> void:
	for i in int(sec * 30.0):
		await get_tree().process_frame

func _say(t: String) -> void:
	main.hud.caption.text = t

func _swipe(a: Vector2, b: Vector2, sec: float) -> void:
	var n := int(sec * 30.0)
	_touch(0, a, true)
	await get_tree().process_frame
	var prev := a
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		_drag(0, p, p - prev)
		prev = p
		await get_tree().process_frame
	_touch(0, prev, false)

func _pinch(c: Vector2, d0: float, d1: float, sec: float) -> void:
	var n := int(sec * 30.0)
	var a0 := c + Vector2(-d0, d0 * 0.3) * 0.5
	var b0 := c + Vector2(d0, -d0 * 0.3) * 0.5
	_touch(0, a0, true); _touch(1, b0, true)
	await get_tree().process_frame
	var pa := a0; var pb := b0
	for i in range(1, n + 1):
		var d := lerpf(d0, d1, float(i) / n)
		var a := c + Vector2(-d, d * 0.3) * 0.5
		var b := c + Vector2(d, -d * 0.3) * 0.5
		_drag(0, a, a - pa); _drag(1, b, b - pb)
		pa = a; pb = b
		await get_tree().process_frame
	_touch(0, pa, false); _touch(1, pb, false)

func _tap(p: Vector2) -> void:
	_touch(0, p, true)
	await _wait(0.08)
	_touch(0, p, false)

func _cell_screen(c: Vector2) -> Vector2:
	return main.iso_camera.cam.unproject_position(Vector3(c.x * main.CELL, 0, c.y * main.CELL))

func _asset_point(nm: String) -> Vector2:
	for a in main.assets:
		if a.name == nm:
			var p: Vector2 = main.iso_camera.cam.unproject_position(a.node.global_position)
			var ppu: float = get_viewport().get_visible_rect().size.y / main.iso_camera.cam.size
			return p + Vector2(0, -a.wh * ppu * 0.42)
	return Vector2.ZERO

func _click(c: Vector2) -> void:
	for dn in [true, false]:
		var me := InputEventMouseButton.new()
		me.button_index = MOUSE_BUTTON_LEFT
		me.position = c
		me.global_position = c
		me.pressed = dn
		me.button_mask = MOUSE_BUTTON_MASK_LEFT if dn else 0
		Input.parse_input_event(me)
		await _wait(0.1)

func _ready() -> void:
	await _wait(0.8)
	var vs := get_viewport().get_visible_rect().size
	var mid := vs * 0.5
	_say("Drag = pan")
	await _swipe(mid + Vector2(150, 40), mid + Vector2(-120, -30), 0.7)
	_say("Pinch = zoom")
	await _pinch(mid, 150, 420, 0.7)
	await _pinch(mid, 400, 130, 0.7)
	main.iso_camera.target_pos = Vector3(7, 0, 8)
	main.iso_camera.target_size = 11.0
	await _wait(1.2)
	_say("Tap camel = select")
	await _tap(_asset_point("camel"))
	await _wait(0.9)
	print("DBG sel=", main.selected.name if main.selected else "none", " camelpt=", _asset_point("camel"))
	_say("Free cell = green, camel moves")
	await _tap(_cell_screen(Vector2(12.5, 5.5)))
	await _wait(1.6)
	_say("Camel on the house = red")
	await _tap(_asset_point("camel"))
	await _wait(0.6)
	await _tap(_asset_point("house"))
	await _wait(1.2)
	await _tap(_asset_point("house"))
	await _tap(_asset_point("camel"))
	await _wait(0.3)
	_say("REMOVE mode: tap the well")
	await _click(main.hud.remove_btn.get_global_rect().get_center())
	print("DBG rm=", main.remove_mode)
	await _wait(0.4)
	await _tap(_asset_point("well"))
	await _wait(1.2)
	await _click(main.hud.remove_btn.get_global_rect().get_center())
	_say("Crops grow: seed, growing, ripe")
	await _wait(3.5)
	_say("CENTER")
	await _click(main.hud.center_rect().get_center())
	await _wait(1.0)
	get_tree().quit()
