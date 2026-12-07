extends Node3D
## Isometric orthographic camera: one-finger drag pan, two-finger pinch zoom,
## min/max zoom, recenter, smooth lerp. No rotation (yet).

signal tapped(screen_pos: Vector2)
## السحب المتواصل: main بيقولنا إن اللي تحت الصباع قابل للسحب (grab_armed)،
## وإحنا بنبلّغه بالبداية والحركة والرفع. لو مش مسلّح، السحب بيفضل تحريك كاميرا زي الأول.
signal drag_begin(screen_pos: Vector2)
signal drag_to(screen_pos: Vector2)
signal drag_end(screen_pos: Vector2)
var grab_armed := false
var grabbing := false

const PITCH_DEG := 30.0
const YAW_DEG := 45.0
const MIN_SIZE := 4.5    # zoomed in  (orthographic size = world units visible vertically)
const MAX_SIZE := 20.0   # zoomed out
const DEFAULT_SIZE := 11.0
const SMOOTH := 12.0
const TAP_MAX_MOVE := 14.0
const TAP_MAX_TIME := 0.4

var map_size := Vector2(32, 32)
var cam: Camera3D
var target_pos := Vector3.ZERO
var target_size := DEFAULT_SIZE
var ignore_rect_provider: Callable
var ui_hit_provider: Callable   # (p: Vector2) -> bool : لمسة على عنصر واجهة فعلي
var _touches := {}       # index -> current position
var _start := {}         # index -> [start pos, start time]
var _moved := {}         # index -> total movement
var _pinch_start_dist := 0.0
var _pinch_start_size := 0.0
var _was_multi := false

func _ready() -> void:
	rotation_degrees.y = YAW_DEG
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = DEFAULT_SIZE
	cam.near = 0.1
	cam.far = 300.0
	var b := Basis(Vector3.RIGHT, deg_to_rad(-PITCH_DEG))
	cam.transform = Transform3D(b, b * Vector3(0, 0, 80))
	add_child(cam)
	cam.current = true
	recenter(true)

func center_pos() -> Vector3:
	return Vector3(map_size.x * 0.5, 0, map_size.y * 0.5)

func recenter(instant := false) -> void:
	target_pos = center_pos()
	target_size = DEFAULT_SIZE
	if instant:
		position = target_pos
		cam.size = target_size

# ---- اهتزاز الكاميرا (trauma) ----
var trauma := 0.0
var shake_strength := 1.0
var _sh_t := 0.0
func add_trauma(a: float) -> void:
	trauma = clampf(trauma + a, 0.0, 1.0)

func _shake(dt: float) -> void:
	if cam == null:
		return
	if trauma <= 0.0:
		if cam.h_offset != 0.0 or cam.v_offset != 0.0:
			cam.h_offset = 0.0
			cam.v_offset = 0.0
		return
	trauma = maxf(trauma - 1.2 * dt, 0.0)
	var s := trauma * trauma * shake_strength
	_sh_t += dt * 30.0
	cam.h_offset = 14.0 * s * (0.6 * sin(_sh_t * 1.7) + 0.4 * sin(_sh_t * 2.9))
	cam.v_offset = 9.0 * s * (0.6 * sin(_sh_t * 2.3) + 0.4 * sin(_sh_t * 3.7))

func _process(dt: float) -> void:
	_shake(dt)
	var k := 1.0 - exp(-SMOOTH * dt)
	position = position.lerp(target_pos, k)
	cam.size = lerpf(cam.size, target_size, k)

func _units_per_px() -> float:
	return cam.size / get_viewport().get_visible_rect().size.y

func _clamp_target() -> void:
	# Keep the view centre inside the map (plus a small margin).
	var m := 1.0
	target_pos.x = clampf(target_pos.x, -m, map_size.x + m)
	target_pos.z = clampf(target_pos.z, -m, map_size.y + m)
	target_pos.y = 0.0

func pan_by_pixels(d: Vector2) -> void:
	var u := _units_per_px()
	var right := global_transform.basis.x
	var fwd := -global_transform.basis.z   # ground-plane "up on screen"
	target_pos -= right * d.x * u
	target_pos += fwd * d.y * u / sin(deg_to_rad(PITCH_DEG))
	_clamp_target()

func zoom_to(size: float) -> void:
	target_size = clampf(size, MIN_SIZE, MAX_SIZE)

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		_on_touch(ev)
	elif ev is InputEventScreenDrag:
		_on_drag(ev)
	elif not DisplayServer.is_touchscreen_available() and not _movie():
		_desktop(ev)

func _blocked(p: Vector2) -> bool:
	if ui_hit_provider.is_valid():
		return bool(ui_hit_provider.call(p))
	if ignore_rect_provider.is_valid():
		var r: Rect2 = ignore_rect_provider.call()
		return r.has_point(p)
	return false

func _on_touch(ev: InputEventScreenTouch) -> void:
	if ev.pressed:
		if _blocked(ev.position):
			return
		_touches[ev.index] = ev.position
		_start[ev.index] = [ev.position, Time.get_ticks_msec() / 1000.0 if not _movie() else _t]
		_moved[ev.index] = 0.0
		if _touches.size() == 1:
			drag_begin.emit(ev.position)
		if _touches.size() == 2:
			_was_multi = true
			_begin_pinch()
	else:
		if not _touches.has(ev.index):
			return
		var st = _start[ev.index]
		var now: float = Time.get_ticks_msec() / 1000.0 if not _movie() else _t
		if grabbing:
			grabbing = false
			grab_armed = false
			drag_end.emit(ev.position)
			_touches.erase(ev.index)
			_start.erase(ev.index)
			_moved.erase(ev.index)
			_was_multi = false
			return
		if _touches.size() == 1 and not _was_multi and _moved[ev.index] < TAP_MAX_MOVE and now - st[1] < TAP_MAX_TIME:
			tapped.emit(ev.position)
		_touches.erase(ev.index)
		_start.erase(ev.index)
		_moved.erase(ev.index)
		if _touches.is_empty():
			_was_multi = false
		elif _touches.size() == 1:
			_pinch_start_dist = 0.0

var _t := 0.0
func _movie() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.contains("demo"):
			return true
	return false
func _physics_process(dt: float) -> void:
	_t += dt

func _begin_pinch() -> void:
	var ks := _touches.keys()
	_pinch_start_dist = (_touches[ks[0]] - _touches[ks[1]]).length()
	_pinch_start_size = target_size

func _on_drag(ev: InputEventScreenDrag) -> void:
	if not _touches.has(ev.index):
		return
	_touches[ev.index] = ev.position
	_moved[ev.index] += ev.relative.length()
	if _touches.size() == 1:
		if grabbing:
			drag_to.emit(ev.position)
			return
		if grab_armed and _moved[ev.index] >= TAP_MAX_MOVE:
			grabbing = true
			drag_to.emit(ev.position)
			return
		if _moved[ev.index] >= TAP_MAX_MOVE:
			pan_by_pixels(ev.relative)
	elif _touches.size() >= 2:
		var ks := _touches.keys()
		var dist: float = (_touches[ks[0]] - _touches[ks[1]]).length()
		if _pinch_start_dist > 1.0 and dist > 1.0:
			zoom_to(_pinch_start_size * _pinch_start_dist / dist)

var _mouse_down := false
func _desktop(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed and _blocked(ev.position):
				return
			_mouse_down = ev.pressed
			if ev.pressed:
				_start[-1] = ev.position
				_moved[-1] = 0.0
			elif _blocked(ev.position):
				_start.erase(-1)
				_moved.erase(-1)
			elif _start.has(-1) and _moved.get(-1, 99.0) < TAP_MAX_MOVE:
				_start.erase(-1)
				_moved.erase(-1)
				tapped.emit(ev.position)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_to(target_size * 0.9)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_to(target_size / 0.9)
	elif ev is InputEventMouseMotion and _mouse_down:
		_moved[-1] = _moved.get(-1, 0.0) + ev.relative.length()
		if _moved[-1] >= TAP_MAX_MOVE:
			pan_by_pixels(ev.relative)

func screen_to_cell(p: Vector2) -> Vector2i:
	var o := cam.project_ray_origin(p)
	var n := cam.project_ray_normal(p)
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(o, n)
	if hit == null:
		return Vector2i(-9999, -9999)
	return Vector2i(floori(hit.x), floori(hit.z))
