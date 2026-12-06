extends RefCounted
## ArtDB — مسؤولية واحدة: تحميل بيانات عرض الأصول من data/art.json والتحقق منها.
## مفيش أي منطق لعب هنا. المخرَج بنفس شكل جدول ART القديم بالظبط:
##   name -> [texture: String, ww: float, anchor: Vector2, footprint: Vector2i]
## أي مدخل ناقص أو غير صالح بيتسجّل في _errors ويتشال من النتيجة (مع رسالة واضحة)،
## عشان خطأ في البيانات يبان في اللوج بدل ما يظهر كسبرايت مختفي بصمت.

const PATH := "res://data/art.json"
const REQUIRED_KEYS := ["texture", "ww", "anchor", "footprint"]

static var _errors: Array = []
static var _warnings: Array = []

static func last_errors() -> Array:
	return _errors

static func last_warnings() -> Array:
	return _warnings

static func load_table(path := PATH) -> Dictionary:
	_errors = []
	_warnings = []
	var out := {}
	if not FileAccess.file_exists(path):
		_fail("ملف بيانات الفن مش موجود: " + path)
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		_fail("مش قادر أفتح ملف بيانات الفن: " + path)
		return out
	var text := f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(text) != OK:
		_fail("JSON غير صالح في %s — سطر %d: %s" % [path, parser.get_error_line(), parser.get_error_message()])
		return out
	var root = parser.data
	if typeof(root) != TYPE_DICTIONARY:
		_fail("جذر بيانات الفن لازم يكون كائن JSON: " + path)
		return out
	if not root.has("assets") or typeof(root["assets"]) != TYPE_DICTIONARY:
		_fail("مفتاح \"assets\" ناقص أو مش كائن في: " + path)
		return out
	var raw: Dictionary = root["assets"]
	for name in raw.keys():
		var entry := _validate(String(name), raw[name])
		if entry.is_empty():
			continue
		out[String(name)] = entry
	_report(out.size(), raw.size())
	return out

static func _validate(name: String, d) -> Array:
	if typeof(d) != TYPE_DICTIONARY:
		_err(name, "المدخل مش كائن JSON")
		return []
	for k in REQUIRED_KEYS:
		if not d.has(k):
			_err(name, "مفتاح ناقص: " + k)
			return []
	var tex = d["texture"]
	if typeof(tex) != TYPE_STRING or String(tex).strip_edges().is_empty():
		_err(name, "texture لازم يكون نص غير فاضي")
		return []
	if not String(tex).begins_with("res://"):
		_err(name, "texture لازم يبدأ بـres:// — القيمة: " + String(tex))
		return []
	var ww = d["ww"]
	if not (typeof(ww) == TYPE_FLOAT or typeof(ww) == TYPE_INT):
		_err(name, "ww لازم يكون رقم")
		return []
	if float(ww) <= 0.0:
		_err(name, "ww لازم أكبر من صفر — القيمة: %s" % ww)
		return []
	var an = d["anchor"]
	if typeof(an) != TYPE_ARRAY or (an as Array).size() != 2:
		_err(name, "anchor لازم يكون مصفوفة من رقمين [x, y]")
		return []
	var ax := float(an[0])
	var ay := float(an[1])
	if ax < 0.0 or ax > 1.0 or ay < 0.0 or ay > 1.0:
		_err(name, "anchor لازم بين 0 و1 — القيمة: [%s, %s]" % [ax, ay])
		return []
	var fp = d["footprint"]
	if typeof(fp) != TYPE_ARRAY or (fp as Array).size() != 2:
		_err(name, "footprint لازم يكون مصفوفة من رقمين [x, z]")
		return []
	var fx := int(fp[0])
	var fz := int(fp[1])
	if fx < 1 or fz < 1:
		_err(name, "footprint لازم خلية واحدة على الأقل — القيمة: [%d, %d]" % [fx, fz])
		return []
	if not ResourceLoader.exists(String(tex)):
		# تحذير مش خطأ: الكود القديم كان هيحاول يحمّل الصورة وقت الرسم.
		_warn(name, "الصورة مش موجودة: " + String(tex))
	return [String(tex), float(ww), Vector2(ax, ay), Vector2i(fx, fz)]

static func _fail(msg: String) -> void:
	_err("art.json", msg)

static func _err(name: String, msg: String) -> void:
	var line := "%s: %s" % [name, msg]
	_errors.append(line)
	push_error("ArtDB — " + line)

static func _warn(name: String, msg: String) -> void:
	var line := "%s: %s" % [name, msg]
	_warnings.append(line)
	push_warning("ArtDB — " + line)

static func _report(loaded: int, total: int) -> void:
	var tail := ""
	if _errors.size() > 0:
		tail += "  أخطاء: %d" % _errors.size()
	if _warnings.size() > 0:
		tail += "  تحذيرات: %d" % _warnings.size()
	print("ArtDB: %d/%d مدخل صالح%s" % [loaded, total, tail])
