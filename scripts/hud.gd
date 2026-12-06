extends CanvasLayer
const EconomyC := preload("res://core/economy.gd")
## Recenter button + FPS/draw-call readout + touch-dot overlay.

var iso_camera
var button: Button
var remove_btn: Button
var main_ref
var stats: Label
var caption: Label
var wallet: Label
var water_lbl: Label
var dots: Control
var show_dots := {}
var svp: SubViewport = null
var _sig_cache := ""
var _stat_t := 0.0
var stats_on := OS.get_environment("HAW_STATS") != ""

func _ready() -> void:
	var font: Font = UiFont.get_font()
	button = Button.new()
	button.text = "توسيط"
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 28)
	button.custom_minimum_size = Vector2(190, 84)
	button.anchor_left = 1; button.anchor_right = 1; button.anchor_top = 1; button.anchor_bottom = 1
	button.offset_left = -190; button.offset_right = -20; button.offset_top = -104; button.offset_bottom = -20
	button.pressed.connect(func(): iso_camera.recenter())
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#E98A2B"); sb.set_corner_radius_all(18)
	sb.border_color = Color("#FFF1D0"); sb.set_border_width_all(4)
	for st in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(st, sb)
	button.add_theme_color_override("font_color", Color("#FFF1D0"))
	add_child(button)
	remove_btn = Button.new()
	remove_btn.text = "إزالة"
	remove_btn.add_theme_font_override("font", font)
	remove_btn.add_theme_font_size_override("font_size", 28)
	remove_btn.anchor_left = 1; remove_btn.anchor_right = 1; remove_btn.anchor_top = 1; remove_btn.anchor_bottom = 1
	remove_btn.offset_left = -354; remove_btn.offset_right = -204; remove_btn.offset_top = -104; remove_btn.offset_bottom = -20
	remove_btn.add_theme_color_override("font_color", Color("#FFF1D0"))
	remove_btn.pressed.connect(func(): main_ref.set_remove_mode(not main_ref.remove_mode))
	set_remove_active(false)
	add_child(remove_btn)
	stats = Label.new()
	stats.position = Vector2(14, 8)
	stats.add_theme_font_override("font", font)
	stats.add_theme_font_size_override("font_size", 22)
	stats.add_theme_color_override("font_outline_color", Color.BLACK)
	stats.add_theme_constant_override("outline_size", 6)
	add_child(stats)
	caption = Label.new()
	caption.add_theme_font_override("font", font)
	caption.add_theme_font_size_override("font_size", 34)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.add_theme_constant_override("outline_size", 8)
	caption.anchor_left = 0; caption.anchor_right = 1
	caption.offset_top = 46; caption.offset_bottom = 100
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(caption)
	wallet = Label.new()
	wallet.add_theme_font_override("font", font)
	wallet.add_theme_font_size_override("font_size", 30)
	wallet.add_theme_color_override("font_color", Color("#FFE08A"))
	wallet.add_theme_color_override("font_outline_color", Color.BLACK)
	wallet.add_theme_constant_override("outline_size", 7)
	wallet.anchor_left = 1; wallet.anchor_right = 1
	wallet.offset_left = -900; wallet.offset_right = -16; wallet.offset_top = 16; wallet.offset_bottom = 60
	wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(wallet)
	water_lbl = Label.new()
	water_lbl.add_theme_font_override("font", font)
	water_lbl.add_theme_font_size_override("font_size", 26)
	water_lbl.add_theme_color_override("font_color", Color("#9ADBFF"))
	water_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	water_lbl.add_theme_constant_override("outline_size", 6)
	water_lbl.anchor_left = 1; water_lbl.anchor_right = 1
	water_lbl.offset_left = -900; water_lbl.offset_right = -16; water_lbl.offset_top = 60; water_lbl.offset_bottom = 100
	water_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(water_lbl)
	Farm.water_changed.connect(func(): water_lbl.text = "الجرة %d/%d" % [Farm.jar, int(Farm.water_cfg["jar_capacity"])])
	water_lbl.text = "الجرة %d/%d" % [Farm.jar, int(Farm.water_cfg["jar_capacity"])]
	GameState.coins_changed.connect(func(_v): _refresh_wallet())
	GameState.xp_changed.connect(func(_a, _b): _refresh_wallet())
	GameState.inventory_changed.connect(_refresh_wallet)
	_refresh_wallet()
	Quests.changed.connect(_refresh_quest)
	Quests.quest_completed.connect(func(_q): _refresh_quest())
	GameState.coins_changed.connect(func(_v): _refresh_expand())
	World.unlocked_changed.connect(_refresh_expand)
	_build_farm_ui(font)
	_after_build()
	dots = Control.new()
	dots.set_anchors_preset(Control.PRESET_FULL_RECT)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(_draw_dots)
	add_child(dots)

func _refresh_wallet() -> void:
	var inv := ""
	for k in GameState.inventory:
		inv += "   %s ×%s" % [ItemDB.crop(k).get("name_ar", k), _ar_num(int(GameState.inventory[k]))]
	wallet.text = "مستوى %s   خبرة %s من %s   عملات %s%s" % [_ar_num(GameState.level), _ar_num(GameState.xp), _ar_num(GameState.xp_needed()), _ar_num(GameState.coins), inv]

func ui_hit(p: Vector2) -> bool:
	# كل عنصر لوحده — مش مستطيل واحد مدموج بيغطي نص الشاشة
	if Time.get_ticks_msec() < block_until:
		return true
	if orders_panel != null and orders_panel.visible:
		return true
	for c in [button, remove_btn, sell_btn, shop_btn, orders_btn, expand_btn, daily_btn, plant_panel, shop_panel, confirm_panel, barn_panel, daily_panel, hub_btn, hub_panel, layers_panel]:
		if c != null and c.is_visible_in_tree() and c.get_global_rect().has_point(p):
			return true
	return false

func get_button_rect() -> Rect2:
	# المودال المفتوح بيقفل العالم كله (مش بس الأزرار)
	if Time.get_ticks_msec() < block_until:
		return Rect2(-10000, -10000, 20000, 20000)
	if orders_panel != null and orders_panel.visible:
		return Rect2(-10000, -10000, 20000, 20000)
	var r := button.get_global_rect().merge(remove_btn.get_global_rect()).merge(sell_btn.get_global_rect())
	if shop_btn != null:
		r = r.merge(shop_btn.get_global_rect())
	if orders_btn != null:
		r = r.merge(orders_btn.get_global_rect())
	if plant_panel != null and plant_panel.visible:
		r = r.merge(plant_panel.get_global_rect())
	if shop_panel != null and shop_panel.visible:
		r = r.merge(shop_panel.get_global_rect())
	if confirm_panel != null and confirm_panel.visible:
		r = r.merge(confirm_panel.get_global_rect())
	for pn in [barn_panel, daily_panel, hub_panel, layers_panel]:
		if pn != null and pn.visible:
			r = r.merge(pn.get_global_rect())
	return r

func center_rect() -> Rect2:
	return button.get_global_rect()

func set_remove_active(on: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#C0392B") if on else Color("#7A4A2A")
	sb.set_corner_radius_all(18)
	sb.border_color = Color("#FFF1D0"); sb.set_border_width_all(4)
	for st in ["normal", "hover", "pressed", "focus"]:
		remove_btn.add_theme_stylebox_override(st, sb)

func _draw_dots() -> void:
	for k in show_dots:
		dots.draw_circle(show_dots[k], 34, Color(1, 1, 1, 0.35))
		dots.draw_arc(show_dots[k], 34, 0, TAU, 32, Color(1, 1, 1, 0.9), 3.0)

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			show_dots[ev.index] = ev.position
		else:
			show_dots.erase(ev.index)
		dots.queue_redraw()
	elif ev is InputEventScreenDrag:
		show_dots[ev.index] = ev.position
		dots.queue_redraw()

func _process(dt: float) -> void:
	var modal: bool = (barn_panel != null and barn_panel.visible) or (daily_panel != null and daily_panel.visible) or (hub_panel != null and hub_panel.visible) or (layers_panel != null and layers_panel.visible)
	for n in [wallet, quest_label, bottom_bar, daily_btn]:
		if n != null and n.visible == modal:
			n.visible = not modal
	_stat_t += dt
	if stats_on and _stat_t >= 0.5:
		_stat_t = 0.0
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var ob := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		stats.text = "FPS %d   draw calls %d   objects %d   zoom %.1f" % [Engine.get_frames_per_second(), dc, ob, iso_camera.cam.size]
	if svp != null:
		var sig := _signature()
		if sig != _sig_cache:
			_sig_cache = sig
			svp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _signature() -> String:
	var parts := PackedStringArray()
	_collect_sig(self, parts)
	parts.append(str(show_dots.size()))
	if svp != null:
		parts.append("%dx%d" % [svp.size.x, svp.size.y])
	return "|".join(parts)

func _collect_sig(n: Node, parts: PackedStringArray) -> void:
	for c in n.get_children():
		if c is Label or c is Button or c is RichTextLabel:
			parts.append("%s%s" % [String(c.get("text")), "1" if c.visible else "0"])
		elif c is Control:
			parts.append("v" if c.visible else "-")
		if c.get_child_count() > 0:
			_collect_sig(c, parts)

# ---- farm UI: plant menu + sell ----
var plant_panel: PanelContainer
var sell_btn: Button
var _plant_oid := -1
var block_until := 0
func ui_block() -> void:
	block_until = Time.get_ticks_msec() + 900

func _style(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(14)
	sb.border_color = Color("#FFF1D0")
	sb.set_border_width_all(3)
	sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 6; sb.content_margin_bottom = 6
	return sb

func _build_farm_ui(font) -> void:
	sell_btn = Button.new()
	sell_btn.text = "المخزن"
	sell_btn.add_theme_font_override("font", font)
	sell_btn.add_theme_font_size_override("font_size", 28)
	sell_btn.anchor_left = 1; sell_btn.anchor_right = 1; sell_btn.anchor_top = 1; sell_btn.anchor_bottom = 1
	sell_btn.offset_left = -558; sell_btn.offset_right = -368; sell_btn.offset_top = -104; sell_btn.offset_bottom = -20
	for st in ["normal", "hover", "pressed", "focus"]:
		sell_btn.add_theme_stylebox_override(st, _style(Color("#3E8E41")))
	sell_btn.add_theme_color_override("font_color", Color("#FFF1D0"))
	sell_btn.pressed.connect(func():
		ui_block()
		toggle_barn())
	add_child(sell_btn)
	shop_btn = Button.new()
	shop_btn.text = "المتجر"
	shop_btn.add_theme_font_override("font", font)
	shop_btn.add_theme_font_size_override("font_size", 28)
	shop_btn.anchor_left = 1; shop_btn.anchor_right = 1; shop_btn.anchor_top = 1; shop_btn.anchor_bottom = 1
	shop_btn.offset_left = -772; shop_btn.offset_right = -572; shop_btn.offset_top = -104; shop_btn.offset_bottom = -20
	for st in ["normal", "hover", "pressed", "focus"]:
		shop_btn.add_theme_stylebox_override(st, _style(Color("#8A5A2B")))
	shop_btn.add_theme_color_override("font_color", Color("#FFF1D0"))
	shop_btn.pressed.connect(func():
		ui_block()
		if shop_panel.visible:
			hide_shop()
		else:
			show_shop())
	add_child(shop_btn)
	_ui_font = font
	shop_panel = PanelContainer.new()
	shop_panel.visible = false
	shop_panel.add_theme_stylebox_override("panel", _style(Color(0.2, 0.12, 0.08, 0.95)))
	shop_panel.anchor_left = 0.5; shop_panel.anchor_right = 0.5; shop_panel.anchor_top = 0.5; shop_panel.anchor_bottom = 0.5
	shop_panel.offset_left = -440; shop_panel.offset_right = 440; shop_panel.offset_top = -215; shop_panel.offset_bottom = 215
	add_child(shop_panel)
	shop_body = VBoxContainer.new()
	shop_body.add_theme_constant_override("separation", 12)
	shop_panel.add_child(shop_body)
	quest_label = Label.new()
	quest_label.anchor_left = 0; quest_label.anchor_right = 0; quest_label.anchor_top = 0; quest_label.anchor_bottom = 0
	quest_label.offset_left = 24; quest_label.offset_top = 92; quest_label.offset_right = 640; quest_label.offset_bottom = 150
	quest_label.add_theme_font_override("font", font)
	quest_label.add_theme_font_size_override("font_size", 20)
	quest_label.add_theme_color_override("font_color", Color("#FFE9B8"))
	quest_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	quest_label.add_theme_constant_override("outline_size", 8)
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_label.text_direction = Control.TEXT_DIRECTION_RTL
	quest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(quest_label)
	expand_btn = Button.new()
	expand_btn.text = "وسّع الأرض"
	expand_btn.add_theme_font_override("font", font)
	expand_btn.add_theme_font_size_override("font_size", 21)
	expand_btn.anchor_left = 1; expand_btn.anchor_right = 1; expand_btn.anchor_top = 1; expand_btn.anchor_bottom = 1
	expand_btn.offset_left = -1200; expand_btn.offset_right = -990; expand_btn.offset_top = -104; expand_btn.offset_bottom = -20
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		expand_btn.add_theme_stylebox_override(st, _style(Color("#6B4E9B")))
	expand_btn.add_theme_color_override("font_color", Color("#FFF1D0"))
	expand_btn.pressed.connect(func():
		ui_block()
		var msg: String = World.expand()
		caption.text = "اتوسعت الأرض!" if msg == "" else msg
		caption.visible = true
		_refresh_expand())
	add_child(expand_btn)
	orders_btn = Button.new()
	orders_btn.text = "الطلبات"
	orders_btn.add_theme_font_override("font", font)
	orders_btn.add_theme_font_size_override("font_size", 28)
	orders_btn.anchor_left = 1; orders_btn.anchor_right = 1; orders_btn.anchor_top = 1; orders_btn.anchor_bottom = 1
	orders_btn.offset_left = -976; orders_btn.offset_right = -786; orders_btn.offset_top = -104; orders_btn.offset_bottom = -20
	for st in ["normal", "hover", "pressed", "focus"]:
		orders_btn.add_theme_stylebox_override(st, _style(Color("#2F6E8F")))
	orders_btn.add_theme_color_override("font_color", Color("#FFF1D0"))
	orders_btn.pressed.connect(func():
		ui_block()
		_toggle_orders())
	add_child(orders_btn)
	plant_panel = PanelContainer.new()
	plant_panel.visible = false
	plant_panel.add_theme_stylebox_override("panel", _style(Color(0.2, 0.12, 0.08, 0.92)))
	plant_panel.anchor_left = 0.5; plant_panel.anchor_right = 0.5; plant_panel.anchor_top = 1; plant_panel.anchor_bottom = 1
	plant_panel.offset_left = -330; plant_panel.offset_right = 330; plant_panel.offset_top = -330; plant_panel.offset_bottom = -120
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	plant_panel.add_child(hb)
	for id in ["molokhia", "corn", "okra", "peanut", "cane"]:
		var c := ItemDB.crop(id)
		var b := Button.new()
		b.text = "%s\n%s عملة\nمستوى %s" % [c.get("name_ar", id), _ar_num(EconomyC.seed_cost_of(id)), _ar_num(int(c.get("unlock_level", 1)))]
		b.add_theme_font_override("font", font)
		b.add_theme_font_size_override("font_size", 22)
		b.custom_minimum_size = Vector2(120, 130)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, _style(Color("#C9791E")))
		b.pressed.connect(func():
			ui_block()
			Farm.plant(_plant_oid, id)
			hide_plant_menu())
		hb.add_child(b)
	add_child(plant_panel)

var quest_label: Label
var expand_btn: Button
func _refresh_expand() -> void:
	if expand_btn == null:
		return
	var n: Dictionary = World.next_expansion()
	if n.is_empty():
		expand_btn.text = "الأرض كاملة"
		expand_btn.disabled = true
		return
	var lvl := int(n.get("level", 1))
	var cost := EconomyC.expansion_cost(n)
	expand_btn.text = "وسّع الأرض · %s" % _ar_num(cost)
	expand_btn.disabled = GameState.level < lvl or GameState.coins < cost

func _refresh_quest() -> void:
	if quest_label == null:
		return
	if Quests.is_done():
		quest_label.text = "خلصت مهام البداية"
		return
	var q: Dictionary = Quests.current()
	quest_label.text = "المهمة: %s  (%s من %s)" % [String(q.get("text_ar", "")), _ar_num(Quests.progress), _ar_num(int(q.get("count", 1)))]

var orders_btn: Button
var orders_panel: Control
func _toggle_orders() -> void:
	if orders_panel == null:
		orders_panel = preload("res://ui/orders_panel.gd").new()
		add_child(orders_panel)
		orders_panel.font = _ui_font
		orders_panel.on_closed = func(): caption.visible = true
		orders_panel.on_delivered = func(o):
			_pop_wallet()
			if main_ref and main_ref.has_method("on_order_delivered"):
				main_ref.on_order_delivered(o)
		Orders.changed.connect(_refresh_orders_badge)

		_refresh_orders_badge()
	orders_panel.toggle()
	caption.visible = not orders_panel.visible
	if orders_panel.visible:
		move_child(orders_panel, get_child_count() - 1)

func _refresh_orders_badge() -> void:
	if orders_btn == null:
		return
	var n := Orders.deliverable_count()
	orders_btn.text = ("الطلبات (%d)" % n) if n > 0 else "الطلبات"

func _pop_wallet() -> void:
	wallet.pivot_offset = wallet.size * 0.5
	var tw := wallet.create_tween()
	tw.tween_property(wallet, "scale", Vector2(1.14, 1.14), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(wallet, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _apply_font(n: Node, font) -> void:
	if n is Control:
		n.add_theme_font_override("font", font)
		n.add_theme_font_size_override("font_size", 17)
		if n is Button:
			n.add_theme_color_override("font_color", Color("#FFF1D0"))
	for c in n.get_children():
		_apply_font(c, font)

var shop_btn: Button
var shop_panel: PanelContainer
var shop_body: VBoxContainer
var _ui_font
var _buy_cb := Callable()

func shop_available() -> Array:
	var out := []
	for id in ItemDB.items.keys():
		var it: Dictionary = ItemDB.items[id]
		if it.get("shop", false) and String(it.get("category", "")) != "fence":
			out.append(id)
	out.sort_custom(func(a, b): return EconomyC.price_of(a) < EconomyC.price_of(b))
	return out

func show_shop() -> void:
	if main_ref and main_ref.has_method("cancel_place"):
		main_ref.cancel_place()
	for c in shop_body.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "المتجر — %d عملة" % GameState.coins
	title.add_theme_font_override("font", _ui_font)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#FFF1D0"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_body.add_child(title)
	var ftitle := Label.new()
	ftitle.text = "السور"
	ftitle.add_theme_font_override("font", _ui_font)
	ftitle.add_theme_font_size_override("font_size", 24)
	ftitle.add_theme_color_override("font_color", Color("#F0D9A8"))
	shop_body.add_child(ftitle)
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 10)
	shop_body.add_child(frow)
	for fid in ["fence_wood", "fence_mud", "fence_big"]:
		var fit: Dictionary = ItemDB.def(fid)
		if fit.is_empty():
			continue
		var active := String(fit.get("fence_kind", "")) == GameState.fence_kind
		var flocked := GameState.level < int(fit.get("unlock_level", 1))
		var fb := Button.new()
		var fprice := EconomyC.price_of(fid)
		fb.text = "%s\n%s" % [fit.get("name_ar", fid), "مفعّل" if active else ("%s عملة" % _ar_num(fprice) if not flocked else "مستوى %s" % _ar_num(int(fit.get("unlock_level", 1))))]
		fb.add_theme_font_override("font", _ui_font)
		fb.add_theme_font_size_override("font_size", 19)
		fb.custom_minimum_size = Vector2(200, 62)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			fb.add_theme_stylebox_override(st, _style(Color("#8A5A2B") if active else Color("#3E8E41") if not flocked else Color("#6B6259")))
		fb.add_theme_color_override("font_color", Color("#FFF1D0"))
		fb.disabled = active or flocked
		var fid2: String = String(fid)
		fb.pressed.connect(func():
			ui_block()
			if _buy_cb.is_valid():
				_buy_cb.call(fid2))
		frow.add_child(fb)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 280)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_body.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for id in shop_available():
		var it: Dictionary = ItemDB.items[id]
		var price := EconomyC.price_of(id)
		var lvl := int(it.get("unlock_level", 1))
		var locked := GameState.level < lvl
		var poor := not EconomyC.can_afford(price)
		var b := Button.new()
		var active := it.has("fence_kind") and String(it["fence_kind"]) == GameState.fence_kind
		b.text = "%s\n%s" % [it.get("name_ar", id), "مفعّل" if active else ("%s عملة\n%s" % [_ar_num(price), ("مستوى %s" % _ar_num(lvl)) if locked else "متاح"])]
		b.add_theme_font_override("font", _ui_font)
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size = Vector2(138, 66)
		var col := Color("#3E8E41") if not locked and not poor else Color("#6B6259")
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, _style(col))
		b.add_theme_color_override("font_color", Color("#FFF1D0"))
		b.disabled = locked or poor or active
		if not locked:
			b.pressed.connect(func():
				ui_block()
				if _buy_cb.is_valid():
					_buy_cb.call(id))
		grid.add_child(b)
	var hint := Label.new()
	hint.text = "اختار حاجة وبعدين اضغط على الأرض لبنائها"
	hint.add_theme_font_override("font", _ui_font)
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color("#F0D9A8"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_body.add_child(hint)
	shop_panel.visible = true

func hide_shop() -> void:
	shop_panel.visible = false

func on_buy(cb: Callable) -> void:
	_buy_cb = cb

var bottom_bar: HBoxContainer
func _after_build() -> void:
	bottom_bar = HBoxContainer.new()
	bottom_bar.add_theme_constant_override("separation", 22)
	bottom_bar.anchor_left = 1; bottom_bar.anchor_right = 1
	bottom_bar.anchor_top = 1; bottom_bar.anchor_bottom = 1
	bottom_bar.offset_left = -1256; bottom_bar.offset_right = -24
	bottom_bar.offset_top = -104; bottom_bar.offset_bottom = -20
	bottom_bar.alignment = BoxContainer.ALIGNMENT_END
	bottom_bar.layout_direction = Control.LAYOUT_DIRECTION_RTL
	add_child(bottom_bar)
	for b in [button, remove_btn, sell_btn, shop_btn, orders_btn, expand_btn]:
		if b == null:
			continue
		b.custom_minimum_size = Vector2(0, 84)
		b.anchor_left = 0; b.anchor_right = 0; b.anchor_top = 0; b.anchor_bottom = 0
		b.offset_left = 0; b.offset_right = 0; b.offset_top = 0; b.offset_bottom = 0
		b.reparent(bottom_bar)
	_build_daily_btn()
	_build_hub()
	_refresh_quest()
	_refresh_expand()

func show_plant_menu(oid: int) -> void:
	_plant_oid = oid
	plant_panel.visible = true

func hide_plant_menu() -> void:
	plant_panel.visible = false

func panel_rects() -> Array:
	var r := []
	if plant_panel.visible:
		r.append(plant_panel.get_global_rect())
	if shop_panel.visible:
		r.append(shop_panel.get_global_rect())
	for pn in [barn_panel, daily_panel, hub_panel, layers_panel]:
		if pn != null and pn.visible:
			r.append(pn.get_global_rect())
	if orders_panel != null and orders_panel.visible:
		r.append(Rect2(-10000, -10000, 20000, 20000))
	return r

# ---- بيع الكل: بيبيع المتاح بس، والمحجوز لطلبات الزباين مبيتلمسش ----
var confirm_panel: PanelContainer
var confirm_box: VBoxContainer
var confirm_label: Label
var confirm_rows: VBoxContainer
var _sell_items: Dictionary = {}

func _ensure_confirm() -> void:
	if confirm_panel != null:
		return
	confirm_panel = PanelContainer.new()
	confirm_panel.visible = false
	confirm_panel.add_theme_stylebox_override("panel", _style(Color(0.18, 0.11, 0.07, 0.96)))
	confirm_panel.anchor_left = 0.5; confirm_panel.anchor_right = 0.5
	confirm_panel.anchor_top = 0.5; confirm_panel.anchor_bottom = 0.5
	confirm_panel.offset_left = -360; confirm_panel.offset_right = 360
	confirm_panel.offset_top = -180; confirm_panel.offset_bottom = 180
	add_child(confirm_panel)
	confirm_box = VBoxContainer.new()
	confirm_box.add_theme_constant_override("separation", 14)
	confirm_panel.add_child(confirm_box)
	confirm_label = Label.new()
	confirm_label.add_theme_font_override("font", _ui_font)
	confirm_label.add_theme_font_size_override("font_size", 24)
	confirm_label.add_theme_color_override("font_color", Color("#FFF1D0"))
	confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_label.text_direction = Control.TEXT_DIRECTION_RTL
	confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	confirm_box.add_child(confirm_label)
	confirm_rows = VBoxContainer.new()
	confirm_rows.add_theme_constant_override("separation", 6)
	confirm_box.add_child(confirm_rows)
	var row := HBoxContainer.new()
	row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 16)
	var yes := Button.new()
	yes.text = "تأكيد البيع"
	yes.add_theme_font_override("font", _ui_font)
	yes.add_theme_font_size_override("font_size", 26)
	yes.add_theme_stylebox_override("normal", _style(Color("#3E8E41")))
	yes.add_theme_stylebox_override("hover", _style(Color("#4AA24D")))
	yes.add_theme_stylebox_override("pressed", _style(Color("#357A38")))
	yes.add_theme_stylebox_override("focus", _style(Color("#3E8E41")))
	yes.add_theme_color_override("font_color", Color("#FFF1D0"))
	yes.pressed.connect(func():
		ui_block()
		_do_sell_all())
	var no := Button.new()
	no.text = "إلغاء"
	no.add_theme_font_override("font", _ui_font)
	no.add_theme_font_size_override("font_size", 26)
	for st in ["normal", "hover", "pressed", "focus"]:
		no.add_theme_stylebox_override(st, _style(Color("#6B4B32")))
	no.add_theme_color_override("font_color", Color("#FFF1D0"))
	no.pressed.connect(func():
		ui_block()
		confirm_panel.visible = false)
	row.add_child(yes)
	row.add_child(no)
	confirm_box.add_child(row)

func _confirm_sell_all() -> void:
	_ensure_confirm()
	var total := 0
	_sell_items.clear()
	for c in confirm_rows.get_children():
		c.queue_free()
	for k in GameState.inventory.keys():
		var n := GameState.available(k)
		if n <= 0:
			continue
		_sell_items[k] = n
		var c2: int = EconomyC.sell_quote(k, n)
		total += c2
		confirm_rows.add_child(_sell_row(n, String(ItemDB.crop(k).get("name_ar", k)), "= " + _ar_num(c2), Color("#FFF1D0")))
	for k in GameState.inventory.keys():
		# المحجوز هنا = الإجمالي − المتاح، نفس الأرقام اللي فوق بالظبط
		var tot: int = GameState.count(k)
		var res: int = tot - GameState.available(k)
		if res > 0:
			confirm_rows.add_child(_sell_row(res, String(ItemDB.crop(k).get("name_ar", k)),
				"محجوز من " + _ar_num(tot) + "×", Color("#F0B860")))
	if _sell_items.is_empty():
		confirm_label.text = "مفيش محصول متاح للبيع — كله محجوز لطلبات الزباين."
	else:
		confirm_label.text = "هتبيع المتاح — الإجمالي %s عملة" % _ar_num(total)
	confirm_panel.visible = true

func _ar_num(v: int) -> String:
	# أرقام غربية 0-9 زي ما مورا طلب — النص عربي والأرقام بس لاتينية
	return str(v)

func _sell_row(n: int, nm: String, right: String, col: Color) -> HBoxContainer:
	# صف بترتيب LTR صريح عشان الأرقام والاسم ميتقلبوش
	var row := HBoxContainer.new()
	row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	row.add_theme_constant_override("separation", 14)
	var q := Label.new()
	q.text = _ar_num(n) + "×"
	q.custom_minimum_size = Vector2(64, 0)
	var nm_l := Label.new()
	nm_l.text = nm
	nm_l.custom_minimum_size = Vector2(150, 0)
	var pr := Label.new()
	pr.text = right
	for l in [q, nm_l, pr]:
		l.add_theme_font_override("font", _ui_font)
		l.add_theme_font_size_override("font_size", 28)
		l.add_theme_color_override("font_color", col)
	row.add_child(q)
	row.add_child(nm_l)
	row.add_child(pr)
	return row

func _do_sell_all() -> void:
	var sold := 0
	for k in _sell_items.keys():
		var q: int = mini(int(_sell_items[k]), GameState.available(k))
		if q > 0 and EconomyC.sell(k, q):
			sold += q
	_sell_items.clear()
	if confirm_panel != null:
		confirm_panel.visible = false
	caption.text = "اتبيع %d من المتاح" % sold if sold > 0 else "مفيش حاجة تتباع"
	caption.visible = true
	_refresh_wallet()


# ================= المخزن =================
var barn_panel: PanelContainer
var _barn_list: VBoxContainer
var _barn_tab := "all"
var _barn_sel: Dictionary = {}
var _barn_total: Label
var _barn_tabs: Dictionary = {}

func _mk_btn(text: String, col: Color, size := 26, minw := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", _ui_font)
	b.add_theme_font_size_override("font_size", size)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, _style(col))
	b.add_theme_color_override("font_color", Color("#FFF1D0"))
	b.add_theme_color_override("font_disabled_color", Color("#B9A68A"))
	b.custom_minimum_size = Vector2(minw, 56)
	return b

func _mk_lbl(text: String, size := 26, col := Color("#FFF1D0")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _ui_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func toggle_barn() -> void:
	_ensure_barn()
	barn_panel.visible = not barn_panel.visible
	if barn_panel.visible:
		hide_shop()
		_barn_sel.clear()
		_barn_refresh()

func _ensure_barn() -> void:
	if barn_panel != null:
		return
	barn_panel = PanelContainer.new()
	barn_panel.visible = false
	barn_panel.add_theme_stylebox_override("panel", _style(Color(0.18, 0.11, 0.07, 0.97)))
	barn_panel.anchor_left = 0.5; barn_panel.anchor_right = 0.5
	barn_panel.anchor_top = 0.5; barn_panel.anchor_bottom = 0.5
	barn_panel.offset_left = -420; barn_panel.offset_right = 420
	barn_panel.offset_top = -255; barn_panel.offset_bottom = 255
	add_child(barn_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	barn_panel.add_child(box)
	var head := HBoxContainer.new()
	head.layout_direction = Control.LAYOUT_DIRECTION_RTL
	head.add_theme_constant_override("separation", 12)
	var title := _mk_lbl("المخزن", 34, Color("#FFE08A"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := _mk_btn("إغلاق", Color("#6B4B32"), 24, 110)
	close.pressed.connect(func():
		ui_block()
		barn_panel.visible = false)
	head.add_child(close)
	box.add_child(head)
	var tabs := HBoxContainer.new()
	tabs.layout_direction = Control.LAYOUT_DIRECTION_RTL
	tabs.add_theme_constant_override("separation", 10)
	for t in [["all", "الكل"], ["crops", "محاصيل"], ["products", "منتجات"]]:
		var b := _mk_btn(t[1], Color("#6B4B32"), 24, 130)
		var key: String = t[0]
		b.pressed.connect(func():
			ui_block()
			_barn_tab = key
			_barn_refresh())
		tabs.add_child(b)
		_barn_tabs[key] = b
	box.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 215)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_barn_list = VBoxContainer.new()
	_barn_list.add_theme_constant_override("separation", 6)
	_barn_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_barn_list)
	box.add_child(scroll)
	_barn_total = _mk_lbl("", 26, Color("#FFE08A"))
	_barn_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_barn_total)
	var foot := HBoxContainer.new()
	foot.layout_direction = Control.LAYOUT_DIRECTION_RTL
	foot.add_theme_constant_override("separation", 14)
	var sel_all := _mk_btn("حدد الكل", Color("#6B4B32"), 26, 170)
	sel_all.pressed.connect(func():
		ui_block()
		for k in _barn_ids():
			if GameState.available(k) > 0:
				_barn_sel[k] = true
		_barn_refresh())
	var sell := _mk_btn("بيع المحدد", Color("#3E8E41"), 26, 190)
	sell.pressed.connect(func():
		ui_block()
		_barn_sell())
	foot.add_child(sell)
	foot.add_child(sel_all)
	box.add_child(foot)
	GameState.inventory_changed.connect(func(): if barn_panel.visible: _barn_refresh())

func _barn_ids() -> Array:
	var out := []
	for k in GameState.inventory.keys():
		var is_crop: bool = ItemDB.crops.has(k)
		if _barn_tab == "crops" and not is_crop:
			continue
		if _barn_tab == "products" and is_crop:
			continue
		out.append(k)
	out.sort()
	return out

func _barn_refresh() -> void:
	for k in _barn_tabs:
		var on: bool = k == _barn_tab
		var b: Button = _barn_tabs[k]
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, _style(Color("#8A5A2B") if on else Color("#4A3322")))
	for c in _barn_list.get_children():
		c.queue_free()
	var total := 0
	var any := false
	for k in _barn_ids():
		any = true
		var tot: int = GameState.count(k)
		var av: int = GameState.available(k)
		var price: int = EconomyC.sell_price_of(k)
		var sel: bool = _barn_sel.get(k, false) and av > 0
		if sel:
			total += av * price
		_barn_list.add_child(_barn_row(k, tot, av, price, sel))
	if not any:
		_barn_list.add_child(_mk_lbl("المخزن فاضي هنا", 26, Color("#C9B79A")))
	_barn_total.text = "إجمالي المحدد: %d عملة" % total

func _barn_row(k: String, tot: int, av: int, price: int, sel: bool) -> Control:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(10)
	sb.bg_color = Color("#3A2616") if sel else Color(0.25, 0.16, 0.10, 0.6)
	sb.border_color = Color("#E8B64A") if sel else Color(0, 0, 0, 0)
	sb.set_border_width_all(3 if sel else 0)
	sb.content_margin_left = 12; sb.content_margin_right = 12; sb.content_margin_top = 6; sb.content_margin_bottom = 6
	pc.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark := _mk_lbl("✓" if sel else "", 28, Color("#E8B64A"))
	mark.custom_minimum_size = Vector2(30, 0)
	var nm := _mk_lbl(ItemDB.item_name(k), 28)
	nm.custom_minimum_size = Vector2(170, 0)
	var cnt := _mk_lbl("×%d" % tot, 28)
	cnt.custom_minimum_size = Vector2(80, 0)
	var ico := TextureRect.new()
	ico.custom_minimum_size = Vector2(34, 34)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://art/icons/%s.png" % k):
		ico.texture = load("res://art/icons/%s.png" % k)
	var info: String
	var info_col := Color("#FFF1D0")
	if av <= 0:
		info = "محجوز لطلب"
		info_col = Color("#F0B860")
	else:
		info = "= %d عملة" % (av * price)
		if av < tot:
			info += "  (متاح %d)" % av
	var pr := _mk_lbl(info, 26, info_col)
	pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for l in [mark, ico, nm, cnt, pr]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(l)
	pc.add_child(row)
	pc.mouse_filter = Control.MOUSE_FILTER_STOP
	pc.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			ui_block()
			if av > 0:
				_barn_sel[k] = not _barn_sel.get(k, false)
				_barn_refresh())
	return pc

func _barn_sell() -> void:
	var sold := 0
	var coins := 0
	for k in _barn_sel.keys():
		if not _barn_sel[k]:
			continue
		var q: int = GameState.available(k)
		var price: int = EconomyC.sell_price_of(k)
		if q > 0 and EconomyC.sell(k, q):
			sold += q
			coins += q * price
	_barn_sel.clear()
	caption.text = "اتباع %d حاجة بـ %d عملة" % [sold, coins] if sold > 0 else "ماحددتش حاجة تتباع"
	caption.visible = true
	_barn_refresh()

# ================= مهام اليوم =================
var daily_panel: PanelContainer
var daily_btn: Button
var _daily_list: VBoxContainer

func _build_daily_btn() -> void:
	daily_btn = _mk_btn("مهام اليوم", Color("#2F6F8F"), 24, 190)
	daily_btn.position = Vector2(24, 156)
	daily_btn.pressed.connect(func():
		ui_block()
		toggle_daily())
	add_child(daily_btn)
	Quests.changed.connect(_daily_btn_text)
	_daily_btn_text()

func _daily_btn_text() -> void:
	if daily_btn == null:
		return
	var n := Quests.daily_ready_count()
	daily_btn.text = "مهام اليوم (%d)" % n if n > 0 else "مهام اليوم"
	if daily_panel != null and daily_panel.visible:
		_daily_refresh()

func toggle_daily() -> void:
	_ensure_daily()
	daily_panel.visible = not daily_panel.visible
	if daily_panel.visible:
		hide_shop()
		if barn_panel != null:
			barn_panel.visible = false
		_daily_refresh()

func _ensure_daily() -> void:
	if daily_panel != null:
		return
	daily_panel = PanelContainer.new()
	daily_panel.visible = false
	daily_panel.add_theme_stylebox_override("panel", _style(Color(0.18, 0.11, 0.07, 0.97)))
	daily_panel.anchor_left = 0.5; daily_panel.anchor_right = 0.5
	daily_panel.anchor_top = 0.5; daily_panel.anchor_bottom = 0.5
	daily_panel.offset_left = -400; daily_panel.offset_right = 400
	daily_panel.offset_top = -200; daily_panel.offset_bottom = 200
	add_child(daily_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	daily_panel.add_child(box)
	var head := HBoxContainer.new()
	head.layout_direction = Control.LAYOUT_DIRECTION_RTL
	var title := _mk_lbl("مهام اليوم", 34, Color("#FFE08A"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := _mk_btn("إغلاق", Color("#6B4B32"), 24, 110)
	close.pressed.connect(func():
		ui_block()
		daily_panel.visible = false)
	head.add_child(close)
	box.add_child(head)
	_daily_list = VBoxContainer.new()
	_daily_list.add_theme_constant_override("separation", 10)
	box.add_child(_daily_list)

func _daily_refresh() -> void:
	Quests._daily_roll()
	for c in _daily_list.get_children():
		c.queue_free()
	var tasks: Array = Quests.daily["tasks"]
	for i in tasks.size():
		var t: Dictionary = tasks[i]
		var pc := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(10)
		sb.bg_color = Color(0.25, 0.16, 0.10, 0.7)
		sb.content_margin_left = 14; sb.content_margin_right = 14; sb.content_margin_top = 8; sb.content_margin_bottom = 8
		pc.add_theme_stylebox_override("panel", sb)
		var row := HBoxContainer.new()
		row.layout_direction = Control.LAYOUT_DIRECTION_RTL
		row.add_theme_constant_override("separation", 14)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(_mk_lbl(String(t["text_ar"]), 26))
		var prog := _mk_lbl("%d من %d   ·   %d عملة + %d خبرة" % [int(t["progress"]), int(t["count"]), int(t["coins"]), int(t["xp"])], 22, Color("#C9B79A"))
		info.add_child(prog)
		row.add_child(info)
		var btn: Button
		if t["claimed"]:
			btn = _mk_btn("اتسلّمت", Color("#4A3322"), 24, 150)
			btn.disabled = true
		elif Quests.daily_ready(i):
			btn = _mk_btn("استلم", Color("#3E8E41"), 26, 150)
			var idx := i
			btn.pressed.connect(func():
				ui_block()
				Quests.claim_daily(idx))
		else:
			btn = _mk_btn("لسه", Color("#4A3322"), 24, 150)
			btn.disabled = true
		row.add_child(btn)
		pc.add_child(row)
		_daily_list.add_child(pc)


# ================= الشاشة المركزية (القائمة) =================
var hub_btn: Button
var hub_panel: PanelContainer
var _hub_grid: GridContainer

func _build_hub() -> void:
	hub_btn = _mk_btn("القائمة", Color("#5B4B8A"), 28, 150)
	hub_btn.custom_minimum_size = Vector2(150, 84)
	hub_btn.pressed.connect(func():
		ui_block()
		toggle_hub())
	bottom_bar.add_child(hub_btn)
	bottom_bar.move_child(hub_btn, 0)

func close_modals() -> void:
	for pn in [barn_panel, daily_panel, hub_panel, shop_panel, layers_panel]:
		if pn != null:
			pn.visible = false

func toggle_hub() -> void:
	_ensure_hub()
	var want: bool = not hub_panel.visible
	close_modals()
	hub_panel.visible = want
	if want:
		_hub_refresh()

func _ensure_hub() -> void:
	if hub_panel != null:
		return
	hub_panel = PanelContainer.new()
	hub_panel.visible = false
	hub_panel.add_theme_stylebox_override("panel", _style(Color(0.18, 0.11, 0.07, 0.97)))
	hub_panel.anchor_left = 0.5; hub_panel.anchor_right = 0.5
	hub_panel.anchor_top = 0.5; hub_panel.anchor_bottom = 0.5
	hub_panel.offset_left = -520; hub_panel.offset_right = 520
	hub_panel.offset_top = -205; hub_panel.offset_bottom = 205
	add_child(hub_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	hub_panel.add_child(box)
	var head := HBoxContainer.new()
	head.layout_direction = Control.LAYOUT_DIRECTION_RTL
	var title := _mk_lbl("القائمة", 34, Color("#FFE08A"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := _mk_btn("إغلاق", Color("#6B4B32"), 24, 110)
	close.pressed.connect(func():
		ui_block()
		hub_panel.visible = false)
	head.add_child(close)
	box.add_child(head)
	_hub_grid = GridContainer.new()
	_hub_grid.columns = 4
	_hub_grid.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_hub_grid.add_theme_constant_override("h_separation", 14)
	_hub_grid.add_theme_constant_override("v_separation", 14)
	box.add_child(_hub_grid)

func _hub_card(title: String, status: String, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = title + "\n" + status
	b.add_theme_font_override("font", _ui_font)
	b.add_theme_font_size_override("font_size", 24)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, _style(col))
	b.add_theme_color_override("font_color", Color("#FFF1D0"))
	b.custom_minimum_size = Vector2(238, 140)
	b.pressed.connect(func():
		ui_block()
		cb.call())
	return b

func _hub_refresh() -> void:
	for c in _hub_grid.get_children():
		c.queue_free()
	var n_items := 0
	for k in GameState.inventory.keys():
		n_items += GameState.count(k)
	var exp: Dictionary = World.next_expansion()
	var exp_s: String = "الأرض كاملة" if exp.is_empty() else "%d عملة · مستوى %d" % [EconomyC.expansion_cost(exp), int(exp.get("level", 1))]
	var ready_d: int = Quests.daily_ready_count()
	var ready_o: int = Orders.deliverable_count()
	_hub_grid.add_child(_hub_card("المتجر", "عندك %d عملة" % GameState.coins, Color("#8A5A2B"), func():
		hub_panel.visible = false
		show_shop()))
	_hub_grid.add_child(_hub_card("المخزن", "%d حاجة جوه" % n_items, Color("#3E8E41"), func():
		hub_panel.visible = false
		toggle_barn()))
	_hub_grid.add_child(_hub_card("مهام اليوم", ("%d جاهزة للاستلام" % ready_d) if ready_d > 0 else "كمّل مهامك", Color("#2F6F8F"), func():
		hub_panel.visible = false
		toggle_daily()))
	_hub_grid.add_child(_hub_card("الطلبات", ("%d جاهز للتسليم" % ready_o) if ready_o > 0 else "مفيش جاهز", Color("#2F6F8F"), func():
		hub_panel.visible = false
		_toggle_orders()))
	_hub_grid.add_child(_hub_card("وسّع الأرض", exp_s, Color("#6F4FA0"), func():
		hub_panel.visible = false
		expand_btn.pressed.emit()))
	_hub_grid.add_child(_hub_card("الطبقات", "%d من %d ظاهرة" % [main_ref.layers_shown(), main_ref.LAYERS.size()], Color("#3F6E5A"), func():
		hub_panel.visible = false
		toggle_layers()))
	_hub_grid.add_child(_hub_card("الإزالة", "شغّالة" if (main_ref != null and main_ref.remove_mode) else "موقوفة", Color("#7A4A2A"), func():
		hub_panel.visible = false
		main_ref.set_remove_mode(not main_ref.remove_mode)))


# ================= الطبقات =================
var layers_panel: PanelContainer
var _layers_grid: GridContainer

func toggle_layers() -> void:
	_ensure_layers()
	var want: bool = not layers_panel.visible
	close_modals()
	layers_panel.visible = want
	if want:
		_layers_refresh()

func _ensure_layers() -> void:
	if layers_panel != null:
		return
	layers_panel = PanelContainer.new()
	layers_panel.visible = false
	layers_panel.add_theme_stylebox_override("panel", _style(Color(0.18, 0.11, 0.07, 0.97)))
	layers_panel.anchor_left = 0.5; layers_panel.anchor_right = 0.5
	layers_panel.anchor_top = 0.5; layers_panel.anchor_bottom = 0.5
	layers_panel.offset_left = -540; layers_panel.offset_right = 540
	layers_panel.offset_top = -150; layers_panel.offset_bottom = 150
	add_child(layers_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	layers_panel.add_child(box)
	var head := HBoxContainer.new()
	head.layout_direction = Control.LAYOUT_DIRECTION_RTL
	var title := _mk_lbl("الطبقات", 34, Color("#FFE08A"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var back := _mk_btn("رجوع", Color("#6B4B32"), 24, 110)
	back.pressed.connect(func():
		ui_block()
		toggle_layers()
		toggle_hub())
	head.add_child(back)
	box.add_child(head)
	_layers_grid = GridContainer.new()
	_layers_grid.columns = 4
	_layers_grid.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_layers_grid.add_theme_constant_override("h_separation", 14)
	_layers_grid.add_theme_constant_override("v_separation", 14)
	box.add_child(_layers_grid)

func _layers_refresh() -> void:
	for c in _layers_grid.get_children():
		c.queue_free()
	for l in main_ref.LAYERS:
		var on: bool = not main_ref.layers_hidden.get(l[0], false)
		var id: String = l[0]
		var b := _mk_btn(("ظاهر · " if on else "مخفي · ") + l[1], Color("#3E8E41") if on else Color("#4A3322"), 26, 250)
		b.custom_minimum_size = Vector2(238, 72)
		b.pressed.connect(func():
			ui_block()
			main_ref.toggle_layer(id)
			_layers_refresh())
		_layers_grid.add_child(b)
