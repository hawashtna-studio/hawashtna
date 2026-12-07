extends Node3D
## شخصية بتمشي. لو في أطلس أنيميشن (AnimLibrary) بتستخدمه، وإلا sprite ثابت (fallback).
## بتشتغل (work) لما توصل جنب حقل فيه محصول، وبتحتفل لما طلبها يتسلّم.
const STEP_TIME := 0.55
const AnimatedActorC := preload("res://scripts/animated_actor.gd")
var mgr
var type_id := ""
var cell: Vector2i
var actor
var _sprite: Sprite3D
var _alive := true

func setup(m, id: String, start: Vector2i) -> void:
	mgr = m
	type_id = id
	cell = start
	position = World.cell_to_world(cell)
	actor = AnimatedActorC.new()
	add_child(actor)
	_add_walker_shadow()
	if not actor.setup(type_id):
		actor.queue_free()
		actor = null
		var d := ItemDB.def(type_id)
		var tex := ItemDB.texture(d.get("texture", ""))
		if tex:
			_sprite = _make_sprite(tex, float(d.get("ww", 0.6)) * float(d.get("scale", 1.0)), d.get("anchor", [0.5, 0.97]))
			add_child(_sprite)
	Orders.order_delivered.connect(_on_order)
	_run()

func _exit_tree() -> void:
	_alive = false

## قاعدة عامة: أكتور واقف جوه أرضية مبنى و**أبعَد من المبنى نفسه** مايتّرسِمش.
## لو أقرَب من المبنى (واقف قدامه) بيترسم عادي — ده ترتيب صح مش تسريب.
func _building_node(o) -> Node3D:
	var m = mgr.get_parent()
	if m == null or m.get("assets") == null:
		return null
	for a in m.assets:
		if String(a.get("name", "")) == String(o.type) and a.get("origin") == o.origin:
			return a.get("node")
	return null

func _process(_d: float) -> void:
	if actor == null:
		return
	var o := World.object_at(World.world_to_cell(global_position))
	var hide := false
	if o != null and String(ItemDB.def(o.type).get("category", "")) == "building":
		var bn := _building_node(o)
		var cam := get_viewport().get_camera_3d()
		if bn != null and cam != null:
			var inv: Transform3D = cam.global_transform.affine_inverse()
			var ad: float = (inv * global_position).z
			var bd: float = (inv * bn.global_position).z
			hide = ad < bd - 0.001      # أكتر سالبية = أبعَد عن الكاميرا
	if actor.visible == hide:
		actor.visible = not hide
		if _sh != null:
			_sh.visible = not hide

func _on_order(o: Dictionary) -> void:
	if actor and String(o.get("customer", "")) == type_id:
		actor.play_once("celebrate")

func _run() -> void:
	while _alive:
		await get_tree().create_timer(randf_range(1.5, 5.0)).timeout
		if not _alive:
			return
		if mgr.is_solid(cell):
			cell = mgr.nearest_free(cell)
			position = World.cell_to_world(cell)
		var path: Array = mgr.find_path(cell, mgr.pick_target(cell))
		for i in range(1, path.size()):
			if not _alive:
				return
			if mgr.is_solid(path[i]):
				break
			await _step(path[i])
		if actor:
			actor.set_base("idle")
			if mgr.next_to_growing_field(cell):
				actor.set_base("work")
				await get_tree().create_timer(randf_range(2.0, 4.0)).timeout
				if _alive and actor:
					actor.set_base("idle")

func _step(c: Vector2i) -> void:
	var d := c - cell
	if actor:
		actor.face_delta(d)
		actor.set_base("walk")
	elif _sprite and d != Vector2i.ZERO:
		_sprite.flip_h = (d.x - d.y) < 0
	var tw := create_tween()
	tw.tween_property(self, "position", World.cell_to_world(c), STEP_TIME)
	if _sprite:
		var b := create_tween()
		b.tween_property(_sprite, "position:y", 0.07, STEP_TIME * 0.5).set_trans(Tween.TRANS_SINE)
		b.tween_property(_sprite, "position:y", 0.0, STEP_TIME * 0.5).set_trans(Tween.TRANS_SINE)
	await tw.finished
	cell = c


func _make_sprite(tex: Texture2D, ww: float, anchor) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.double_sided = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	s.pixel_size = ww / w
	s.centered = true
	var a := Vector2(float(anchor[0]), float(anchor[1]))
	s.offset = Vector2((0.5 - a.x) * w, (a.y - 0.5) * h)
	return s

var _sh_mat_w: StandardMaterial3D
var _sh: MeshInstance3D
func _shadow_material() -> StandardMaterial3D:
	if _sh_mat_w == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.42))
		g.set_color(1, Color(0, 0, 0, 0.0))
		g.set_offset(0, 0.0)
		g.set_offset(1, 0.62)
		g.add_point(0.34, Color(0, 0, 0, 0.28))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_sh_mat_w = StandardMaterial3D.new()
		_sh_mat_w.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sh_mat_w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sh_mat_w.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_sh_mat_w.albedo_texture = gt
		_sh_mat_w.render_priority = -1
	return _sh_mat_w

func _add_walker_shadow() -> void:
	if OS.get_environment("HAW_NOSHM") != "":
		return
	var sh := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(0.62, 0.34)
	sh.mesh = pl
	sh.material_override = _shadow_material()
	sh.rotation_degrees.y = 45.0
	sh.position = Vector3(-0.10, 0.014, 0.10)
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sh = sh
	add_child(sh)
