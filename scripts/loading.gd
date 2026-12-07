extends CanvasLayer
## شاشة تحميل حقيقية.
## شريط التقدم بيتحرك مع خطوات بناء المشهد الفعلية (كل خطوة = شغل خلص)،
## مفيش مؤقت وهمي ولا نسبة مزوّقة.
## بتتعمل في main._ready قبل أي شغل تقيل، وبتتشال لما البناء يخلص.

var bar: ProgressBar
var pct: Label
var _shown := -1.0

func _ready() -> void:
	layer = 100

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.05, 0.04, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 16)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)

	var title := Label.new()
	title.text = "حواشتنا"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiFont.get_font())
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color("#E8C07A"))
	box.add_child(title)

	var sub := Label.new()
	sub.text = "جارٍ التحميل…"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", UiFont.get_font())
	sub.add_theme_font_size_override("font_size", 24)
	sub.add_theme_color_override("font_color", Color("#C9BFA6"))
	box.add_child(sub)

	bar = ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(560, 18)

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.16, 0.14, 0.11, 1.0)
	bg_style.set_corner_radius_all(9)
	bg_style.border_color = Color(0.42, 0.36, 0.25, 1.0)
	bg_style.set_border_width_all(2)
	bar.add_theme_stylebox_override("background", bg_style)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#E8C07A")
	fill.set_corner_radius_all(9)
	bar.add_theme_stylebox_override("fill", fill)
	box.add_child(bar)

	pct = Label.new()
	pct.text = "0%"
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pct.add_theme_font_override("font", UiFont.get_font())
	pct.add_theme_font_size_override("font_size", 22)
	pct.add_theme_color_override("font_color", Color("#C9BFA6"))
	box.add_child(pct)

func set_progress(done: int, total: int) -> void:
	if total <= 0:
		return
	var p := clampf(float(done) / float(total) * 100.0, 0.0, 100.0)
	if is_equal_approx(p, _shown):
		return
	_shown = p
	if bar != null:
		bar.value = p
	if pct != null:
		pct.text = str(int(round(p))) + "%"
