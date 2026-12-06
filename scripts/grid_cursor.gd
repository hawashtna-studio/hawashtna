extends MeshInstance3D
## Footprint cursor on the grid. Green = free, red = blocked, gold = selected asset.

var main
var mat: StandardMaterial3D

func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := 0.05
	_quad(st, -0.5, 0.5, y, Color(1, 1, 1, 0.50))
	var bw := 0.07
	for e in [[-0.5, -0.5 + bw, -0.5, 0.5], [0.5 - bw, 0.5, -0.5, 0.5], [-0.5, 0.5, -0.5, -0.5 + bw], [-0.5, 0.5, 0.5 - bw, 0.5]]:
		_rect(st, e[0], e[1], e[2], e[3], y + 0.003, Color(1, 1, 1, 1.0))
	var t := 0.07
	mesh = st.commit()
	mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	mat.render_priority = 10
	material_override = mat
	visible = false

func _quad(st: SurfaceTool, a: float, b: float, y: float, c: Color) -> void:
	var p := [Vector3(a, y, a), Vector3(b, y, a), Vector3(b, y, b), Vector3(a, y, b)]
	for idx in [0, 1, 2, 0, 2, 3]:
		st.set_color(c)
		st.add_vertex(p[idx])

func show_cell(origin: Vector2i, size: Vector2i, ok: bool, selected := false) -> void:
	var inside: bool = origin.x >= 0 and origin.y >= 0 and origin.x < main.MAP_W and origin.y < main.MAP_H
	if not inside:
		visible = false
		return
	if selected:
		mat.albedo_color = Color("#F2B632")
	else:
		mat.albedo_color = Color(0.2, 1.0, 0.3) if ok else Color(1.0, 0.2, 0.2)
	visible = true
	position = main.footprint_center(origin, size)
	scale = Vector3(size.x, 1, size.y) * 0.96
	var base := scale
	scale = base * 1.12
	var tw := create_tween()
	tw.tween_property(self, "scale", base, 0.12)

func _rect(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y: float, col: Color) -> void:
	var p := [Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)]
	for idx in [0, 1, 2, 0, 2, 3]:
		st.set_color(col)
		st.add_vertex(p[idx])
