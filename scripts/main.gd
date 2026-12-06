extends Node3D
const UtilC := preload("res://core/util.gd")
const AnimLibC := preload("res://scripts/anim_library.gd")
const AnimActorC := preload("res://scripts/animated_actor.gd")
## Hawashtna: sprite-based isometric scene on a 1.0 grid.
## Art = transparent 2D PNGs drawn as billboard Sprite3D, depth-sorted by the depth buffer.

const MAP_W := 20
const MAP_H := 20
const CELL := 1.0
const PEN_ART_OFFSET := 1.28   # تصحيح مكان رسم الحظيرة بعد رفع أنكورها لـ0.95
var NO_LIP := OS.get_environment("HAW_LIP") == ""   # الشريط القديم كان سبب البقعة الداكنة
var NO_BASE := OS.get_environment("HAW_NOBASE") != ""
var NO_SHPLANE := OS.get_environment("HAW_NOSH") != ""

# name: [texture, world width of whole image, anchor (fraction of image: footprint centre on the ground), footprint cells (x, z)]
const ART := {
	"house": ["res://art/s_house.png", 4.4, Vector2(0.50, 0.78), Vector2i(3, 2)],
	"wall": ["res://art/s_wall.png", 2.400, Vector2(0.5000, 0.7500), Vector2i(2, 2)],
	"raakooba": ["res://art/s_raakooba.png", 3.000, Vector2(0.5000, 0.7000), Vector2i(2, 2)],
	"mill": ["res://art/s_mill.png", 3.2, Vector2(0.50, 0.7304), Vector2i(2, 2)],
	"qashlaq": ["res://art/s_qashlaq.png", 2.281, Vector2(0.4993, 0.8600), Vector2i(2, 2)],
	"palm": ["res://art/s_palm.png", 3.090, Vector2(0.5000, 0.97), Vector2i(1, 1)],
	"acacia": ["res://art/acacia.png", 5.584, Vector2(0.5003, 0.96), Vector2i(2, 2)],
	"sidr": ["res://art/sidr.png", 4.234, Vector2(0.5004, 0.96), Vector2i(1, 1)],
	"eltayeb": ["res://art/customers/char_eltayeb.png", 0.580, Vector2(0.5000, 0.97), Vector2i(1, 1)],
	"abulqasim": ["res://art/customers/char_abulqasim.png", 0.666, Vector2(0.5000, 0.97), Vector2i(1, 1)],
	"pen": ["res://art/s_pen.png", 3.7, Vector2(0.50, 0.95), Vector2i(3, 3)],
	"well": ["res://art/s_well.png", 1.3, Vector2(0.50, 0.84), Vector2i(1, 1)],
	"boat": ["res://art/s_boat.png", 1.5, Vector2(0.50, 0.82), Vector2i(1, 1)],
	"char": ["res://art/s_char.png", 0.63, Vector2(0.50, 0.97), Vector2i(1, 1)],
	"char2": ["res://art/s_char2.png", 0.500, Vector2(0.5018, 0.96), Vector2i(1, 1)],
	"char3": ["res://art/s_char3.png", 0.59, Vector2(0.50, 0.96), Vector2i(1, 1)],
	"char4": ["res://art/s_char4.png", 0.573, Vector2(0.5016, 0.96), Vector2i(1, 1)],
	"chicken": ["res://art/s_chicken.png", 0.589, Vector2(0.5000, 0.93), Vector2i(1, 1)],
	"nest": ["res://art/s_nest.png", 0.82, Vector2(0.50, 0.66), Vector2i(1, 1)],
	"nest_full": ["res://art/s_nest_full.png", 0.82, Vector2(0.50, 0.66), Vector2i(1, 1)],
	"e_egg": ["res://art/s_egg.png", 0.24, Vector2(0.50, 0.96), Vector2i(1, 1)],
	"duck": ["res://art/s_duck.png", 0.373, Vector2(0.4993, 0.93), Vector2i(1, 1)],
	"goat": ["res://art/s_goat.png", 0.52, Vector2(0.50, 0.93), Vector2i(1, 1)],
	"ox": ["res://art/s_ox.png", 1.11, Vector2(0.50, 0.93), Vector2i(1, 1)],
	"camel": ["res://art/s_camel.png", 1.44, Vector2(0.50, 0.93), Vector2i(1, 1)],
	"zeer": ["res://art/s_zeer.png", 0.42, Vector2(0.50, 0.93), Vector2i(1, 1)],
	"tractor": ["res://art/s_tractor.png", 1.62, Vector2(0.50, 0.8), Vector2i(2, 2)],
	"saqiya": ["res://art/s_saqiya.png", 2.07, Vector2(0.50, 0.66), Vector2i(3, 3)],
	"stall": ["res://art/s_stall.png", 1.63, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"f_corn_1": ["res://art/s_f_corn_1.png", 2.83, Vector2(0.50, 0.483), Vector2i(2, 2)],
	"f_corn_2": ["res://art/s_f_corn_2.png", 2.83, Vector2(0.50, 0.537), Vector2i(2, 2)],
	"f_corn_3": ["res://art/s_f_corn_3.png", 2.922, Vector2(0.5000, 0.51), Vector2i(2, 2)],
	"f_field_empty": ["res://art/s_f_field_empty.png", 2.83, Vector2(0.50, 0.494), Vector2i(2, 2)],
	"f_field_watered": ["res://art/s_f_field_watered.png", 2.83, Vector2(0.50, 0.492), Vector2i(2, 2)],
	"f_cane_1": ["res://art/s_f_cane_1.png", 2.83, Vector2(0.50, 0.494), Vector2i(2, 2)],
	"f_cane_2": ["res://art/s_f_cane_2.png", 2.83, Vector2(0.50, 0.536), Vector2i(2, 2)],
	"f_cane_3": ["res://art/s_f_cane_3.png", 2.83, Vector2(0.50, 0.601), Vector2i(2, 2)],
	"f_molokhia_1": ["res://art/s_f_molokhia_1.png", 2.83, Vector2(0.50, 0.524), Vector2i(2, 2)],
	"f_molokhia_2": ["res://art/s_f_molokhia_2.png", 2.83, Vector2(0.50, 0.528), Vector2i(2, 2)],
	"f_molokhia_3": ["res://art/s_f_molokhia_3.png", 2.83, Vector2(0.50, 0.544), Vector2i(2, 2)],
	"f_okra_1": ["res://art/s_f_okra_1.png", 2.83, Vector2(0.50, 0.494), Vector2i(2, 2)],
	"f_okra_2": ["res://art/s_f_okra_2.png", 2.83, Vector2(0.50, 0.538), Vector2i(2, 2)],
	"f_okra_3": ["res://art/s_f_okra_3.png", 2.83, Vector2(0.50, 0.550), Vector2i(2, 2)],
	"f_peanut_1": ["res://art/s_f_peanut_1.png", 2.968, Vector2(0.5006, 0.48), Vector2i(2, 2)],
	"f_peanut_2": ["res://art/s_f_peanut_2.png", 2.83, Vector2(0.50, 0.503), Vector2i(2, 2)],
	"f_peanut_3": ["res://art/s_f_peanut_3.png", 2.83, Vector2(0.50, 0.522), Vector2i(2, 2)],
		"e_wallz_body": ["res://art/wall_body_z.png", 2.40, Vector2(0.50, 0.75), Vector2i(1, 1)],
	"e_wallz_end": ["res://art/wall_end_z.png", 2.40, Vector2(0.50, 0.75), Vector2i(1, 1)],
	"e_wallz_corner": ["res://art/wall_corner_z.png", 2.40, Vector2(0.50, 0.75), Vector2i(1, 1)],
	"e_wallz_gate": ["res://art/wall_gate_z.png", 2.40, Vector2(0.50, 0.75), Vector2i(1, 1)],
"e_bridge": ["res://art/s_e_bridge.png", 1.768, Vector2(0.50, 0.615), Vector2i(1, 1)],
	"e_fence_corner": ["res://art/s_e_fence_corner.png", 2.4, Vector2(0.518, 0.686), Vector2i(1, 1)],
	"e_fence_gate": ["res://art/s_e_fence_gate.png", 2.4, Vector2(0.718, 0.686), Vector2i(1, 1)],
	"e_fence_u": ["res://art/s_e_fence_u.png", 2.4, Vector2(0.718, 0.686), Vector2i(1, 1)],
	"e_fence_v": ["res://art/s_e_fence_v.png", 2.4, Vector2(0.318, 0.686), Vector2i(1, 1)],
	"e_wall_corner": ["res://art/s_e_wall_corner.png", 2.4, Vector2(0.518, 0.686), Vector2i(1, 1)],
	"e_wall_gate": ["res://art/s_e_wall_gate.png", 2.4, Vector2(0.718, 0.686), Vector2i(1, 1)],
	"e_wall_u": ["res://art/s_e_wall_u.png", 2.4, Vector2(0.718, 0.686), Vector2i(1, 1)],
	"e_wall_v": ["res://art/s_e_wall_v.png", 2.4, Vector2(0.318, 0.686), Vector2i(1, 1)],
	"cane1": ["res://art/s_cane1.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"cane2": ["res://art/s_cane2.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"cane3": ["res://art/s_cane3.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"corn": ["res://art/s_corn.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"corn1": ["res://art/s_corn1.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"corn2": ["res://art/s_corn2.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"molokhia1": ["res://art/s_molokhia1.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"molokhia2": ["res://art/s_molokhia2.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"molokhia3": ["res://art/s_molokhia3.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"okra1": ["res://art/s_okra1.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"okra2": ["res://art/s_okra2.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"okra3": ["res://art/s_okra3.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"peanut1": ["res://art/s_peanut1.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"peanut2": ["res://art/s_peanut2.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
	"peanut3": ["res://art/s_peanut3.png", 2.86, Vector2(0.50, 0.72), Vector2i(2, 2)],
}
const BUILD_MIN_X := 5
const FOAM_X := 4.45
const CANAL_X := 6
var canal_set := {}
func is_canal(c: Vector2i) -> bool:
	return canal_set.has(c) or blocked.has(c)

var assets := []        # {node, name, origin: Vector2i, size: Vector2i, img: Image, ww, wh, anchor}
var selected = null
var walkers_mgr
var iso_camera
var cursor
var hud
var ui_root: CanvasLayer = null
var ui_svp_ref: SubViewport = null

func _ready() -> void:
	_setup_environment()
	_build_ground()
	_build_ground_mottle()
	_build_ground_glow()
	iso_camera = preload("res://scripts/iso_camera.gd").new()
	iso_camera.map_size = Vector2(MAP_W, MAP_H) * CELL
	add_child(iso_camera)
	cursor = preload("res://scripts/grid_cursor.gd").new()
	cursor.main = self
	add_child(cursor)
	var post := CanvasLayer.new()
	post.layer = 0
	var cr := ColorRect.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm_ := ShaderMaterial.new()
	pm_.shader = load("res://post.gdshader")
	cr.material = pm_
	post.add_child(cr)
	add_child(post)
	# الواجهة بتترسم جوه SubViewport ويتعاد رسمها بس لما حاجة تتغير
	# (كل حرف عربي = draw call لوحده، فكده الواجهة بتكلف draw call واحد في الفريم)
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(1280, 576)
	ui_svp.transparent_bg = true
	ui_svp.disable_3d = true
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ui_svc := SubViewportContainer.new()
	ui_svc.stretch = true
	ui_svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_svc.add_child(ui_svp)
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 2
	ui_layer.add_child(ui_svc)
	add_child(ui_layer)
	ui_root = ui_layer
	ui_svp_ref = ui_svp
	hud = preload("res://scripts/hud.gd").new()
	hud.iso_camera = iso_camera
	hud.main_ref = self
	hud.svp = ui_svp
	ui_svp.add_child(hud)
	iso_camera.ignore_rect_provider = Callable(hud, "get_button_rect")
	iso_camera.ui_hit_provider = Callable(hud, "ui_hit")
	iso_camera.tapped.connect(on_tap)
	hud.on_buy(_on_buy)
	_connect_world()
	World.shore_check = func(c: Vector2i) -> bool:
		var t: String = String(terrain.get(c, ""))
		return t.begins_with("sand") or t in WATER_TILES
	World.unlocked_changed.connect(func(): refit_fence())
	GameState.new_game()
	Orders.new_game()
	Farm.new_game()
	Quests.new_game()
	if OS.get_environment("HAW_FRESH") == "" and SaveSystem.load_game():
		_sync_terrain()
		_build_views()
		refit_fence()
		rebuild_net()
	else:
		_populate()
	walkers_mgr = preload("res://scripts/walker_manager.gd").new()
	add_child(walkers_mgr)
	walkers_mgr.respawn()
	_review_view()
	if "--shadowcheck" in OS.get_cmdline_user_args():
		var sh = preload("res://scripts/shadowcheck.gd").new()
		sh.main = self
		add_child(sh)
	elif "--closeups" in OS.get_cmdline_user_args():
		var cu = preload("res://scripts/closeups.gd").new()
		cu.main = self
		add_child(cu)
	elif "--shot" in OS.get_cmdline_user_args():
		var sg = preload("res://scripts/shot.gd").new()
		sg.main = self
		add_child(sg)
	elif "--probe" in OS.get_cmdline_user_args():
		var pr = preload("res://scripts/freeprobe.gd").new()
		pr.main = self
		add_child(pr)
	elif "--watertest" in OS.get_cmdline_user_args():
		var wt = preload("res://scripts/watertest.gd").new()
		wt.main = self
		add_child(wt)
	elif "--milltest" in OS.get_cmdline_user_args():
		var mt = preload("res://scripts/milltest.gd").new()
		mt.main = self
		add_child(mt)
	elif "--hubt" in OS.get_cmdline_user_args():
		var hth = preload("res://scripts/hubt.gd").new()
		hth.main = self
		add_child(hth)
	elif "--toucht" in OS.get_cmdline_user_args():
		var tth = preload("res://scripts/toucht.gd").new()
		tth.main = self
		add_child(tth)
	elif "--wideshot" in OS.get_cmdline_user_args():
		var ws = preload("res://scripts/wideshot.gd").new()
		ws.main = self
		add_child(ws)
	elif "--selltest" in OS.get_cmdline_user_args():
		var st = preload("res://scripts/selltest.gd").new()
		st.main = self
		add_child(st)
	elif "--uitest3" in OS.get_cmdline_user_args():
		var u3 = preload("res://scripts/uitest3.gd").new()
		u3.main = self
		add_child(u3)
	elif "--uitest2" in OS.get_cmdline_user_args():
		var u2 = preload("res://scripts/uitest2.gd").new()
		u2.main = self
		add_child(u2)
	elif "--taptest" in OS.get_cmdline_user_args():
		var tt = preload("res://scripts/taptest.gd").new()
		tt.main = self
		add_child(tt)
	elif "--perf2" in OS.get_cmdline_user_args():
		var p2 = preload("res://scripts/perf2.gd").new()
		p2.main = self
		add_child(p2)
	elif "--nestshot" in OS.get_cmdline_user_args():
		var ns = preload("res://scripts/nestshot.gd").new()
		ns.main = self
		add_child(ns)
	elif "--nestpick" in OS.get_cmdline_user_args():
		var np = preload("res://scripts/nestpick.gd").new()
		np.main = self
		add_child(np)
	elif "--nestdemo" in OS.get_cmdline_user_args():
		var nd = preload("res://scripts/nestdemo.gd").new()
		nd.main = self
		add_child(nd)
	elif "--perfdemo" in OS.get_cmdline_user_args():
		var pf = preload("res://scripts/perfdemo.gd").new()
		pf.main = self
		add_child(pf)
	elif "--chickdemo" in OS.get_cmdline_user_args():
		var cd = preload("res://scripts/chickdemo.gd").new()
		cd.main = self
		add_child(cd)
	elif "--walkdemo" in OS.get_cmdline_user_args():
		var wd = preload("res://scripts/walkdemo.gd").new()
		wd.main = self
		add_child(wd)
	elif "--p3demo" in OS.get_cmdline_user_args():
		var p3 = preload("res://scripts/p3demo.gd").new()
		p3.main = self
		add_child(p3)
	elif "--uitest" in OS.get_cmdline_user_args():
		var ut = preload("res://scripts/uitest.gd").new()
		ut.main = self
		add_child(ut)
	elif "--p2demo" in OS.get_cmdline_user_args():
		var p2 = preload("res://scripts/p2demo.gd").new()
		p2.main = self
		add_child(p2)
	elif "--s4demo" in OS.get_cmdline_user_args() or "--s4save" in OS.get_cmdline_user_args():
		var s4 = preload("res://scripts/s4demo.gd").new()
		s4.main = self
		add_child(s4)
	elif "--shopdemo" in OS.get_cmdline_user_args():
		var sd = preload("res://scripts/shop_demo.gd").new()
		sd.main = self
		add_child(sd)
	elif "--farmdemo" in OS.get_cmdline_user_args():
		var fd = preload("res://scripts/farm_demo.gd").new()
		fd.main = self
		add_child(fd)
	elif "--demo" in OS.get_cmdline_user_args():
		var d = preload("res://scripts/demo.gd").new()
		d.main = self
		add_child(d)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and hud != null and hud.orders_panel != null and hud.orders_panel.visible:
		hud.orders_panel.close_panel()
		hud.caption.visible = true

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#6A4A62")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _tile_mesh(cells: Array, flip := false) -> ArrayMesh:
	# Each cell = one ground quad; UVs map the 2:1 diamond tile art exactly onto the cell.
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for c in cells:
		var o: Vector2i = c
		var base := verts.size()
		for k in [[0, 0], [1, 0], [1, 1], [0, 1]]:
			var s_: float = k[0]
			var t_: float = k[1]
			verts.append(Vector3((o.x + s_) * CELL, 0, (o.y + t_) * CELL))
			var ss := 1.0 - s_ if flip else s_
			var tt := 1.0 - t_ if flip else t_
			uvs.append(Vector2(0.5 + (ss - tt) * 0.5, (ss + tt) * 0.5))
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _tile_layer(tex_path: String, cells: Array, y: float, flip := false, tint := Color(1, 1, 1)) -> void:
	if cells.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _tile_mesh(cells, flip)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load(tex_path)
	m.albedo_color = tint
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = -100
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR if tex_path.contains("water") else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.texture_repeat = false
	mi.material_override = m
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

const MAP_BG := "res://art/map_bg.png"
var painted := false
var blocked := {}

func _load_blocked() -> void:
	var f := FileAccess.open("res://data/blocked_cells.json", FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		for c in d.get("cells", []):
			blocked[Vector2i(int(c[0]), int(c[1]))] = true

func _build_painted_ground() -> void:
	# one big painted isometric map over the whole grid (2:1 diamond image = whole map)
	var tex: Texture2D = load(MAP_BG)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	for q in [[0, 0], [1, 0], [1, 1], [0, 1]]:
		verts.append(Vector3(q[0] * MAP_W * CELL, 0, q[1] * MAP_H * CELL))
		var uvq := Vector2(0.5 + (q[0] - q[1]) * 0.5, (q[0] + q[1]) * 0.5)
		uvs.append(Vector2(0.5, 0.5) + (uvq - Vector2(0.5, 0.5)) * 1.0)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = -100
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ---- Terrain: data-driven tile grid (no painted map) ----
const TILE_DIR := "res://art/tiles/t_"
var terrain := {}   # Vector2i -> tile name (sand, grasslush, grassdry, dirt, plowed, water, wateredge, stone)
const WATER_TILES := ["water", "wateredge", "water_b", "water_c", "wateredge_b", "wateredge_c"]
var net_nodes := []
const DIRS := [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]
const BASES := {"end": [0], "u": [0, 2], "v": [1, 3], "corner": [0, 1], "t": [0, 2, 3]}

func _conn(kind: String, c: Vector2i) -> bool:
	if kind == "road":
		if c.x < 0 or c.y < 0 or c.x >= MAP_W or c.y >= MAP_H:
			return true
		return World.net.road.has(c) or World.net.bridge.has(c)
	if c.y >= MAP_H - 3 and c.y <= MAP_H:
		return true   # canal flows into the river
	return World.net.canal.has(c)

func _pick_piece(kind: String, c: Vector2i) -> Variant:
	var m := []
	for i in 4:
		if _conn(kind, c + DIRS[i]):
			m.append(i)
	if m.size() == 0 or m.size() == 4:
		return null
	for pn in BASES:
		var b: Array = BASES[pn]
		if b.size() != m.size():
			continue
		for k in 4:
			var r := []
			for i in b:
				r.append((i + k) % 4)
			r.sort()
			if r == m:
				return [pn, k]
	return null

func _piece_mesh(cells: Array, k: int, sc := 1.0) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for c in cells:
		var base := verts.size()
		for q in [[0, 0], [1, 0], [1, 1], [0, 1]]:
			verts.append(Vector3((c.x + 0.5 + (q[0] - 0.5) * sc) * CELL, 0, (c.y + 0.5 + (q[1] - 0.5) * sc) * CELL))
			var a: float = q[0] - 0.5
			var b: float = q[1] - 0.5
			for _i in k:
				var na := b
				b = -a
				a = na
			var qs: float = a + 0.5
			var qt: float = b + 0.5
			uvs.append(Vector2(0.5 + (qs - qt) * 0.5, (qs + qt) * 0.5))
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _net_layer(tex: String, cells: Array, k: int, y: float, sc := 1.0) -> void:
	if cells.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _piece_mesh(cells, k, sc)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load(tex)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = -50
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.material_override = m
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	net_nodes.append(mi)

func rebuild_net() -> void:
	for n in net_nodes:
		n.queue_free()
	net_nodes.clear()
	var groups := {}
	var plain := {"road": [], "canal": []}
	for kind in ["road", "canal"]:
		var cs: Dictionary = World.net.road if kind == "road" else World.net.canal
		for c in cs:
			if World.net.bridge.has(c):
				continue
			var pk: Variant = _pick_piece(kind, c)
			if pk == null:
				plain[kind].append(c)
			else:
				var key := "%s_%s|%d" % [kind, pk[0], pk[1]]
				if not groups.has(key):
					groups[key] = []
				groups[key].append(c)
	# canal below road below bridge
	for key in groups:
		var parts: PackedStringArray = key.split("|")
		var y := 0.001 if parts[0].begins_with("canal") else 0.0015
		_net_layer("res://art/tiles/p_%s.png" % parts[0], groups[key], int(parts[1]), y, 1.7 if parts[0].begins_with("road") else 1.6)
	_tile_layer("res://art/tiles/p_road_soft.png", plain["road"], 0.0015)
	_tile_layer(TILE_DIR + "water.png", plain["canal"], 0.001)
	for c in World.net.bridge:
		var bs := Sprite3D.new()
		bs.texture = load("res://art/s_e_bridge.png")
		bs.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bs.shaded = false
		bs.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		bs.pixel_size = 1.768 / 960.0
		bs.offset = Vector2(0, (0.615 - 0.5) * 624.0)
		bs.position = Vector3(c.x + 0.5, 0.0, c.y + 0.5)
		add_child(bs)
		net_nodes.append(bs)
	_recompute_blocked()

func remove_net_cell(c: Vector2i) -> bool:
	var hit := false
	if World.net.bridge.has(c):
		World.net.bridge.erase(c)
		hit = true
	elif World.net.road.has(c):
		World.net.road.erase(c)
		hit = true
	elif World.net.canal.has(c):
		World.net.canal.erase(c)
		hit = true
	if hit:
		rebuild_net()
	return hit

func _gen_terrain() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var nz := FastNoiseLite.new()
	nz.seed = 11
	nz.frequency = 0.09
	var nv := FastNoiseLite.new()
	nv.seed = 5
	nv.frequency = 0.16
	for x in MAP_W:
		var sh := _shore_z(x)
		for z in MAP_H:
			var nvv := nv.get_noise_2d(x, z)
			var vr: String = "" if nvv < 0.15 else ("_b" if nvv < 0.45 else "_c")
			var t := "grasslush" + vr
			if z > sh:
				t = "water" + vr
			elif z == sh:
				t = "wateredge" + vr
			elif z >= sh - 2:
				t = "sand" + vr
			terrain[Vector2i(x, z)] = t
	_seed_net()
	_recompute_blocked()

func _seed_net() -> void:
	# الطرق والترعة جزء من World.net (بيتحفظوا)
	World.net.road.clear()
	World.net.canal.clear()
	World.net.bridge.clear()
	for z in range(0, 17):
		World.net.road[Vector2i(9, z)] = true
	for x in MAP_W:
		World.net.road[Vector2i(x, 10)] = true
	for z in range(7, 17):
		World.net.canal[Vector2i(13, z)] = true
	World.net.bridge[Vector2i(13, 10)] = true

func _recompute_blocked() -> void:
	# blocked = computed from terrain (water) -- objects add their own footprints in footprint_valid()
	blocked.clear()
	for c in terrain:
		if terrain[c] in WATER_TILES:
			blocked[c] = true
	for c in World.net.canal:
		blocked[c] = true
	_sync_terrain()

func _build_ground() -> void:
	_gen_terrain()
	var by := {}
	for c in terrain:
		var t: String = terrain[c]
		if t.begins_with("water"):
			continue   # الماء بقى شيدر واحد بدل بلاطات
		if not by.has(t):
			by[t] = []
		by[t].append(c)
	# هامش أرضية حوالين الخريطة بنفس البلاطات بالظبط (مفيش حد أو اختلاف لون)
	var M := 26
	for x in range(-M, MAP_W + M):
		for z in range(-M, MAP_H + M):
			if x >= 0 and z >= 0 and x < MAP_W and z < MAP_H:
				continue
			var vr2: String = "" if (x * 7 + z * 13) % 5 < 3 else ("_b" if (x + z) % 2 == 0 else "_c")
			var sh3 := _shore_z(x)
			var t2 := "grasslush" + vr2
			if z > sh3:
				continue
			elif z == sh3:
				t2 = "wateredge" + vr2
			elif z >= sh3 - 2:
				t2 = "sand" + vr2
			if not by.has(t2):
				by[t2] = []
			by[t2].append(Vector2i(x, z))
	for t in by:
		var gtint := Color(1, 1, 1)
		if t.begins_with("grass"):
			gtint = Color(1.04, 0.99, 0.80)   # زيتوني دافي زي المرجع
		elif t.begins_with("sand"):
			gtint = Color(1.03, 0.99, 0.88)
		_tile_layer(TILE_DIR + t + ".png", by[t], 0.0, false, gtint)
	var wm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	wm.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load(TILE_DIR + "water.png")
	wm.material_override = m
	wm.position = Vector3(10, -0.05, 40)
	wm.visible = false
	add_child(wm)
	_build_far_ground()
	_build_water()
	_build_dry_overlay()
	rebuild_net()

func _build_apron() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 160)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://art/tiles/t_grasslush.png")
	m.albedo_color = Color(0.93, 0.94, 0.88)
	m.uv1_scale = Vector3(11, 11, 1)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mi.material_override = m
	mi.position = Vector3(MAP_W * CELL * 0.5, -0.03, MAP_H * CELL * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_shore_foam() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(MAP_W * CELL + 6.0, 1.6)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://art/tiles/t_shore_foam.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.material_override = m
	mi.position = Vector3(MAP_W * CELL * 0.5, 0.03, 17.05 * CELL)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

var _shore_noise: FastNoiseLite = null
func _shore_z(x: int) -> int:
	# خط الشاطئ متعرّج شوية بدل ما يبقى مستقيم
	if _shore_noise == null:
		_shore_noise = FastNoiseLite.new()
		_shore_noise.seed = 41
		_shore_noise.frequency = 0.075
	var n := _shore_noise.get_noise_1d(float(x) * 1.1)
	return clampi(17 + int(round(n * 2.6)), 15, 19)

func _ribbon_arrays(zoff: float, wid: float, y: float, uoff: float) -> Array:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var M := 26
	for x in range(-M, MAP_W + M):
		var z0 := float(_shore_z(x)) + zoff
		var z1 := float(_shore_z(x + 1)) + zoff
		var base := verts.size()
		verts.append(Vector3(x, y, z0 - wid * 0.5))
		verts.append(Vector3(x + 1, y, z1 - wid * 0.5))
		verts.append(Vector3(x + 1, y, z1 + wid * 0.5))
		verts.append(Vector3(x, y, z0 + wid * 0.5))
		var u0 := (x + M) * 0.30 + uoff
		var u1 := u0 + 0.30
		uvs.append(Vector2(u0, 0.0))
		uvs.append(Vector2(u1, 0.0))
		uvs.append(Vector2(u1, 1.0))
		uvs.append(Vector2(u0, 1.0))
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	return arr

func _ribbon(tex_path: String, zoff: float, wid: float, y: float, prio: int, uoff: float) -> void:
	var arr := _ribbon_arrays(zoff, wid, y, uoff)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = load(tex_path)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = prio
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.texture_repeat = true
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_shoreline() -> void:
	# شريط رمل مبلول أغمق تحت الخط + شريط فوم فوقه، الاتنين متولّدين من خط الماء نفسه
	_ribbon("res://art/tiles/wetsand_ribbon.png", -0.34, 0.70, 0.035, -45, 0.0)
	_ribbon("res://art/tiles/foam_ribbon.png", 0.03, 0.38, 0.045, -44, 0.37)

const WATER_AREA_MIN := -26.0
const WATER_AREA_SIZE := 72.0

func _water_mask() -> ImageTexture:
	# قناع من بيانات الخريطة: قيمة 0.5 عند خط الماء، أعلى في الماء وأقل على الأرض
	var M := 26
	var n := MAP_W + M * 2
	var px_per_cell := 4
	var small := Image.create(n * px_per_cell, n * px_per_cell, false, Image.FORMAT_L8)
	for j in n * px_per_cell:
		var wz := float(j) / px_per_cell - M
		for i in n * px_per_cell:
			var wx := float(i) / px_per_cell - M
			var d := wz - float(_shore_z(int(floor(wx))))
			var v := clampf(0.5 + d * 0.30, 0.0, 1.0)
			small.set_pixel(i, j, Color(v, v, v, 1.0))
	var big := small.duplicate()
	big.resize(n * 16, n * 16, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(big)

func _build_water() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(WATER_AREA_SIZE, WATER_AREA_SIZE)
	mi.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mat.set_shader_parameter("mask_tex", _water_mask())
	mat.set_shader_parameter("area_min", WATER_AREA_MIN)
	mat.set_shader_parameter("area_size", WATER_AREA_SIZE)
	mat.render_priority = -95
	mi.material_override = mat
	mi.position = Vector3(WATER_AREA_MIN + WATER_AREA_SIZE * 0.5, 0.02, WATER_AREA_MIN + WATER_AREA_SIZE * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_far_ground() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://art/tiles/t_grasslush.png")
	m.uv1_scale = Vector3(30, 30, 1)
	m.albedo_color = Color(0.96, 0.94, 0.80)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mi.material_override = m
	mi.position = Vector3(MAP_W * CELL * 0.5, -0.06, MAP_H * CELL * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_dry_overlay() -> void:
	return   # اتقفل: بقع بنية بحدود باينة (t_dry_overlay)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(MAP_W * CELL, 16.6 * CELL)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://art/tiles/t_dry_overlay.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = Vector3(MAP_W * CELL * 0.5, 0.008, 16.6 * CELL * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_river() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	mi.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://water.gdshader")
	mi.material_override = sm
	mi.position = Vector3(10, 0.02, 10)
	add_child(mi)

func _build_border() -> void:
	var w := 0.3
	var h := 0.25
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#A8794A")
	var parts := [
		[Vector3(MAP_W + 2 * w, h, w), Vector3(MAP_W * 0.5, h * 0.5, -w * 0.5)],
		[Vector3(MAP_W + 2 * w, h, w), Vector3(MAP_W * 0.5, h * 0.5, MAP_H + w * 0.5)],
		[Vector3(w, h, MAP_H), Vector3(-w * 0.5, h * 0.5, MAP_H * 0.5)],
		[Vector3(w, h, MAP_H), Vector3(MAP_W + w * 0.5, h * 0.5, MAP_H * 0.5)],
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[0]
		mi.mesh = bm
		mi.material_override = m
		mi.position = p[1]
		add_child(mi)

func footprint_center(origin: Vector2i, size: Vector2i) -> Vector3:
	return Vector3((origin.x + size.x * 0.5) * CELL, 0.0, (origin.y + size.y * 0.5) * CELL)

var _sh_mat: StandardMaterial3D
func _shadow_mat() -> StandardMaterial3D:
	if _sh_mat == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.30))
		g.set_color(1, Color(0, 0, 0, 0.0))
		g.set_offset(0, 0.22)
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_sh_mat = StandardMaterial3D.new()
		_sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sh_mat.albedo_texture = gt
		_sh_mat.render_priority = -1
	return _sh_mat

const SKIRT := []   # اتشال: كان بيسيب مستطيل بحدود حادة تحت كل جسم

var skirt_tex: Texture2D = null
func _ensure_skirt() -> Texture2D:
	if skirt_tex == null:
		skirt_tex = load("res://art/tiles/skirt_dirt.png")
	return skirt_tex

var shadow_tex: Texture2D = null
func _ensure_shadow() -> Texture2D:
	if shadow_tex == null:
		shadow_tex = load("res://art/tiles/shadow_soft.png")
	return shadow_tex

var _shadow_xf: Array = []
var _shadow_mm: MultiMeshInstance3D = null

func _add_contact_shadow(center: Vector3, ww: float, wmul := 1.08) -> void:
	# ظل تلامس ناعم تحت الأصل: العرض من عرض الأصل نفسه (مش مقاس ثابت)،
	# والاتجاه ناحية تحت-شمال على الشاشة (النور من فوق يمين) = (-x, +z) في العالم.
	if OS.get_environment("HAW_NOSHM") != "":
		return
	var sw: float = maxf(0.75, ww * wmul)
	var sd: float = maxf(0.42, sw * 0.56)
	var sh := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(sw, sd)
	sh.mesh = pl
	sh.material_override = _shadow_mat()
	sh.rotation_degrees.y = 45.0          # محور الظل الطويل على خط النور
	var k: float = sw * 0.17
	sh.position = Vector3(center.x - k * 0.707, 0.02, center.z + k * 0.707)
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sh)

func _add_shadow_xf(xf: Transform3D) -> void:
	_shadow_xf.append(xf)
	_flush_shadows()

func _flush_shadows() -> void:
	if OS.get_environment("HAW_NOSHM") != "":
		return
	if _shadow_mm == null:
		_shadow_mm = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.0, 1.0)
		mm.mesh = pm
		_shadow_mm.multimesh = mm
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_texture = _ensure_shadow()
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		sm.render_priority = -60
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sm.albedo_color = Color(1, 1, 1, 2.3)   # تقوية الظل من غير ما نلمس صورة shadow_soft   # تقوية الظل من غير ما نلمس صورة shadow_soft
		_shadow_mm.material_override = sm
		_shadow_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shadow_mm.custom_aabb = AABB(Vector3(-100, -5, -100), Vector3(200, 10, 200))
		add_child(_shadow_mm)
	var m2: MultiMesh = _shadow_mm.multimesh
	m2.instance_count = _shadow_xf.size()

	for i in _shadow_xf.size():
		m2.set_instance_transform(i, _shadow_xf[i])

var lip_tex: Texture2D = null
func _ensure_lip() -> Texture2D:
	if lip_tex == null:
		lip_tex = load("res://art/tiles/s_field_lip.png")
	return lip_tex

const SHADOW_NAMES := ["house", "palm", "acacia", "sidr", "qashlaq"]

func _want_shadow(nm: String) -> bool:
	# ظل التلامس للأجسام الكبيرة بس: البيت، النخل، الشجر، الكوخ، والحيوانات.
	# قطع السور/الحيطة المتكررة (e_*) ملهاش ظل: ظلالها كانت بتتجمع شرايط سودا تحت السور.
	if SHADOW_NAMES.has(nm):
		return true
	return String(ItemDB.def(nm).get("category", "")) == "animal"

func _no_contact_shadow(nm: String, origin: Vector2i) -> bool:
	# أرضية الحظيرة لازم تفضل ترابي نضيف: مفيش ظل تلامس للحظيرة نفسها
	# ولا لأي أصل واقف جوه خلاياها (ظل الحيوان كان بيترسم فوق الأرضية).
	for o in World.objects.values():
		if o.type != "pen":
			continue
		for c in o.cells():
			if c == origin:
				return true
	return false

func _in_any_pen(c: Vector2i) -> bool:
	for o in World.objects.values():
		if o.type != "pen":
			continue
		for cc in o.cells():
			if cc == c:
				return true
	return false

var _pen_ring: ImageTexture = null
func _pen_ring_tex() -> ImageTexture:
	# ظل الحظيرة: حلقة — فاضية في النص (فوق الأرضية الترابي) وغامقة حوالين
	# الحظيرة على العشب من برّه.
	if _pen_ring == null:
		var n := 192
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var u := (float(x) + 0.5) / float(n) * 2.0 - 1.0
				var v := (float(y) + 0.5) / float(n) * 2.0 - 1.0
				var dd := sqrt(u * u + v * v)
				var aa := 0.0
				if dd > 0.5 and dd < 1.0:
					aa = sin((dd - 0.5) / 0.5 * PI) * 0.30
				img.set_pixel(x, y, Color(0, 0, 0, aa))
		_pen_ring = ImageTexture.create_from_image(img)
	return _pen_ring

func _add_pen_ring_shadow(center: Vector3, ww: float) -> void:
	var sz: float = maxf(4.0, ww * 1.7)
	var sh := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(sz, sz)
	sh.mesh = pl
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _pen_ring_tex()
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = -1
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sh.material_override = m
	sh.position = Vector3(center.x, 0.012, center.z)
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sh)

func _free_grass_near(from: Vector2i) -> Vector2i:
	for r in range(1, 9):
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var c := from + Vector2i(dx, dz)
				if not World.in_bounds(c):
					continue
				if World.object_at(c) != null:
					continue
				if _in_any_pen(c):
					continue
				if World.terrain_at(c) == World.T.WATER:
					continue
				return c
	return Vector2i(-1, -1)

func evict_animals_from_pens() -> void:
	# الحيوانات مبتقفش جوه خلايا حظيرة: تتنقل لأقرب خلية عشب برّه،
	# عشان محدش يشوف حيوان مختفي ورا سبرايت الحظيرة.
	for o in World.objects.values():
		if String(ItemDB.def(o.type).get("category", "")) != "animal":
			continue
		if not _in_any_pen(o.origin):
			continue
		var t := _free_grass_near(o.origin)
		if t.x < 0:
			continue
		World.move_object(o.id, t)
		var a = views.get(o.id, null)
		if a != null:
			if is_instance_valid(a.node):
				a.node.queue_free()
			if a.get("shadow", null) != null and is_instance_valid(a.shadow):
				a.shadow.queue_free()
			assets.erase(a)
			views.erase(o.id)
		_spawn_view(o)
		print("EVICT ", o.type, " -> ", t)

func _content_bottom(tex: Texture2D) -> float:
	# آخر صف فيه بكسل معتم، كنسبة من ارتفاع الصورة (0..1).
	var img: Image = tex.get_image()
	if img == null:
		return 1.0
	var w := img.get_width()
	var h := img.get_height()
	for y in range(h - 1, -1, -1):
		var x := 0
		while x < w:
			if img.get_pixel(x, y).a >= 0.03:
				return float(y + 1) / float(h)
			x += 2
	return 1.0

const CAM_UP_PER_UNIT := 0.708   # إزاحة رأسية على الشاشة لكل وحدة تحرّك على محور النظر

func add_asset(nm: String, origin: Vector2i, flip := false) -> Dictionary:
	var d: Array = ART[nm]
	var tex: Texture2D = load(d[0])
	var s := Sprite3D.new()
	s.texture = tex
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.double_sided = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD   # PREPASS كان بيرسم مستطيل معتم حوالين السبرايت
	s.alpha_scissor_threshold = 0.95
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var w: float = tex.get_width()
	var h: float = tex.get_height()
	s.pixel_size = d[1] / w
	var a: Vector2 = d[2]
	var size: Vector2i = d[3]
	# قاعدة كل أصل بتنزل على آخر بكسل معتم فيه، عشان الأرض متقصّهوش بخط أفقي.
	# الإزاحة على محور النظر بتحافظ على مكانه على الشاشة بالظبط (كاميرا orthographic).
	var koff := 0.0
	if nm == "pen":
		koff = PEN_ART_OFFSET
	elif not nm.begins_with("f_") and not nm.begins_with("e_") and not nm.begins_with("nest"):
		var bot := _content_bottom(tex)
		if bot > a.y:
			koff = (bot - a.y) * (float(d[1]) * h / w) / CAM_UP_PER_UNIT
			a = Vector2(a.x, bot)
	s.centered = true
	s.flip_h = flip
	s.offset = Vector2((0.5 - a.x) * w, (a.y - 0.5) * h)
	s.position = footprint_center(origin, size) + Vector3(koff, 0.0, koff)
	if nm.begins_with("f_"):
		# الحقل صورة ماسة مسطحة واقفة كـbillboard: نصها السفلي كان بيتقص تحت الأرض. نرسمه بدون اختبار عمق وقبل باقي الأجسام.
		s.no_depth_test = true
		s.render_priority = -20
	add_child(s)
	if nm == "pen":
		# الأنكور 0.95 = قاعدة الرسمة عند نقطة العقدة، فالرسمة كلها فوق الأرض
		# ومفيش قص. عشان قاعدة الرسمة تفضل على الرُكن الأمامي لخلية 3×3
		# (زي ما كانت بأنكور 0.66) بنزحزح العقدة ناحية الكاميرا بنفس مقدار
		# الإزاحة على الشاشة — الكاميرا orthographic، فالإزاحة دي بتصلّح
		# المكان والعمق مع بعض ومش بتغيّر حجم الرسمة.
		s.position += Vector3(PEN_ART_OFFSET, 0.0, PEN_ART_OFFSET)
	var shnode = null
	if nm == "pen":
		# ظل الحظيرة حلقة حوالينها من برّه، مش فوق أرضيتها
		var pc := footprint_center(origin, size) + Vector3(PEN_ART_OFFSET, 0.0, PEN_ART_OFFSET)
		_add_pen_ring_shadow(pc, float(d[1]))
	elif _want_shadow(nm) and not _no_contact_shadow(nm, origin):
		# ظل تلامس: بلان جراديانت لكل أصل، ابن السبرايت نفسه (ده اللي كان بيترسم فعلاً
		# في البيلد القديم؛ الـMultiMesh كان بيطلع غير مرئي).
		# المقاس من عرض الأصل نفسه، والاتجاه ناحية تحت-شمال (النور من فوق يمين).
		var r: float = maxf(0.30, float(d[1]) * 0.62)
		var sh := MeshInstance3D.new()
		var pl := PlaneMesh.new()
		pl.size = Vector2(r * 2.0, r * 2.0)
		sh.mesh = pl
		sh.material_override = _shadow_mat()
		var sc0 := footprint_center(origin, size)
		sh.position = Vector3(sc0.x + r * 0.45, 0.012, sc0.z + r * 0.32)
		sh.scale = Vector3(1.5, 1.0, 0.62)
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sh)
		shnode = sh
	if SKIRT.has(nm):
		# تنورة تراب غير منتظمة تحت المبنى عشان ميبقاش طاير على النجيل
		var sk := MeshInstance3D.new()
		var spm2 := PlaneMesh.new()
		var skc := footprint_center(origin, size)
		spm2.size = Vector2(float(size.x) * CELL * 1.16, float(size.y) * CELL * 1.16)
		sk.mesh = spm2
		var skm := StandardMaterial3D.new()
		skm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		skm.albedo_texture = _ensure_skirt()
		skm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		skm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		skm.render_priority = -55
		skm.cull_mode = BaseMaterial3D.CULL_DISABLED
		skm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sk.material_override = skm
		sk.position = Vector3(skc.x, 0.016, skc.z)
		sk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sk)

	var rec := {"node": s, "name": nm, "origin": origin, "size": size, "img": tex.get_image(), "ww": d[1], "wh": d[1] * h / w, "anchor": a, "shadow": shnode}
	assets.append(rec)
	return rec

# Edge pieces: fence/wall sit on the NE edge (axis "x": along +x at the cell's north z edge)
# or the NW edge (axis "z": along +z at the cell's west x edge) of a cell. Both on one cell = corner.
func add_edge_run(kind: String, c0: Vector2i, c1: Vector2i, axis: String, gate_at := -1) -> void:
	# run from c0 to c1 inclusive along `axis` ("x": cells vary in x; "z": cells vary in z)
	var n := (c1.x - c0.x) if axis == "x" else (c1.y - c0.y)
	for i in range(n + 1):
		var c := c0 + (Vector2i(i, 0) if axis == "x" else Vector2i(0, i))
		var key := "%s|%d|%d" % [kind, c.x, c.y]
		if not World.edges.has(key):
			World.edges[key] = {"x": false, "z": false, "gx": false, "gz": false}
		World.edges[key][axis] = true
		if gate_at == i:
			World.edges[key]["g" + axis] = true

var use_wall := false
var fence_kind: String:
	get: return GameState.fence_kind
	set(v): GameState.fence_kind = v

func _fence_cell(kind: String, c: Vector2i, axes: String, gate := false) -> void:
	add_edge_cell(kind, c, axes)
	if gate:
		World.edges["%s|%d|%d" % [kind, c.x, c.y]]["g" + axes] = true

func build_yard_walls(kind: String) -> void:
	# السور حوالين الأرض المفتوحة (بيتنقل مع كل توسعة): خلية واحدة برّه حدود الأرض
	var r := World.unlocked
	var x0 := r.position.x - 1
	var x1 := r.end.x + 1
	var z0 := r.position.y - 1
	var z1 := r.end.y + 1
	for x in range(x0 + 1, x1):
		_fence_cell(kind, Vector2i(x, z0), "x", x == 9)
		_fence_cell(kind, Vector2i(x, z1), "x", x == 9)
	for z in range(z0 + 1, z1):
		if z == 10:
			continue   # فتحة الطريق
		_fence_cell(kind, Vector2i(x0, z), "z")
		_fence_cell(kind, Vector2i(x1, z), "z")
	for c in [Vector2i(x0, z0), Vector2i(x1, z0), Vector2i(x0, z1), Vector2i(x1, z1)]:
		_fence_cell(kind, c, "xz")

func refit_fence() -> void:
	World.edges.clear()
	build_yard_walls(fence_kind)
	clear_edges()
	build_edges()

func add_edge_cell(kind: String, c: Vector2i, axes: String) -> void:
	var key := "%s|%d|%d" % [kind, c.x, c.y]
	if not World.edges.has(key):
		World.edges[key] = {"x": false, "z": false, "gx": false, "gz": false}
	for ch in axes:
		World.edges[key][ch] = true

func clear_edges() -> void:
	var keep := []
	for a in assets:
		if a.get("edge", false):
			if a.get("node") != null and is_instance_valid(a.node):
				a.node.queue_free()
		else:
			keep.append(a)
	assets = keep

func build_edges() -> void:
	for key in World.edges:
		var parts: PackedStringArray = key.split("|")
		var kind := parts[0]
		var c := Vector2i(int(parts[1]), int(parts[2]))
		var e: Dictionary = World.edges[key]
		var nm := ""
		var flip := false
		if e.gx or e.gz:
			continue   # بوابة = فتحة في السور، والمسندين هما آخر قطعتين على جنب الطريق
		if kind == "wallz":
			if e.x and e.z:
				nm = "e_wallz_corner"
			elif e.x:
				nm = "e_wallz_gate" if e.gx else "e_wallz_body"
				flip = true
			else:
				nm = "e_wallz_gate" if e.gz else "e_wallz_body"
		else:
			if e.x and e.z:
				nm = "e_%s_corner" % kind
			elif e.x:
				nm = "e_%s_%s" % [kind, "gate" if e.gx else "u"]
			else:
				nm = "e_%s_%s" % [kind, "gate" if e.gz else "v"]
		var a := add_asset(nm, c, flip)
		a["edge"] = true

func add_plot(origin: Vector2i, size: Vector2i) -> void:
	# ground-layer object (field): flat plowed tiles, own footprint, no sprite
	var cells := []
	for x in size.x:
		for y in size.y:
			cells.append(origin + Vector2i(x, y))
	var mi := MeshInstance3D.new()
	mi.mesh = _tile_mesh(cells, false)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load(TILE_DIR + "plowed.png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = -100
	mi.material_override = m
	mi.position.y = 0.002
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	assets.append({"node": mi, "name": "plot", "origin": origin, "size": size, "flat": true, "ww": 0.0, "wh": 0.0, "anchor": Vector2.ZERO, "img": null})

func _place_uv(nm: String, u: float, v: float) -> void:
	# painter coordinates (u, v) -> world: x = v, z = 20 - u ; asset centered on that point
	var size: Vector2i = ART[nm][3]
	var o := Vector2i(roundi(v - size.x * 0.5), roundi((MAP_H - u) - size.y * 0.5))
	add_asset(nm, o)

# ---- Crops: seed -> growing -> ripe, timer-driven ----
const CROP_STAGES := {
	"corn": ["f_field_empty", "f_corn_1", "f_corn_2", "f_corn_3"], "okra": ["f_field_empty", "f_okra_1", "f_okra_2", "f_okra_3"],
	"peanut": ["f_field_empty", "f_peanut_1", "f_peanut_2", "f_peanut_3"], "molokhia": ["f_field_empty", "f_molokhia_1", "f_molokhia_2", "f_molokhia_3"],
	"cane": ["f_field_empty", "f_cane_1", "f_cane_2", "f_cane_3"]}
var GROW_SCALE := 0.033   # review speed: 1.0 = real durations from crops.json
var GROW_SEC := 3.0   # seconds per stage (demo speed; real game value comes from design data)
var crops := []
var _acc := 0.0
var views := {}   # World object id -> asset record


func _apply_tex(a: Dictionary, nm: String) -> void:
	var d: Array = ART[nm]
	var tex: Texture2D = load(d[0])
	var s: Sprite3D = a.node
	s.texture = tex
	var w: float = tex.get_width()
	var h: float = tex.get_height()
	s.pixel_size = d[1] / w
	var an: Vector2 = d[2]
	s.offset = Vector2((0.5 - an.x) * w, (an.y - 0.5) * h)
	a.img = tex.get_image()
	a.name = nm
	a.ww = d[1]
	a.wh = d[1] * h / w
	a.anchor = an

func _input(ev: InputEvent) -> void:
	if ui_svp_ref == null:
		return
	if ev is InputEventScreenTouch:
		var m := InputEventMouseButton.new()
		m.position = ev.position
		m.global_position = ev.position
		m.button_index = MOUSE_BUTTON_LEFT
		m.pressed = ev.pressed
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if ev.pressed else 0
		ui_svp_ref.push_input(m)
	elif ev is InputEventScreenDrag:
		var mm := InputEventMouseMotion.new()
		mm.position = ev.position
		mm.global_position = ev.position
		mm.relative = ev.relative
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		ui_svp_ref.push_input(mm)
	elif ev is InputEventMouseButton or ev is InputEventMouseMotion:
		ui_svp_ref.push_input(ev)

const LAYERS := [
	["buildings", "المباني"], ["fields", "الحقول"], ["animals", "الحيوانات"], ["trees", "الأشجار"],
	["decor", "الزينة"], ["fences", "الأسوار"], ["people", "الناس"]]
var layers_hidden := {}

func layer_of(a: Dictionary) -> String:
	if a.get("edge", false):
		return "fences"
	var nm: String = String(a.get("name", ""))
	var t := String(a.get("type_id", nm))
	if nm.begins_with("f_") or t == "field" or nm == "plot":
		return "fields"
	var cat := String(ItemDB.def(t).get("category", ""))
	if t in ["palm", "acacia", "sidr"]:
		return "trees"
	match cat:
		"building", "pen": return "buildings"
		"animal": return "animals"
		"npc": return "people"
	return "decor"

func toggle_layer(id: String) -> void:
	layers_hidden[id] = not layers_hidden.get(id, false)
	apply_layers()

func layers_shown() -> int:
	var n := 0
	for l in LAYERS:
		if not layers_hidden.get(l[0], false):
			n += 1
	return n

func apply_layers() -> void:
	for a in assets:
		var n = a.get("node")
		if n != null and is_instance_valid(n):
			n.visible = not layers_hidden.get(layer_of(a), false)
	if walkers_mgr != null:
		for c in walkers_mgr.get_children():
			if "visible" in c:
				c.visible = not layers_hidden.get("people", false)

var _well_lbl: Label3D
var _field_lbl := {}

func _sync_water_visuals() -> void:
	var k: float = clampf(iso_camera.cam.size / 9.0, 0.6, 1.6)
	for a in assets:
		var oid: int = int(a.get("oid", -1))
		if oid < 0:
			continue
		var o = World.objects.get(oid, null)
		if o == null:
			continue
		if o.type == "field" and a.get("node") != null and is_instance_valid(a.node):
			var dry := Farm.needs_water(o)
			a.node.modulate = Color(0.55, 0.45, 0.34) if dry else Color(1, 1, 1)
			var fl: Label3D = _field_lbl.get(oid, null)
			if dry and (fl == null or not is_instance_valid(fl)):
				fl = Label3D.new()
				fl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				fl.no_depth_test = true
				fl.pixel_size = 0.007 * k
				fl.font = UiFont.get_font()
				fl.font_size = 72
				fl.outline_size = 22
				fl.render_priority = 20
				fl.outline_modulate = Color.BLACK
				fl.modulate = Color("#7FD4FF")
				add_child(fl)
				_field_lbl[oid] = fl
			if fl != null and is_instance_valid(fl):
				fl.visible = dry
				fl.pixel_size = 0.007 * k
				if dry:
					fl.text = "عطشان"
					fl.position = o.center() + Vector3(0, 1.25, 0)
		elif o.type == "well":
			if _well_lbl == null or not is_instance_valid(_well_lbl):
				_well_lbl = Label3D.new()
				_well_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				_well_lbl.no_depth_test = true
				_well_lbl.pixel_size = 0.007
				_well_lbl.font = UiFont.get_font()
				_well_lbl.font_size = 64
				_well_lbl.outline_size = 18
				_well_lbl.render_priority = 10
				add_child(_well_lbl)
			var sl := int(Farm.well_seconds_to_next())
			var cap := int(Farm.water_cfg["well_capacity"])
			_well_lbl.pixel_size = 0.007 * k
			_well_lbl.text = "البئر %d/%d" % [Farm.well_stock, cap] + (("  +1 بعد %d:%02d" % [sl / 60, sl % 60]) if Farm.well_stock < cap else "")
			_well_lbl.modulate = Color("#9ADBFF")
			_well_lbl.position = o.center() + Vector3(0, 1.75, 0)

var _smoke := {}
var _smoke_tex: Texture2D

func _make_smoke(obj) -> Node3D:
	if _smoke_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.95))
		g.set_color(1, Color(1, 1, 1, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_smoke_tex = gt
	var root := Node3D.new()
	for i in 10:
		var sp := Sprite3D.new()
		sp.texture = _smoke_tex
		sp.pixel_size = 0.0065
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = false
		sp.transparent = true
		sp.no_depth_test = true
		sp.render_priority = 5
		sp.set_meta("ph", float(i) / 10.0)
		root.add_child(sp)
	add_child(root)
	return root

func _anim_smoke(root: Node3D, on: bool) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for sp in root.get_children():
		var ph: float = (t / 2.6 + float(sp.get_meta("ph"))) 
		ph = ph - floorf(ph)
		sp.position = Vector3(0.18 * ph + 0.05 * sin(t * 2.0 + ph * 9.0), 1.0 * ph, 0.0)
		var sc: float = 0.6 + 1.0 * ph
		sp.scale = Vector3(sc, sc, sc)
		var a: float = (1.0 - ph) * minf(1.0, ph * 6.0) * 0.85
		sp.modulate = Color(0.5, 0.46, 0.42, minf(0.7, a * 1.1) if on else 0.0)

func _sync_mill_smoke() -> void:
	for o in World.objects.values():
		if o.type != "mill":
			continue
		var on: bool = o.state.has("started_at") and not Livestock.is_ready(o)
		var sp = _smoke.get(o.id, null)
		if sp == null:
			if not on:
				continue
			sp = _make_smoke(o)
			_smoke[o.id] = sp
		sp.global_position = o.center() + Vector3(-0.05, 1.5, -0.15)
		sp.visible = on
		_anim_smoke(sp, on)

func _process(dt: float) -> void:
	_sync_mill_smoke()
	_acc += dt
	if _acc >= 0.5:
		_acc = 0.0
		if not layers_hidden.is_empty():
			apply_layers()
		_sync_water_visuals()
		_sync_fields()
	_sync_animal_bubbles()
	_sync_nest()

# ---- Remove mode ----
var remove_mode := false
func set_remove_mode(on: bool) -> void:
	remove_mode = on
	if on:
		_select(null)
		cursor.visible = false
	if hud != null:
		hud.set_remove_active(on)

func remove_asset(a) -> void:
	if a.has("oid"):
		World.remove_object(a.oid)   # -> _on_obj_removed
		return
	_free_asset(a)

func _free_asset(a) -> void:
	assets.erase(a)
	var n: Node = a.node
	if n is Sprite3D:
		var tw := create_tween()
		tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
		await tw.finished
	if is_instance_valid(n):
		n.queue_free()

func _populate() -> void:
	World.reset()
	World.bulk_loading = true
	_seed_net()
	_sync_terrain()
	var L := [
		["house", 6, 6], ["raakooba", 10, 6], ["well", 14, 8], ["acacia", 12, 6], ["sidr", 14, 11],
		["pen", 6, 12], ["qashlaq", 10, 12], ["stall", 13, 12], ["zeer", 12, 14],
		["palm", 5, 5], ["palm", 14, 5], ["palm", 5, 11],
		["eltayeb", 13, 10], ["abulqasim", 8, 8], ["chicken", 11, 11], ["chicken", 12, 11]]
	var made := 0
	var failed := []
	for e in L:
		var o = World.add_object(e[0], Vector2i(e[1], e[2]), {}, false)
		if o == null:
			failed.append(e)
		else:
			made += 1
	var kinds := [["corn", "okra", "peanut"], ["molokhia", "cane", "corn"]]
	var fi := 0
	for fpos in [Vector2i(6, 9), Vector2i(9, 9), Vector2i(12, 9)]:
		var o = World.add_object("field", fpos, {}, false)
		if o == null:
			failed.append(["field", fpos.x, fpos.y])
			continue
		made += 1
		var crop_id: String = kinds[0][fi] if fi < 3 else kinds[1][fi - 3]
		if fi != 1:
			var frac: float = [0.2, 0.6][fi % 2]
			o.state = {"crop": crop_id, "grown": float(ItemDB.crop(crop_id).get("grow_seconds", 60)) * frac, "wet": true, "last": Farm.now()}
		fi += 1
	# ---- السور v4: مربع حدود مقفول حوالين الحوش (٥..١٥) ----
	# الضهر: حيطة طين (شمال z=5، غرب x=5) — القدّام: سور خشب (جنوب z=15، شرق x=15)
	# السور الافتراضي = الخشب (قرار مورا). الحيطة v4 ترقية في المتجر: use_wall = true
	build_yard_walls(fence_kind)
	build_edges()
	World.bulk_loading = false
	_build_views()
	evict_animals_from_pens()
	_place_nest()
	print("DBG populate made=", made, " failed=", failed)

func cell_asset(c: Vector2i, flat := false):
	if flat:
		return null
	var o = World.object_at(c)
	return views.get(o.id, null) if o != null else null

func is_cell_valid(c: Vector2i) -> bool:
	return World.in_bounds(c) and World.object_at(c) == null and World.terrain_at(c) != World.T.WATER and World.terrain_at(c) != World.T.LEGACY_BLOCK

func footprint_valid(origin: Vector2i, size: Vector2i, ignore) -> bool:
	return World.can_place(ignore.type_id, origin, ignore.oid)

func _hit_asset(p: Vector2):
	# frontmost sprite whose opaque pixel is under the finger
	var best = null
	var best_depth := -1e9
	var cam: Camera3D = iso_camera.cam
	var ppu: float = get_viewport().get_visible_rect().size.y / cam.size
	for a in assets:
		if a.get("flat", false):
			continue
		var node: Sprite3D = a.node
		var sp: Vector2 = cam.unproject_position(node.global_position)
		var w: float = a.ww * ppu
		var h: float = a.wh * ppu
		var a_: Vector2 = a.anchor
		var r := Rect2(sp.x - a_.x * w, sp.y - a_.y * h, w, h)
		if not r.has_point(p):
			continue
		var img: Image = a.img
		var u := int((p.x - r.position.x) / w * img.get_width())
		var v := int((p.y - r.position.y) / h * img.get_height())
		if img.get_pixel(clampi(u, 0, img.get_width() - 1), clampi(v, 0, img.get_height() - 1)).a < 0.3:
			continue
		var depth: float = node.global_position.x + node.global_position.z
		if depth > best_depth:
			best_depth = depth
			best = a
	if best == null:
		var cc: Vector2i = iso_camera.screen_to_cell(p)
		best = cell_asset(cc, true)
	return best

var placing := ""
func _on_buy(id: String) -> void:
	var it: Dictionary = ItemDB.def(id)
	if it.has("fence_kind"):
		var price := int(it.get("price", 0))
		if String(it["fence_kind"]) == fence_kind:
			_float_text(Vector3(10, 0, 10), "السور ده مفعّل", Color("#FFF1D0"))
			return
		if price > 0 and not GameState.spend_coins(price):
			_float_text(Vector3(10, 0, 10), "العملات مش كفاية", Color("#FF9A8A"))
			return
		fence_kind = String(it["fence_kind"])
		refit_fence()
		SaveSystem.save_game()
		_float_text(Vector3(10, 0, 10), "%s اتظبط" % String(it.get("name_ar", id)), Color("#C9F28A"))
		hud.hide_shop()
		return
	begin_place(id)

func begin_place(type_id: String) -> void:
	var price := int(ItemDB.def(type_id).get("price", 0))
	var nm: String = ItemDB.def(type_id).get("name_ar", type_id)
	if GameState.coins < price:
		hud.caption.text = "مش كفاية عملات (%d محتاج)" % price
		return
	if ItemDB.size_of(type_id).x > 1 and (World.find_free_spot(type_id) == null or World.last_spot_score < 2):
		hud.caption.text = "وسّع الأرض الأول"
		hud.hide_shop()
		_float_text(iso_camera.target_pos, "وسّع الأرض الأول", Color("#FFB3A0"))
		return
	placing = type_id
	hud.hide_shop()
	hud.hide_plant_menu()
	_select(null)
	set_remove_mode(false)
	hud.caption.text = "اضغط على الأرض لبناء %s — %d عملة" % [nm, price]

func cancel_place() -> void:
	if placing != "":
		placing = ""
		hud.caption.text = "اتلغى البناء"

func on_order_delivered(o: Dictionary) -> void:
	var t: Vector3 = iso_camera.target_pos
	_float_text(t, "+%d عملة" % int(o.get("coins", 0)), Color("#FFE08A"))
	_float_text(t + Vector3(0.8, 0, 0.4), "+%d خبرة" % int(o.get("xp", 0)), Color("#B9F0A0"))
	if iso_camera.has_method("add_trauma"):
		iso_camera.add_trauma(0.14)

func on_animal_tap(obj) -> void:
	if Livestock.is_ready(obj):
		var d: Dictionary = Livestock.produce_def(obj)
		var pid := String(d.get("product", ""))
		var amt := int(d.get("amount", 1))
		if Livestock.collect(obj.id):
			_float_text(obj.center(), "+%d %s" % [amt, ItemDB.item_name(pid)], Color("#B9F0A0"))
	elif Livestock.is_idle(obj):
		if Livestock.feed(obj.id):
			_float_text(obj.center(), String(Livestock.produce_def(obj).get("fed_text", "اتغذى")), Color("#FFE08A"))
		else:
			_float_text(obj.center(), Livestock.feed_text(obj), Color("#FFB3A0"))
	else:
		_float_text(obj.center(), UtilC.fmt_duration(Livestock.seconds_left(obj)), Color("#FFF1D0"))

func on_tap(p: Vector2) -> void:
	if placing != "":
		var c0: Vector2i = iso_camera.screen_to_cell(p)
		var org := World.origin_for_tap(placing, c0)
		if not World.can_place(placing, org):
			hud.caption.text = "المكان مش فاضي"
			return
		var price := int(ItemDB.def(placing).get("price", 0))
		if not GameState.spend_coins(price):
			hud.caption.text = "مش كفاية عملات"
			placing = ""
			return
		var nm: String = ItemDB.def(placing).get("name_ar", placing)
		var o = World.add_object(placing, org)
		if o != null:
			_float_text(o.center(), "-%d" % price, Color("#FFB3A0"))
		hud.caption.text = "اتبنى %s — %d عملة" % [nm, GameState.coins]
		return
	var hit = _hit_asset(p)
	if hit != null and hit.get("nest", false):
		_tap_nest()
		return
	if hud.plant_panel.visible and hit == null:
		hud.hide_plant_menu()
	if remove_mode:
		if hit != null:
			remove_asset(hit)
		else:
			remove_net_cell(iso_camera.screen_to_cell(p))
		return
	if hit != null and hit.get("edge", false):
		return
	if hit != null and hit.get("type_id", "") != "" and Livestock.is_animal(World.objects.get(hit.oid, null)) and selected == null:
		on_animal_tap(World.objects[hit.oid])
		return
	if hit != null and hit.get("type_id", "") == "well" and selected == null:
		on_well_tap(World.objects[hit.oid])
		return
	if hit != null and hit.get("type_id", "") == "field" and selected == null:
		on_field_tap(World.objects[hit.oid])
		return
	if hit != null and (selected == null or hit == selected):
		if hit == selected:
			_select(null)
			cursor.visible = false
		else:
			_select(hit)
		return
	if hit != null:
		cursor.show_cell(hit.origin, hit.size, false)
		return
	var c: Vector2i = iso_camera.screen_to_cell(p)
	if selected == null:
		cursor.show_cell(c, Vector2i.ONE, is_cell_valid(c))
		return
	var a = selected
	var size: Vector2i = a.size
	var origin := c - Vector2i((size.x - 1) / 2, (size.y - 1) / 2)
	var ok := footprint_valid(origin, size, a)
	if ok and String(ItemDB.def(String(a.get("type_id", ""))).get("category", "")) == "animal" and _in_any_pen(origin):
		hud.caption.text = "الحيوانات مبتقفش جوه الحظيرة"
		ok = false
	cursor.show_cell(origin, size, ok)
	if ok:
		World.move_object(a.oid, origin)
		a.origin = origin
		_select(null, false)
		await get_tree().create_timer(0.5).timeout
		var tw := create_tween()
		tw.tween_property(a.node, "position", footprint_center(origin, size), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tw.finished
		cursor.visible = false

func _select(a, clear := true) -> void:
	if selected != null:
		if selected.node is Sprite3D:
			selected.node.modulate = Color.WHITE
	selected = a
	if a != null:
		if a.node is Sprite3D:
			a.node.modulate = Color(1.5, 1.45, 1.3)
		cursor.show_cell(a.origin, a.size, true, true)
	else:
		pass


# ---- World <-> view sync (World autoload is the source of truth) ----
func _sync_terrain() -> void:
	for x in MAP_W:
		for z in MAP_H:
			var c := Vector2i(x, z)
			var wtr: bool = blocked.has(c)
			World.set_terrain(c, World.T.WATER if wtr else World.T.GRASS)
	for c in World.net.road:
		World.set_terrain(c, World.T.DIRT)
	for c in World.net.bridge:
		World.set_terrain(c, World.T.DIRT)
	for c in World.net.canal:
		World.set_terrain(c, World.T.WATER)

func _art_for(obj) -> String:
	if obj.type == "field":
		if not obj.state.has("crop"):
			return "f_field_empty"
		return "f_%s_%d" % [obj.state["crop"], Farm.stage_of(obj) + 1]
	return obj.type

func _spawn_view(obj) -> void:
	var a := add_asset(_art_for(obj), obj.origin)
	a["oid"] = obj.id
	a["type_id"] = obj.type
	var anim_id: String = String(ItemDB.def(obj.type).get("anim", ""))
	if anim_id != "" and AnimLibC.has(anim_id):
		var act = AnimActorC.new()
		a.node.add_child(act)
		if act.setup(anim_id):
			act.position = Vector3.ZERO
			a["actor"] = act
			# hide only the static picture; keep the node visible so the actor child renders
			a.node.texture = null
		else:
			act.queue_free()
	views[obj.id] = a

func _build_views() -> void:
	for a in views.values():
		if is_instance_valid(a.node):
			a.node.queue_free()
		assets.erase(a)
	views.clear()
	for o in World.objects.values():
		_spawn_view(o)

func _on_obj_added(obj) -> void:
	# حيوان بينزل جوه الحظيرة بيتنقل فورًا لأقرب خلية عشب برّه.
	if String(ItemDB.def(obj.type).get("category", "")) == "animal" and _in_any_pen(obj.origin):
		var t := _free_grass_near(obj.origin)
		if t.x >= 0:
			World.move_object(obj.id, t)
			print("EVICT(added) ", obj.type, " -> ", t)
	_spawn_view(obj)

func _on_obj_removed(obj) -> void:
	var a = views.get(obj.id, null)
	views.erase(obj.id)
	if a != null:
		if selected == a:
			_select(null)
		_free_asset(a)

func _on_obj_changed(obj) -> void:
	_refresh_field(obj, true)

func _refresh_field(obj, flash: bool) -> void:
	var a = views.get(obj.id, null)
	if a == null or obj.type != "field":
		return
	var nm := _art_for(obj)
	if nm == a.name:
		return
	_apply_tex(a, nm)
	if flash:
		var n: Sprite3D = a.node
		n.modulate = Color(2.2, 2.1, 1.6)
		create_tween().tween_property(n, "modulate", Color.WHITE, 0.6)
		var tw2 := create_tween()
		tw2.tween_property(n, "scale", Vector3(1.1, 1.1, 1.1), 0.15)
		tw2.tween_property(n, "scale", Vector3.ONE, 0.25)

var bubbles := {}
func _sync_animal_bubbles() -> void:
	for o in World.objects.values():
		if not Livestock.is_animal(o):
			continue
		var av = views.get(o.id, null)
		if av != null and av.get("actor", null) != null:
			var act = av["actor"]
			if Livestock.is_ready(o):
				act.set_base("produce")
			elif Livestock.is_idle(o):
				act.set_base("idle")
			else:
				act.set_base("eat")
		var want := ""
		if Livestock.is_ready(o):
			want = "collect"
		elif Livestock.is_idle(o):
			want = "feed"
		var b = bubbles.get(o.id, null)
		if want == "":
			if b != null:
				b.visible = false
			continue
		if b == null:
			b = Sprite3D.new()
			b.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			b.shaded = false
			b.no_depth_test = true
			b.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			b.pixel_size = 0.0022
			add_child(b)
			bubbles[o.id] = b
		b.texture = ItemDB.texture("icons/bubble_%s.png" % want)
		var vh := 0.9
		if av != null:
			vh = float(av.get("wh", 0.9)) * 0.85
		b.position = o.center() + Vector3(0, maxf(0.5, vh), 0)
		b.visible = true

# ---- Chicken nest ----
var nest_a = null
var nest_cell := Vector2i(-1, -1)
var egg_node: Sprite3D = null
var nest_flying := false
var nest_lay_t := 0.0

func _place_nest() -> void:
	if nest_a != null:
		return
	for c in [Vector2i(12, 13), Vector2i(9, 13), Vector2i(13, 11), Vector2i(12, 12)]:
		if World.object_at(c) == null:
			nest_cell = c
			break
	if nest_cell.x < 0:
		return
	nest_a = add_asset("nest", nest_cell)
	nest_a["nest"] = true
	var e := Sprite3D.new()
	e.texture = load("res://art/s_egg.png")
	e.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	e.shaded = false
	e.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	e.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	e.pixel_size = 0.20 / 256.0
	e.centered = true
	e.offset = Vector2(0, (0.96 - 0.5) * 320.0)
	e.position = footprint_center(nest_cell, Vector2i.ONE) + Vector3(0.02, 0.10, 0.30)
	e.visible = false
	add_child(e)
	egg_node = e

func _nest_ready_animal():
	for o in World.objects.values():
		if Livestock.is_animal(o) and Livestock.is_ready(o):
			return o
	return null

func _sync_nest() -> void:
	if nest_a == null or not is_instance_valid(nest_a.node):
		return
	var ready_o = _nest_ready_animal()
	var home: Vector3 = footprint_center(nest_cell, Vector2i.ONE)
	for o in World.objects.values():
		if not Livestock.is_animal(o):
			continue
		var av = views.get(o.id, null)
		if av == null or av.get("actor", null) == null:
			continue
		var act = av["actor"]
		var want := Vector3.ZERO
		if o == ready_o:
			want = home + Vector3(0.55, 0.0, 0.02) - av.node.global_position
		if act.position.distance_to(want) > 0.005:
			act.position = act.position.lerp(want, 0.18)
	if ready_o != null:
		nest_lay_t = minf(nest_lay_t + get_process_delta_time(), 2.0)
	else:
		nest_lay_t = 0.0
	var want_full := ready_o != null and nest_lay_t > 1.2
	if not nest_flying and nest_a.name != ("nest_full" if want_full else "nest"):
		_apply_tex(nest_a, "nest_full" if want_full else "nest")
	if egg_node != null:
		egg_node.visible = nest_flying

func _tap_nest() -> void:
	var got := 0
	for o in World.objects.values():
		if Livestock.is_animal(o) and Livestock.is_ready(o):
			if Livestock.collect(o.id):
				got += 1
	if got == 0:
		_float_text(nest_a.node.global_position + Vector3(0, 0.25, 0), "مفيش بيض", Color("#FFF1D0"))
		return
	_fly_egg()
	_float_text(nest_a.node.global_position + Vector3(0, 0.35, 0), "+%d بيضة" % got, Color("#B9F0A0"))

func _fly_egg() -> void:
	if egg_node == null:
		return
	nest_flying = true
	var e := egg_node
	e.visible = true
	var start := e.position
	var tw := create_tween()
	tw.tween_property(e, "position", start + Vector3(0.30, 0.95, 0.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(e, "scale", Vector3(0.55, 0.55, 0.55), 0.45)
	tw.parallel().tween_property(e, "modulate:a", 0.15, 0.45)
	tw.tween_callback(func():
		e.position = start
		e.scale = Vector3.ONE
		e.modulate = Color.WHITE
		e.visible = false
		nest_flying = false)

func _sync_fields() -> void:
	for o in World.objects.values():
		if o.type == "field":
			_refresh_field(o, true)

func _float_text(pos: Vector3, txt: String, col := Color("#FFE08A")) -> void:
	var l := Label3D.new()
	l.text = txt
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.012
	l.font = UiFont.get_font()
	l.font_size = 64
	l.outline_size = 16
	l.modulate = col
	l.position = pos + Vector3(0, 1.4, 0)
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y + 1.2, 1.1)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.1)
	tw.tween_callback(l.queue_free)

func _on_harvested(obj, crop_id: String, amount: int) -> void:
	var xp := int(ItemDB.crop(crop_id).get("xp", 0))
	_float_text(obj.center(), "+%d %s   +%d خبرة" % [amount, ItemDB.crop(crop_id).get("name_ar", crop_id), xp])

func _on_planted(obj) -> void:
	_float_text(obj.center(), "تم الزرع، محتاج سقي", Color("#C9F28A"))

func on_well_tap(obj) -> void:
	var got := Farm.fill_jar()
	if got > 0:
		_float_text(obj.center(), "+%d سقية في الجرة (%d/%d)" % [got, Farm.jar, int(Farm.water_cfg["jar_capacity"])], Color("#8FD8FF"))
	elif Farm.jar >= int(Farm.water_cfg["jar_capacity"]):
		_float_text(obj.center(), "الجرة مليانة", Color("#FFF1D0"))
	else:
		var sl := int(Farm.well_seconds_to_next())
		_float_text(obj.center(), "البئر فاضي، سقية بعد %d:%02d" % [sl / 60, sl % 60], Color("#FFB3A0"))

func on_field_tap(obj) -> void:
	if Farm.is_empty(obj):
		hud.show_plant_menu(obj.id)
	elif Farm.is_ready(obj):
		Farm.harvest(obj.id)
	elif Farm.needs_water(obj):
		if Farm.water(obj.id):
			_float_text(obj.center(), "اتسقى", Color("#8FD8FF"))
	else:
		var sl := int(Farm.seconds_left(obj))
		_float_text(obj.center(), "%s  %d:%02d" % [ItemDB.crop(obj.state["crop"]).get("name_ar", ""), sl / 60, sl % 60], Color.WHITE)

func _connect_world() -> void:
	World.object_added.connect(_on_obj_added)
	World.object_removed.connect(_on_obj_removed)
	World.object_changed.connect(_on_obj_changed)
	Farm.crop_harvested.connect(_on_harvested)
	Farm.crop_planted.connect(_on_planted)
	Farm.failed.connect(func(r): _float_text(Vector3(10, 0, 10), r, Color("#FF9A8A")))

func _review_view() -> void:
	if OS.get_environment("REVIEW") == "":
		return
	iso_camera.cam.size = float(OS.get_environment("REVIEW_SIZE") if OS.get_environment("REVIEW_SIZE") != "" else "14.0")
	iso_camera.target_size = iso_camera.cam.size
	iso_camera.target_pos = Vector3(float(OS.get_environment("RX") if OS.get_environment("RX") != "" else "10.0"), 0, float(OS.get_environment("RZ") if OS.get_environment("RZ") != "" else "10.0"))
	iso_camera.position = iso_camera.target_pos


func _build_ground_mottle() -> void:
	# تفاوت كبير على العشب (بقع فاتحة/غامقة) — مولّد بالكود، مفيش أصل جديد
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.035
	n.fractal_octaves = 3
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.15, 0.12, 0.06, 0.0))
	ramp.set_color(1, Color(0.13, 0.12, 0.05, 0.24))
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.noise = n
	nt.color_ramp = ramp
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(MAP_W * CELL + 160.0, MAP_H * CELL + 160.0)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = nt
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = -95
	m.texture_repeat = true
	m.uv1_scale = Vector3(2.0, 2.0, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = Vector3(MAP_W * CELL * 0.5, 0.004, MAP_H * CELL * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_ground_glow() -> void:
	# تدرّج ضوئي على الأرض: فاتح في النص وغامق على الحواف (مفيش أصل جديد)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.52, 1.0])
	g.colors = PackedColorArray([
		Color(1.0, 0.98, 0.86, 0.0),
		Color(1.0, 0.98, 0.86, 0.02),
		Color(0.33, 0.29, 0.14, 0.40)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 512
	gt.height = 512
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(MAP_W * CELL + 120.0, MAP_H * CELL + 120.0)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = gt
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = -90
	m.texture_repeat = false
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = Vector3(MAP_W * CELL * 0.5, 0.007, MAP_H * CELL * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
