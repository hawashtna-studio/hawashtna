extends Control
## لوحة الطلبات (مودال): سكريم + كارت لكل طلب + زرار تسليم واحد واضح.
const UtilC := preload("res://core/util.gd")

var font: Font
var on_delivered := Callable()
var on_closed := Callable()
var _card_row: HBoxContainer
var _title: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := MarginContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_theme_constant_override("margin_left", 30)
	center.add_theme_constant_override("margin_right", 30)
	center.add_theme_constant_override("margin_top", 34)
	center.add_theme_constant_override("margin_bottom", 104)
	add_child(center)
	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(mid)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.10, 0.07, 0.98)
	sb.set_corner_radius_all(18)
	sb.border_color = Color("#FFF1D0")
	sb.set_border_width_all(3)
	sb.content_margin_left = 18; sb.content_margin_right = 18
	sb.content_margin_top = 14; sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	_title = Label.new()
	_title.text = "طلبات أهل القرية"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_color_override("font_color", Color("#FFE9B8"))
	head.add_child(_title)
	var close := Button.new()
	close.text = "✕"
	close.custom_minimum_size = Vector2(46, 40)
	close.pressed.connect(close_panel)
	head.add_child(close)
	_card_row = HBoxContainer.new()
	_card_row.add_theme_constant_override("separation", 12)
	_card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_card_row)
	var foot := Label.new()
	foot.text = "الطلبات بتتجدد لوحدها — سلّم اللي جاهز"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_color_override("font_color", Color("#C9B79A"))
	foot.add_theme_font_size_override("font_size", 14)
	v.add_child(foot)
	Orders.changed.connect(_rebuild)
	GameState.inventory_changed.connect(_rebuild)
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(func(): if visible: _rebuild())
	add_child(t)
	_apply_font(self)

func open_panel() -> void:
	visible = true
	_rebuild()
	var b := _first_button()
	if b != null:
		b.grab_focus()

func close_panel() -> void:
	visible = false
	if on_closed.is_valid():
		on_closed.call()

func toggle() -> void:
	if visible:
		close_panel()
	else:
		open_panel()

func _first_button() -> Button:
	for c in _card_row.get_children():
		for n in c.find_children("*", "Button", true, false):
			if not n.disabled:
				return n
	return null

func _apply_font(n: Node) -> void:
	if font == null:
		return
	if n is Control:
		n.add_theme_font_override("font", font)
		if n is Button:
			n.add_theme_font_size_override("font_size", 20)
			n.add_theme_color_override("font_color", Color("#FFF1D0"))
	for c in n.get_children():
		_apply_font(c)

func _plate(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 0.93, 0.8, 0.25)
	sb.content_margin_left = 12; sb.content_margin_right = 12
	sb.content_margin_top = 10; sb.content_margin_bottom = 10
	return sb

func _btn_style(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(2)
	sb.border_color = Color("#FFF1D0")
	sb.content_margin_top = 6; sb.content_margin_bottom = 6
	return sb

func _pop(b: Button) -> void:
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(0.94, 0.94), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _rebuild() -> void:
	if not visible:
		return
	for c in _card_row.get_children():
		c.queue_free()
	var ready_n := 0
	for i in Orders.slots.size():
		_card_row.add_child(_card(i, Orders.slots[i]))
		if Orders.can_deliver(i):
			ready_n += 1
	_title.text = "طلبات أهل القرية" + ("  —  %d جاهز للتسليم" % ready_n if ready_n > 0 else "")
	_apply_font(self)

func _card(i: int, slot: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(282, 0)
	p.add_theme_stylebox_override("panel", _plate(Color(0.24, 0.16, 0.11, 0.98)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	if not slot.has("order"):
		var w := Label.new()
		w.text = "زبون جديد بعد %s" % UtilC.fmt_duration(Orders.wait_left(slot))
		w.add_theme_color_override("font_color", Color("#C9B79A"))
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(w)
		return p
	var o: Dictionary = slot["order"]
	var cust: Dictionary = ItemDB.customers.get(o["customer"], {})
	var head_row := HBoxContainer.new()
	v.add_child(head_row)
	if cust.has("portrait"):
		var por := TextureRect.new()
		por.texture = ItemDB.texture(String(cust["portrait"]))
		por.custom_minimum_size = Vector2(54, 54)
		por.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		por.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		head_row.add_child(por)
	var name_l := Label.new()
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.text = String(cust.get("name_ar", "زبون"))
	name_l.add_theme_font_size_override("font_size", 21)
	name_l.add_theme_color_override("font_color", Color("#FFD98A"))
	head_row.add_child(name_l)
	var g := Label.new()
	g.text = String(o.get("greeting", ""))
	g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.custom_minimum_size.x = 254
	g.add_theme_font_size_override("font_size", 15)
	g.add_theme_color_override("font_color", Color("#EADCC6"))
	v.add_child(g)
	v.add_child(HSeparator.new())
	var missing: Array = []
	for id in o["lines"]:
		var need := int(o["lines"][id])
		var have := GameState.count(id)
		var enough := have >= need
		var row := HBoxContainer.new()
		var mark := Label.new()
		mark.text = "✔" if enough else "✘"
		mark.add_theme_color_override("font_color", Color("#8FE08A") if enough else Color("#FF9B84"))
		row.add_child(mark)
		if ItemDB.products.has(id):
			var ic := TextureRect.new()
			ic.texture = ItemDB.texture("icons/%s.png" % id)
			ic.custom_minimum_size = Vector2(28, 28)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ic)
		var nm := Label.new()
		nm.text = ItemDB.item_name(id)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		var cnt := Label.new()
		cnt.text = "المطلوب %d · معاك %d" % [need, have]
		cnt.add_theme_color_override("font_color", Color("#FFF1D0") if enough else Color("#FFC2B0"))
		row.add_child(cnt)
		v.add_child(row)
		if not enough:
			missing.append("%s %d" % [ItemDB.item_name(id), need - have])
	var r := Label.new()
	r.text = "المكافأة:  %d عملة  +  %d خبرة" % [int(o["coins"]), int(o["xp"])]
	r.add_theme_color_override("font_color", Color("#BFE9A8"))
	v.add_child(r)
	var ok := Button.new()
	var can := Orders.can_deliver(i)
	ok.text = "سلّم" if can else "ناقص: " + "، ".join(missing)
	ok.disabled = not can
	ok.custom_minimum_size = Vector2(0, 46)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		ok.add_theme_stylebox_override(st, _btn_style(Color("#3E8E41") if can else Color("#5A5048")))
	ok.add_theme_color_override("font_color", Color("#FFF1D0") if can else Color("#D8CBBA"))
	ok.pressed.connect(func():
		_pop(ok)
		if Orders.deliver(i) and on_delivered.is_valid():
			on_delivered.call(o))
	v.add_child(ok)
	var no := Button.new()
	no.text = "ارمِ الطلب"
	no.flat = true
	no.custom_minimum_size = Vector2(0, 34)
	no.add_theme_font_size_override("font_size", 14)
	no.add_theme_color_override("font_color", Color("#C9B79A"))
	no.pressed.connect(func(): Orders.skip(i))
	v.add_child(no)
	return p
