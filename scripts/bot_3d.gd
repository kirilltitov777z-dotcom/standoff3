class_name Bot3D extends CharacterBody3D

# Лёгкий 3D-боец STANDOFF 3: патруль по точкам, проверка линии огня, стрельба, попадания по зонам.
# Хитбоксы на слое 2 совместимы с модульной системой оружия из Godot-FPS-Template.

const SPEED := 4.6
const GRAVITY := 14.0

var team: int = 1
var hp: int = 100
var alive: bool = true
var waypoints: Array[Vector3] = []
var wp_index: int = 0
var think: float = 0.0
var fire_cd: float = 0.0
var stuck_t: float = 0.0
var difficulty: float = 1.0
var has_bomb: bool = false
var home_pos: Vector3 = Vector3.ZERO
var target_node: Node = null
var game_ref = null
var last_attacker: String = ""

@onready var visual: Node3D = $Visual
@onready var head_hit: Area3D = $Hitboxes/Head
@onready var torso_hit: Area3D = $Hitboxes/Torso
@onready var legs_hit: Area3D = $Hitboxes/Legs
@onready var muzzle_point: Marker3D = $Visual/Muzzle


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	_set_team_color()


func setup(p_team: int, p_waypoints: Array[Vector3], p_difficulty: float, p_bomb: bool = false) -> void:
	team = p_team
	waypoints = p_waypoints
	difficulty = p_difficulty
	has_bomb = p_bomb
	wp_index = int(randf() * maxi(1, waypoints.size())) % maxi(1, waypoints.size())
	home_pos = global_position
	_set_team_color()


func _set_team_color() -> void:
	if not is_instance_valid(visual):
		return
	var vest := Color(0.18, 0.42, 0.68) if team == 0 else Color(0.70, 0.22, 0.18)
	var torso := visual.get_node_or_null("Torso") as MeshInstance3D
	if torso:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = vest
		mat.roughness = 0.85
		torso.material_override = mat
	var helmet := visual.get_node_or_null("Helmet") as MeshInstance3D
	if helmet:
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = vest.darkened(0.25)
		helmet.material_override = hmat


func take_dammage(body_part: String, hit_dammage: float) -> void:
	if not alive:
		return
	last_attacker = "ИГРОК" if (Global.player != null and team == 1) else "СОЮЗНИК"
	hp -= int(hit_dammage)
	if hp <= 0:
		_die()


func _die() -> void:
	alive = false
	if game_ref != null and game_ref.has_method("add_feed"):
		game_ref.add_feed(last_attacker + " > БОТ " + str(team))
	collision_layer = 0
	for h in [$Hitboxes/Head, $Hitboxes/Torso, $Hitboxes/Legs]:
		h.collision_layer = 0
	visual.rotation_degrees.x = -88.0
	visual.position.y = -0.45
	target_node = null


func has_los(to_pos: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.35, 0), to_pos + Vector3(0, 1.25, 0), 3)
	q.exclude = [self]
	return not space.intersect_ray(q).is_empty()


func find_enemy() -> Node:
	var best: Node = null
	var bd := 40.0
	for b in get_tree().get_nodes_in_group("standoff_bots"):
		var o = b as Bot3D
		if o == null or not o.alive or o.team == team:
			continue
		var d := global_position.distance_to(o.global_position)
		if d < bd and has_los(o.global_position):
			bd = d
			best = o
	var p: Node = Global.player
	if p != null and team == 1 and p.has_method("take_dammage"):
		var d := global_position.distance_to(p.global_position)
		if d < bd and has_los(p.global_position):
			best = p
	return best


func _shoot_at(enemy: Node) -> void:
	fire_cd = 0.45 + randf() * 0.45 / difficulty
	var origin := global_position + Vector3(0, 1.35, 0)
	var aim: Vector3 = (enemy as Node3D).global_position + Vector3(0, 1.1, 0)
	var spread := clampf(origin.distance_to(aim) / 45.0, 0.02, 0.18) * (1.4 - difficulty * 0.35)
	var dir: Vector3 = (aim - origin).normalized()
	dir += Vector3(randf_range(-spread, spread), randf_range(-spread, spread) * 0.5, randf_range(-spread, spread))
	dir = dir.normalized()
	var end: Vector3 = origin + dir * 60.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, end, 3)
	q.exclude = [self]
	var hit := space.intersect_ray(q)
	var hit_pos: Vector3 = hit.get("position", end)
	# трассер
	var tracer := get_tree().root.get_node_or_null("STANDOFFTracers")
	if tracer != null:
		tracer.add_tracer(origin + dir * 0.6, hit_pos)
	if hit.has("collider"):
		var col = hit["collider"]
		var cur: Node = col
		while cur != null:
			if cur.has_method("take_dammage"):
				var part: String = "head" if (col is Area3D and str(col.name).to_lower().contains("head")) else "torso"
				cur.take_dammage(part, 10.0 + difficulty * 5.0)
				if cur == Global.player and game_ref != null:
					game_ref.damage_flash = 0.55
				break
			cur = cur.get_parent()


func _physics_process(delta: float) -> void:
	if not alive:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	fire_cd = maxf(0.0, fire_cd - delta)
	think -= delta
	if think <= 0.0:
		think = 0.25 + randf() * 0.25
		target_node = find_enemy()

	var move_dir := Vector3.ZERO
	if target_node != null and is_instance_valid(target_node):
		var to: Vector3 = (target_node as Node3D).global_position - global_position
		to.y = 0.0
		var d: float = to.length()
		var tp: Vector3 = (target_node as Node3D).global_position
		look_at(Vector3(tp.x, global_position.y, tp.z), Vector3.UP)
		if d > 12.0:
			move_dir = to.normalized()
		if fire_cd <= 0.0 and d < 35.0:
			_shoot_at(target_node)
	else:
		if waypoints.size() > 0:
			var goal := waypoints[wp_index]
			if has_bomb:
				goal = waypoints[0] if team == 1 else waypoints[1]
			var to := goal - global_position
			to.y = 0.0
			if to.length() < 1.6:
				wp_index = (wp_index + 1 + int(randf() * 2.0)) % waypoints.size()
			else:
				move_dir = to.normalized()
				look_at(Vector3(goal.x, global_position.y, goal.z), Vector3.UP)

	if move_dir.length() > 0.05:
		# обход препятствий по боковым лучам
		var space := get_world_3d().direct_space_state
		var fwd := move_dir.normalized()
		var side := Vector3(-fwd.z, 0.0, fwd.x)
		var eye := global_position + Vector3(0, 1.0, 0)
		var left_clear := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + (fwd + side * 0.6).normalized() * 2.6, 1)).is_empty()
		var right_clear := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + (fwd - side * 0.6).normalized() * 2.6, 1)).is_empty()
		if not left_clear and right_clear:
			move_dir = (fwd + side * 1.4).normalized()
		elif not right_clear and left_clear:
			move_dir = (fwd - side * 1.4).normalized()

	velocity.x = move_toward(velocity.x, move_dir.x * SPEED, 12.0 * delta)
	velocity.z = move_toward(velocity.z, move_dir.z * SPEED, 12.0 * delta)
	var before := global_position
	move_and_slide()
	if move_dir.length() > 0.1:
		if global_position.distance_to(before) < 0.005:
			stuck_t += delta
			if stuck_t > 0.7:
				wp_index = (wp_index + 1) % maxi(1, waypoints.size())
				stuck_t = 0.0
		else:
			stuck_t = 0.0
