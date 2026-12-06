extends RefCounted
## ui/screens/shop.gd — شاشة المتجر: عرض فقط.
## نقل حرفي من hud.show_shop: نفس النصوص، نفس ترتيب إنشاء العناصر، نفس الأحجام والألوان والخطوط،
## ونفس توصيل الأزرار. البيانات بتيجي من ui_model (قراءة لحظية)، والشراء بيمرّ للدالة الأصلية في main.
## مفيش أي مرجع مباشر لـGameState/Quests/Orders/World/Farm هنا.

const UiModel := preload("res://ui/ui_model.gd")

## body: حاوية الشاشة. style: دالة تنسيق الأزرار في hud. on_press: ui_block. buy: نداء الشراء الأصلي.
static func build(body: VBoxContainer, font: Font, style: Callable, on_press: Callable, buy: Callable) -> void:
	var title := Label.new()
	title.text = "المتجر — %d عملة" % UiModel.coins()
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#FFF1D0"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)

	var ftitle := Label.new()
	ftitle.text = "السور"
	ftitle.add_theme_font_override("font", font)
	ftitle.add_theme_font_size_override("font_size", 24)
	ftitle.add_theme_color_override("font_color", Color("#F0D9A8"))
	body.add_child(ftitle)

	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 10)
	body.add_child(frow)
	for fid in UiModel.fence_ids():
		var fe: Dictionary = UiModel.fence_entry(fid)
		if bool(fe["empty"]):
			continue
		var active: bool = bool(fe["active"])
		var flocked: bool = bool(fe["locked"])
		var fb := Button.new()
		fb.text = "%s\n%s" % [fe["name_ar"], "مفعّل" if active else ("%s عملة" % UiModel.ar_num(int(fe["price"])) if not flocked else "مستوى %s" % UiModel.ar_num(int(fe["level"])))]
		fb.add_theme_font_override("font", font)
		fb.add_theme_font_size_override("font_size", 19)
		fb.custom_minimum_size = Vector2(200, 62)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			fb.add_theme_stylebox_override(st, style.call(Color("#8A5A2B") if active else Color("#3E8E41") if not flocked else Color("#6B6259")))
		fb.add_theme_color_override("font_color", Color("#FFF1D0"))
		fb.disabled = active or flocked
		var fid2: String = String(fid)
		fb.pressed.connect(func():
			on_press.call()
			if buy.is_valid():
				buy.call(fid2))
		frow.add_child(fb)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 280)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	for id in UiModel.shop_item_ids():
		var e: Dictionary = UiModel.shop_entry(id)
		var locked: bool = bool(e["locked"])
		var poor: bool = not bool(e["affordable"])
		var active: bool = bool(e["active"])
		var b := Button.new()
		b.text = "%s\n%s" % [e["name_ar"], "مفعّل" if active else ("%s عملة\n%s" % [UiModel.ar_num(int(e["price"])), ("مستوى %s" % UiModel.ar_num(int(e["level"]))) if locked else "متاح"])]
		b.add_theme_font_override("font", font)
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size = Vector2(138, 66)
		var col := Color("#3E8E41") if not locked and not poor else Color("#6B6259")
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, style.call(col))
		b.add_theme_color_override("font_color", Color("#FFF1D0"))
		b.disabled = locked or poor or active
		if not locked:
			var bid: String = String(id)
			b.pressed.connect(func():
				on_press.call()
				if buy.is_valid():
					buy.call(bid))
		grid.add_child(b)

	var hint := Label.new()
	hint.text = "اختار حاجة وبعدين اضغط على الأرض لبنائها"
	hint.add_theme_font_override("font", font)
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color("#F0D9A8"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(hint)
