extends RefCounted
## يبني SpriteFrames من أطلس PNG + data/animations.json (ينتجهم tools/pack_sheet.py).
## لو الأطلس مش موجود has() ترجّع false واللعبة تستخدم الـsprite الثابت القديم.
const ART_DIR := "res://art/"
static var _meta: Dictionary = {}
static var _frames: Dictionary = {}
static var _loaded := false

static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var f := FileAccess.open("res://data/animations.json", FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_meta = parsed

static func has(id: String) -> bool:
	_ensure()
	return _meta.has(id) and ResourceLoader.exists(ART_DIR + String(_meta[id].get("texture", "")))

static func meta(id: String) -> Dictionary:
	_ensure()
	return _meta.get(id, {})

static func frames(id: String) -> SpriteFrames:
	if _frames.has(id):
		return _frames[id]
	var m := meta(id)
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var tex: Texture2D = load(ART_DIR + String(m["texture"]))
	var fs: Array = m["frame"]
	var fw := int(fs[0])
	var fh := int(fs[1])
	var cols := int(m["columns"])
	var clips: Dictionary = m["clips"]
	for clip in clips:
		var c: Dictionary = clips[clip]
		sf.add_animation(clip)
		sf.set_animation_speed(clip, float(c.get("fps", 10)))
		sf.set_animation_loop(clip, bool(c.get("loop", true)))
		for i in int(c["frames"]):
			var idx := int(c["start"]) + i
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2((idx % cols) * fw, floori(float(idx) / cols) * fh, fw, fh)
			sf.add_frame(clip, at)
	_frames[id] = sf
	return sf
