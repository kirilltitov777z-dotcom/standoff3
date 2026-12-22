extends Node3D
class_name Maps3D

# Оригинальные карты STANDOFF 3 в 3D: ПЕСЧАНЫЙ ДВОР и КАМЕННЫЙ ГОРОД.
# Геометрия из 2D-данных масштабируется в метры, материалы и текстуры генерируются кодом.
# t: 0=стена, 1=ящик, 2=низкое укрытие, 3=колонна.

const S := 0.04  # 40 пикселей = 1 метр

const MAPS = [
	{
		"name": "ПЕСЧАНЫЙ ДВОР",
		"sub": "ДЛИННЫЙ ПРОХОД · ЖАРКАЯ ДЫМКА",
		"theme": "desert",
		"size": Vector2(1760, 1240),
		"a": Vector2(1480, 250),
		"b": Vector2(280, 1010),
		"spawn0": Vector2(120, 620),
		"spawn1": Vector2(1640, 620),
		"walls": [
			[0, 0, 1760, 26, 0], [0, 1214, 1760, 26, 0], [0, 0, 26, 1240, 0], [1734, 0, 26, 1240, 0],
			[130, 130, 300, 46, 0], [130, 176, 46, 250, 0], [384, 176, 46, 250, 0],
			[120, 470, 310, 44, 0], [120, 514, 44, 190, 0], [386, 514, 44, 190, 0],
			[520, 60, 50, 470, 0], [520, 60, 420, 50, 0], [890, 60, 50, 300, 0],
			[520, 840, 50, 340, 0], [520, 1130, 470, 50, 0], [940, 1000, 50, 180, 0],
			[1080, 120, 520, 46, 0], [1554, 166, 46, 260, 0], [1110, 420, 480, 46, 0],
			[1110, 466, 46, 220, 0], [1544, 466, 46, 220, 0],
			[660, 560, 150, 120, 1], [840, 600, 120, 90, 1], [1040, 520, 110, 130, 1],
			[700, 760, 180, 90, 1], [980, 780, 120, 100, 1], [1250, 700, 140, 90, 1],
			[370, 700, 110, 80, 2], [1350, 880, 120, 80, 2], [1240, 320, 100, 70, 2],
			[790, 360, 70, 140, 3], [800, 920, 90, 130, 3]
		],
		"wp": [Vector2(120, 620), Vector2(430, 620), Vector2(600, 500), Vector2(790, 500),
			Vector2(1000, 500), Vector2(1160, 300), Vector2(1480, 250), Vector2(700, 900),
			Vector2(430, 1000), Vector2(280, 1010), Vector2(1640, 620), Vector2(1300, 620)]
	},
	{
		"name": "КАМЕННЫЙ ГОРОД",
		"sub": "УЗКИЕ УЛИЦЫ · ХОЛОДНЫЙ СВЕТ",
		"theme": "stone",
		"size": Vector2(1680, 1300),
		"a": Vector2(300, 270),
		"b": Vector2(1400, 1050),
		"spawn0": Vector2(130, 1180),
		"spawn1": Vector2(1550, 130),
		"walls": [
			[0, 0, 1680, 26, 0], [0, 1274, 1680, 26, 0], [0, 0, 26, 1300, 0], [1654, 0, 26, 1300, 0],
			[80, 80, 330, 50, 0], [80, 130, 50, 300, 0], [360, 130, 50, 220, 0],
			[80, 500, 300, 50, 0], [80, 550, 50, 260, 0], [330, 550, 50, 260, 0],
			[560, 60, 60, 420, 0], [620, 60, 340, 60, 0], [900, 60, 60, 260, 0],
			[560, 800, 60, 440, 0], [620, 1180, 360, 60, 0], [980, 900, 60, 340, 0],
			[1120, 120, 460, 60, 0], [1530, 180, 60, 300, 0], [1120, 540, 60, 220, 0],
			[1180, 540, 410, 60, 0], [1180, 600, 60, 250, 0],
			[420, 430, 140, 90, 1], [690, 520, 120, 100, 1], [1000, 430, 110, 90, 1],
			[720, 780, 170, 90, 1], [1050, 700, 120, 110, 1], [1230, 900, 150, 100, 1],
			[410, 900, 100, 80, 2], [1360, 400, 120, 70, 2], [860, 300, 90, 130, 3]
		],
		"wp": [Vector2(130, 1180), Vector2(420, 1050), Vector2(600, 850), Vector2(800, 700),
			Vector2(1050, 600), Vector2(1250, 300), Vector2(1400, 1050), Vector2(500, 300),
			Vector2(300, 270), Vector2(1550, 130), Vector2(1300, 180), Vector2(900, 1050)]
	}
]


static func p2v(p: Vector2) -> Vector3:
	return Vector3(p.x * S, 0.0, p.y * S)


static func make_texture(base: Color, style: int, seed_v: int) -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for y in range(128):
		for x in range(128):
			var n := (rng.randf() - 0.5) * 0.11
			var c := Color(clamp(base.r + n, 0.0, 1.0), clamp(base.g + n, 0.0, 1.0), clamp(base.b + n, 0.0, 1.0))
			if style == 0 or style == 1:  # плитка / кирпич
				var row := y / 32
				var sh := 16 if row % 2 == 1 else 0
				var tx := (x + sh) % 64
				var ty := y % 32
				if tx < 2 or ty < 2:
					c *= 0.78
				elif tx < 4 or ty < 4:
					c = c.lightened(0.08)
				c *= 0.94 + rng.randf() * 0.12
			elif style == 2:  # доски
				var plank := y % 16
				if plank < 2:
					c *= 0.70
				elif plank < 4:
					c = c.lightened(0.08)
				c *= 0.92 + rng.randf() * 0.16
			elif style == 3:  # мешки / песок
				if y % 12 < 2 or (x + (y / 12 % 2) * 12) % 24 < 2:
					c *= 0.80
				c *= 0.95 + rng.randf() * 0.10
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func make_material(base: Color, style: int, seed_v: int, rough: float = 0.92) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = make_texture(base, style, seed_v)
	mat.roughness = rough
	mat.metallic = 0.0
	return mat


func add_box(parent: Node, center: Vector3, size: Vector3, mat: StandardMaterial3D, layer: int = 3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 1
	body.position = center
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := mat.duplicate() as StandardMaterial3D
	m.uv1_scale = Vector3(maxf(0.5, size.x / 4.0), maxf(0.5, size.z / 4.0), maxf(0.5, size.y / 4.0))
	mi.material_override = m
	body.add_child(mi)
	parent.add_child(body)
	return body


func build_map(map_idx: int) -> Node3D:
	var m: Dictionary = MAPS[map_idx % MAPS.size()]
	var desert: bool = m["theme"] == "desert"
	var root := Node3D.new()
	root.name = "Map_" + str(map_idx)

	var floor_mat := make_material(Color(0.72, 0.63, 0.47) if desert else Color(0.38, 0.41, 0.43), 0, 11 if desert else 21)
	var wall_mat := make_material(Color(0.83, 0.77, 0.63) if desert else Color(0.52, 0.55, 0.57), 1, 12 if desert else 22)
	var crate_mat := make_material(Color(0.50, 0.36, 0.22) if desert else Color(0.39, 0.30, 0.21), 2, 13)
	var cover_mat := make_material(Color(0.66, 0.56, 0.40) if desert else Color(0.45, 0.46, 0.45), 3, 14)

	var w: float = m["size"].x * S
	var d: float = m["size"].y * S
	add_box(root, Vector3(w * 0.5, -0.2, d * 0.5), Vector3(w, 0.4, d), floor_mat, 3)

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.30, 0.28, 0.23) if desert else Color(0.28, 0.31, 0.33)
	trim_mat.roughness = 0.9
	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = Color(0.22, 0.20, 0.17)
	band_mat.roughness = 0.6
	band_mat.metallic = 0.5

	for wall in m["walls"]:
		var t: int = wall[4]
		var cx: float = (wall[0] + wall[2] * 0.5) * S
		var cz: float = (wall[1] + wall[3] * 0.5) * S
		var sx: float = maxf(0.2, wall[2] * S)
		var sz: float = maxf(0.2, wall[3] * S)
		var h: float = 3.4 if t == 0 or t == 3 else (1.65 if t == 1 else 0.95)
		var mat := wall_mat if (t == 0 or t == 3) else (crate_mat if t == 1 else cover_mat)
		add_box(root, Vector3(cx, h * 0.5, cz), Vector3(sx, h, sz), mat, 3)
		if t == 0 or t == 3:
			# карниз / верхний бордюр для объёма
			add_box(root, Vector3(cx, h + 0.09, cz), Vector3(sx + 0.16, 0.18, sz + 0.16), trim_mat, 0)
		elif t == 1:
			# металлические уголки ящика
			add_box(root, Vector3(cx, h + 0.03, cz), Vector3(sx + 0.06, 0.06, 0.10), band_mat, 0)
			add_box(root, Vector3(cx, h + 0.03, cz), Vector3(0.10, 0.06, sz + 0.06), band_mat, 0)

	# центральная арка-перемычка (ориентир на карте)
	var arch_x: float = 35.0 if desert else 34.0
	var arch_z: float = 24.5 if desert else 26.0
	add_box(root, Vector3(arch_x, 3.25, arch_z), Vector3(2.2, 0.9, 8.5), trim_mat, 0)

	# Метки точек A и B + спавны команд
	var site_mat := StandardMaterial3D.new()
	site_mat.albedo_color = Color(0.85, 0.22, 0.16, 0.42)
	site_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 0.30, 0.20)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.9, 0.20, 0.14)
	ring_mat.emission_energy_multiplier = 1.2
	for key in ["a", "b"]:
		var pos := p2v(m[key])
		var cyl := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.4
		cm.bottom_radius = 2.4
		cm.height = 0.02
		cm.radial_segments = 24
		cyl.mesh = cm
		cyl.material_override = site_mat
		cyl.position = pos + Vector3(0, 0.03, 0)
		root.add_child(cyl)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 2.25
		tm.outer_radius = 2.4
		tm.rings = 24
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = ring_mat
		ring.position = pos + Vector3(0, 0.06, 0)
		root.add_child(ring)
		var lbl := Label3D.new()
		lbl.text = key.to_upper()
		lbl.font_size = 72
		lbl.modulate = Color(0.98, 0.38, 0.26)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = pos + Vector3(0, 2.3, 0)
		root.add_child(lbl)
	for skey in ["spawn0", "spawn1"]:
		var spos := p2v(m[skey])
		var pad := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 3.0
		pm.bottom_radius = 3.0
		pm.height = 0.02
		pm.radial_segments = 20
		pad.mesh = pm
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.20, 0.48, 0.85, 0.45) if skey == "spawn0" else Color(0.85, 0.26, 0.20, 0.45)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pad.material_override = pmat
		pad.position = spos + Vector3(0, 0.025, 0)
		root.add_child(pad)

	# Свет и атмосфера
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0) if desert else Vector3(-60, -25, 0)
	sun.light_color = Color(1.0, 0.93, 0.80) if desert else Color(0.82, 0.89, 1.0)
	sun.light_energy = 1.35 if desert else 1.1
	sun.shadow_enabled = true
	root.add_child(sun)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.72, 0.66, 0.52) if desert else Color(0.30, 0.34, 0.38)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.52, 0.45) if desert else Color(0.40, 0.46, 0.52)
	e.ambient_light_energy = 0.55
	e.fog_enabled = true
	e.fog_light_color = e.background_color
	e.fog_density = 0.008 if desert else 0.012
	e.fog_depth_enabled = true
	e.fog_depth_begin = 16.0
	e.fog_depth_end = 90.0 if desert else 70.0
	env.environment = e
	root.add_child(env)

	return root
