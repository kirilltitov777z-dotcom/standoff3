extends Node3D

# Трассеры выстрелов ботов и игрока (быстрые линии, не нагружают GPU).

func add_tracer(a: Vector3, b: Vector3, col: Color = Color(1.0, 0.88, 0.52, 0.9)) -> void:
	var dist := a.distance_to(b)
	if dist < 0.2:
		return
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.022
	cyl.bottom_radius = 0.022
	cyl.height = dist
	cyl.radial_segments = 6
	mi.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.5
	mat.unshaded = true
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	mi.look_at(b, Vector3.UP)
	mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	add_child(mi)
	var tw := create_tween()
	tw.tween_interval(0.05)
	tw.tween_callback(mi.queue_free)
