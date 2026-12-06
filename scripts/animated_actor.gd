extends Node3D
## شخصية/حيوان متحرك: حالة (idle/walk/work/celebrate/happy) + اتجاه (down/up) + قلب أفقي.
## الفن مرسوم "وشه لليمين" والاتجاهين فقط: down (ناحية الكاميرا) و up (بعيد عنها).
## لو الاتجاهات طلعت معكوسة عندك عدّل الثابتين تحت بعد أول تجربة.
const TOWARD_CAMERA := Vector2i(1, 1)    # دلتا الشبكة اللي بتقرّب من الكاميرا
const SCREEN_RIGHT := Vector2i(1, -1)    # دلتا الشبكة اللي بتروح يمين الشاشة

var sprite: AnimatedSprite3D
var actor_id := ""
var facing_up := false
var _base := "idle"
var _once := ""
var _frame_size := Vector2.ZERO
var _anchor := Vector2(0.5, 0.92)
var _pixel_size := 0.01

func setup(id: String) -> bool:
	if not preload("res://scripts/anim_library.gd").has(id):
		return false
	actor_id = id
	var m := preload("res://scripts/anim_library.gd").meta(id)
	var fs: Array = m["frame"]
	_frame_size = Vector2(float(fs[0]), float(fs[1]))
	_pixel_size = float(m.get("pixel_size", 0.01))
	var a: Array = m.get("anchor", [0.5, 0.92])
	_anchor = Vector2(float(a[0]), float(a[1]))
	sprite = AnimatedSprite3D.new()
	sprite.sprite_frames = preload("res://scripts/anim_library.gd").frames(id)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.pixel_size = _pixel_size
	sprite.offset = Vector2((0.5 - _anchor.x) * _frame_size.x, (_anchor.y - 0.5) * _frame_size.y)
	sprite.animation_finished.connect(_on_finished)
	add_child(sprite)
	_apply()
	return true

func face_delta(d: Vector2i) -> void:
	if d == Vector2i.ZERO or sprite == null:
		return
	facing_up = (d.x * TOWARD_CAMERA.x + d.y * TOWARD_CAMERA.y) < 0
	var sx := d.x * SCREEN_RIGHT.x + d.y * SCREEN_RIGHT.y
	if sx != 0:
		sprite.flip_h = sx < 0
	_apply()

func set_base(state: String) -> void:
	if state == _base:
		return
	_base = state
	_apply()

## حركة لمرة واحدة (celebrate مثلا) وبعدين يرجع للحالة الأساسية
func play_once(state: String) -> void:
	_once = state
	_apply()
	if sprite and sprite.sprite_frames.get_animation_loop(sprite.animation):
		get_tree().create_timer(2.0).timeout.connect(func():
			if _once == state:
				_once = ""
				_apply())

func _clip(state: String) -> String:
	var dir := "up" if facing_up else "down"
	for c in ["%s_%s" % [state, dir], "%s_down" % state, "idle_%s" % dir, "idle_down"]:
		if sprite.sprite_frames.has_animation(c):
			return c
	return ""

func _apply() -> void:
	if sprite == null:
		return
	var name := _clip(_once if _once != "" else _base)
	if name == "":
		return
	if sprite.animation != name or not sprite.is_playing():
		sprite.play(name)

func _on_finished() -> void:
	if _once != "":
		_once = ""
		_apply()

func set_selected(on: bool) -> void:
	if sprite:
		sprite.modulate = Color(1.35, 1.3, 1.15) if on else Color.WHITE

func screen_rect(cam: Camera3D) -> Rect2:
	var up := cam.global_transform.basis.y
	var right := cam.global_transform.basis.x
	var w := _frame_size.x * _pixel_size
	var h := _frame_size.y * _pixel_size
	var base := global_position
	var p1 := cam.unproject_position(base - right * w * _anchor.x - up * h * (1.0 - _anchor.y))
	var p2 := cam.unproject_position(base + right * w * (1.0 - _anchor.x) + up * h * _anchor.y)
	var r := Rect2(p1, Vector2.ZERO).expand(p2)
	return r.grow_individual(-r.size.x * 0.2, -r.size.y * 0.1, -r.size.x * 0.2, -r.size.y * 0.05)
