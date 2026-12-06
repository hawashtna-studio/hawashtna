class_name UiFont
## Shared UI font: Changa (OFL, Arabic + Latin), bold weight.
static var _f: FontVariation

static func get_font() -> Font:
	if _f == null:
		_f = FontVariation.new()
		_f.base_font = load("res://fonts/changa.ttf")
		_f.variation_opentype = {"wght": 700}
	return _f
