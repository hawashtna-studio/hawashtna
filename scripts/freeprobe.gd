extends "res://scripts/demo.gd"
func _walk(n: Node, depth: int, out: Array) -> void:
	if n is Node3D and (n is MeshInstance3D or n is Sprite3D or n is MultiMeshInstance3D):
		var p: Vector3 = n.global_position
		if p.x > 5 and p.x < 9.5 and p.z > 8 and p.z < 12.5:
			var extra := ""
			if n is MeshInstance3D and n.mesh != null:
				extra = str(n.mesh.get_class(), " aabb=", n.get_aabb().size)
			out.append("%s %s pos=%s vis=%s %s" % [n.get_class(), n.name, p, n.visible, extra])
	for c in n.get_children():
		_walk(c, depth + 1, out)
func _ready() -> void:
	await _wait(0.4)
	var out := []
	_walk(main, 0, out)
	for l in out: print("P ", l)
	get_tree().quit()
