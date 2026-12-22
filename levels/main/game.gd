class_name StandoffGame extends Node3D

# STANDOFF 3 — тактический 3D FPS на базе Godot-FPS-Template (MIT).
# Модульное оружие и машина состояний игрока из шаблона, оригинальные карты,
# 3D-боты, раунды, закупка, бомба, полноэкранный интерфейс.

enum SC { MENU, MATCH, BUY, PAUSE, RESULT, SETTINGS }

const VERSION := "v0.3.0"
const Maps3D = preload("res://scripts/maps_3d.gd")
const BOT_SCENE = preload("res://scenes/bot_3d.tscn")
const PLAYER_SCENE = preload("res://entities/player/player.tscn")

var screen: int = SC.MENU
var return_screen: int = SC.MENU
var map_idx: int = 0
var score := [0, 0]
var round_no: int = 1
var money: int = 800
var round_time: float = 100.0
var round_msg: String = ""
var round_msg_t: float = 0.0
var killfeed: Array[String] = []
var score_visible: bool = false
var fullscreen: bool = true
var bot_diff: int = 1
var bomb_state: int = 0
var bomb_pos: Vector3 = Vector3.ZERO
var bomb_timer: float = 0.0
var plant_progress: float = 0.0
var plant_site: String = ""
var bots: Array = []
var map_root: Node3D = null
var player_node: Node = null
var tracers: Node3D = null
var preview_cam: Camera3D = null
var preview_angle: float = 0.0
var ui: Control = null
var touch_look := Vector2.ZERO
var touch_fire := false
var damage_flash := 0.0
var hit_marker := 0.0
var touch_ids := {}
var stick_l := Vector2.ZERO
var stick_center := Vector2.ZERO
var last_look_pos := Vector2.ZERO
var show_touch: bool = false


func _ready() -> void:
	randomize()
	ui = $UILayer/UI
	ui.game = self
	ui.resize()
	show_touch = OS.has_feature("touch")
	add_to_group("standoff_game")
	tracers = Node3D.new()
	tracers.name = "STANDOFFTracers"
	tracers.set_script(load("res://scripts/tracers.gd"))
	get_tree().root.add_child(tracers)

	preview_cam = Camera3D.new()
	preview_cam.name = "PreviewCamera"
	preview_cam.fov = 62.0
	add_child(preview_cam)
	_build_preview()
	if DisplayServer.get_name() != "headless" and not OS.has_feature("android"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func set_preview_map(idx: int) -> void:
	if idx == map_idx or screen != SC.MENU:
		return
	map_idx = idx
	_build_preview()


func _build_preview() -> void:
	_clear_world()
	map_root = Maps3D.new().build_map(map_idx)
	add_child(map_root)
	preview_cam.current = true


func _clear_world() -> void:
	if is_instance_valid(map_root):
		map_root.queue_free()
		map_root = null
	for b in bots:
		if is_instance_valid(b):
			b.queue_free()
	bots.clear()
	if is_instance_valid(player_node):
		player_node.queue_free()
		player_node = null
	Global.player = null


func set_screen(s: int) -> void:
	if s == SC.BUY or s == SC.SETTINGS:
		return_screen = SC.MATCH if screen == SC.MATCH else SC.MENU
	else:
		return_screen = SC.MENU
	screen = s
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if s != SC.MATCH else Input.MOUSE_MODE_CAPTURED
	ui.build_buttons()
	ui.queue_redraw()


func start_match(map_to_play: int = -1) -> void:
	if map_to_play >= 0:
		map_idx = map_to_play
	score = [0, 0]
	round_no = 1
	money = 800
	killfeed.clear()
	start_round()


func start_round() -> void:
	_clear_world()
	var m: Dictionary = Maps3D.MAPS[map_idx]
	map_root = Maps3D.new().build_map(map_idx)
	add_child(map_root)

	preview_cam.current = false
	player_node = PLAYER_SCENE.instantiate()
	var sp: Vector3 = Maps3D.p2v(m["spawn0"]) + Vector3(0, 0.9, 0)
	player_node.global_position = sp
	add_child(player_node)
	player_node.global_position = sp
	var ui_node = player_node.get_node_or_null("UserInterface")
	if ui_node:
		ui_node.visible = false
	# модульное оружие из WeaponDatabase (шаблон)
	var ctrl = player_node.WEAPON_CONTROLLER
	if ctrl != null:
		ctrl.WEAPON_TYPE = WeaponDatabase.get_weapon("ak47")
	player_node.health = 100

	# 4 союзника + 5 врагов
	var wps: Array[Vector3] = []
	for p in m["wp"]:
		wps.append(Maps3D.p2v(p))
	for i in range(9):
		var b = BOT_SCENE.instantiate()
		var team := 0 if i < 4 else 1
		var base: Vector2 = m["spawn0"] if team == 0 else m["spawn1"]
		b.global_position = Maps3D.p2v(base) + Vector3(randf_range(-2.0, 2.0), 0.9, randf_range(-2.0, 2.0))
		add_child(b)
		b.global_position = Maps3D.p2v(base) + Vector3(randf_range(-2.0, 2.0), 0.9, randf_range(-2.0, 2.0))
		b.setup(team, wps, float(bot_diff), i == 8)
		b.game_ref = self
		b.add_to_group("standoff_bots")
		bots.append(b)

	damage_flash = 0.0
	hit_marker = 0.0
	stick_l = Vector2.ZERO
	touch_look = Vector2.ZERO
	GlobalInput.touch_move = Vector2.ZERO
	GlobalInput.touch_fire = false
	GlobalInput.touch_crouch = false
	GlobalInput.touch_sprint = false
	GlobalInput.touch_jump_held = false
	round_time = 100.0
	bomb_state = 0
	bomb_timer = 0.0
	plant_progress = 0.0
	round_msg = "РАУНД " + str(round_no)
	round_msg_t = 2.0
	screen = SC.MATCH
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ui.build_buttons()
	ui.queue_redraw()


func weapon_info() -> String:
	if player_node == null:
		return ""
	var ctrl = player_node.WEAPON_CONTROLLER
	if ctrl == null or ctrl.WEAPON_TYPE == null:
		return ""
	return str(ctrl.WEAPON_TYPE.name).to_upper() + "   " + str(ctrl.current_ammo) + " / " + str(ctrl.max_ammo)


func ui_action(i: int) -> void:
	match screen:
		SC.MENU:
			match i:
				0: start_match(0)
				1: start_match(1)
				2:
					start_match(0)
					set_screen(SC.BUY)
				3: set_screen(SC.SETTINGS)
				4: get_tree().quit()
		SC.BUY:
			if i < 5:
				buy_item(BUY_KEY[i])
			set_screen(SC.MATCH)
		SC.SETTINGS:
			match i:
				0: toggle_fullscreen()
				1:
					Settings.MOUSE_SENSITIVITY = clampf(Settings.MOUSE_SENSITIVITY + 0.1, 0.1, 2.0)
					ui.queue_redraw()
				2:
					bot_diff = (bot_diff + 1) % 3
					ui.queue_redraw()
				3:
					show_touch = not show_touch
					ui.queue_redraw()
				4: set_screen(SC.MENU)
		SC.PAUSE:
			if i == 0:
				set_screen(SC.MATCH)
			else:
				screen = SC.MENU
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				_build_preview()
				ui.build_buttons()
				ui.queue_redraw()
		SC.RESULT:
			if i == 0:
				start_match(map_idx)
			else:
				screen = SC.MENU
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				_build_preview()
				ui.build_buttons()
				ui.queue_redraw()


const BUY_KEY = ["pistol", "ak47", "awp", "armor", "medkit"]
const BUY_PRICE = [200, 2700, 4750, 1000, 500]


func buy_item(key: String) -> void:
	var idx := BUY_KEY.find(key)
	if idx < 0 or money < BUY_PRICE[idx]:
		return
	money -= BUY_PRICE[idx]
	if key == "armor":
		player_node.DEFAULT_HEALTH = 125
		player_node.health = 125
	elif key == "medkit":
		player_node.health = mini(125, player_node.health + 45)
	else:
		var res: Resource = WeaponDatabase.get_weapon("awp" if key == "awp" else key)
		if key == "awp":
			if res == null:
				res = WeaponDatabase.get_weapon("ak47").duplicate()
			else:
				res = res.duplicate()
			res.name = &"awp"
			res.dammage = 95
			res.fire_rate = 1.1
			res.max_ammo = 5
			res.shooting_type = 1  # ONCE
		player_node.WEAPON_CONTROLLER.WEAPON_TYPE = res
	ui.queue_redraw()


func toggle_fullscreen() -> void:
	if OS.has_feature("android") or DisplayServer.get_name() == "headless":
		return
	fullscreen = not fullscreen
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	ui.resize()


func add_feed(s: String) -> void:
	killfeed.append(s)
	if killfeed.size() > 5:
		killfeed.remove_at(0)


func finish_round(winner: int, reason: String) -> void:
	if screen != SC.MATCH:
		return
	score[winner] += 1
	money += 1400 if winner == 0 else 800
	add_feed(reason)
	if score[winner] >= 6:
		round_msg = ("ПОБЕДА" if winner == 0 else "ПОРАЖЕНИЕ") + " · " + str(score[0]) + ":" + str(score[1])
		round_msg_t = 10.0
		screen = SC.RESULT
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		ui.build_buttons()
		ui.queue_redraw()
	else:
		round_no += 1
		start_round()


func _process(delta: float) -> void:
	if screen == SC.MENU or screen == SC.SETTINGS:
		preview_angle += delta * 0.08
		var m: Dictionary = Maps3D.MAPS[map_idx]
		var center := Vector3(m["size"].x * Maps3D.S * 0.5, 0, m["size"].y * Maps3D.S * 0.5)
		preview_cam.position = center + Vector3(cos(preview_angle) * 34.0, 17.0, sin(preview_angle) * 34.0)
		preview_cam.look_at(center, Vector3.UP)
		ui.queue_redraw()
		return
	if round_msg_t > 0.0:
		round_msg_t -= delta
	damage_flash = maxf(0.0, damage_flash - delta * 1.6)
	hit_marker = maxf(0.0, hit_marker - delta)
	ui.queue_redraw()
	if screen != SC.MATCH:
		return
	round_time -= delta
	if bomb_state == 2:
		bomb_timer -= delta
		if bomb_timer <= 0.0:
			finish_round(1, "БОМБА ВЗОРВАЛАСЬ")
			return

	var alive := [0, 0]
	for b in bots:
		if is_instance_valid(b) and b.alive:
			alive[b.team] += 1
	var p_alive: bool = player_node != null and player_node.health > 0
	if p_alive:
		alive[0] += 1
	if alive[1] == 0 and bomb_state != 2:
		finish_round(0, "ВРАГИ УНИЧТОЖЕНЫ")
		return
	if alive[0] == 0:
		finish_round(1, "КОМАНДА УБИТА")
		return
	if round_time <= 0.0:
		finish_round(1 if bomb_state == 2 else 0, "ВРЕМЯ ВЫШЛО")
		return

	# установка бомбы на точке A/B
	var m2: Dictionary = Maps3D.MAPS[map_idx]
	if p_alive and Input.is_action_pressed("plant") and bomb_state == 0:
		for k in ["a", "b"]:
			if Maps3D.p2v(m2[k]).distance_to(player_node.global_position) < 4.0:
				plant_site = k.to_upper()
				plant_progress += delta
				if plant_progress >= 3.0:
					bomb_state = 2
					bomb_pos = player_node.global_position
					bomb_timer = 40.0
					money += 300
					round_msg = "БОМБА УСТАНОВЛЕНА НА " + plant_site
					round_msg_t = 2.5
				break
	else:
		plant_progress = maxf(0.0, plant_progress - delta * 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		var sc: int = event.keycode
		if sc == KEY_F11:
			toggle_fullscreen()
			return
		if screen == SC.MATCH:
			if sc == KEY_ESCAPE:
				set_screen(SC.PAUSE)
			elif sc == KEY_B:
				set_screen(SC.BUY)
			elif sc == KEY_TAB:
				score_visible = true
			elif sc >= KEY_1 and sc <= KEY_4:
				buy_item(BUY_KEY[sc - KEY_1])
			return
		if screen == SC.BUY:
			if sc == KEY_B or sc == KEY_ESCAPE:
				set_screen(SC.MATCH)
			return
		if screen == SC.PAUSE:
			if sc == KEY_ESCAPE:
				set_screen(SC.MATCH)
			elif sc == KEY_M:
				ui_action(1)
			return
		if screen == SC.MENU and sc == KEY_ENTER:
			start_match(map_idx)
			return
		if screen == SC.RESULT:
			if sc == KEY_ENTER:
				start_match(map_idx)
			elif sc == KEY_ESCAPE:
				ui_action(1)
			return
	elif event is InputEventKey and not event.pressed and event.keycode == KEY_TAB:
		score_visible = false
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		if screen == SC.MATCH and player_node != null:
			handle_touch_input(event)


func touch_button_rects() -> Array:
	var W: float = ui.W
	var H: float = ui.H
	return [
		Rect2(W - 190, H - 230, 130, 130),  # ОГОНЬ
		Rect2(W - 320, H - 170, 96, 96),    # ПЕРЕЗАРЯДКА
		Rect2(W - 330, H - 285, 96, 86),    # ПРЫЖОК
		Rect2(W - 445, H - 185, 96, 86),    # ПРИСЕД
		Rect2(W - 120, 92, 96, 76),         # ЗАКУПКА
		Rect2(W - 70, 10, 60, 60)           # ПАУЗА
	]


func handle_touch_input(event: InputEvent) -> void:
	var p: Vector2 = event.position / ui.ui_scale
	var rects := touch_button_rects()
	if event is InputEventScreenTouch:
		if event.pressed:
			for i in range(rects.size()):
				if rects[i].has_point(p):
					touch_ids[event.index] = i
					match i:
						0: GlobalInput.touch_fire = true
						1: GlobalInput.touch_reload_pressed = true
						2:
							GlobalInput.touch_jump_pressed = true
							GlobalInput.touch_jump_held = true
						3: GlobalInput.touch_crouch = not GlobalInput.touch_crouch
						4: set_screen(SC.BUY)
						5: set_screen(SC.PAUSE)
					return
			if p.x < ui.W * 0.48:
				touch_ids[event.index] = -1  # левый стик
				stick_center = p
				stick_l = Vector2.ZERO
				GlobalInput.touch_move = Vector2.ZERO
			else:
				touch_ids[event.index] = -2  # обзор
				last_look_pos = event.position
		else:
			var id = touch_ids.get(event.index, null)
			if id == 0:
				GlobalInput.touch_fire = false
			elif id == 2:
				GlobalInput.touch_jump_held = false
			elif id == -1:
				stick_l = Vector2.ZERO
				GlobalInput.touch_move = Vector2.ZERO
			touch_ids.erase(event.index)
	elif event is InputEventScreenDrag:
		var id = touch_ids.get(event.index, null)
		if id == -1:
			stick_l = (p - stick_center) / 85.0
			if stick_l.length() > 1.0:
				stick_l = stick_l.normalized()
			GlobalInput.touch_move = stick_l
			if stick_l.length() > 0.65:
				GlobalInput.touch_sprint = true
			else:
				GlobalInput.touch_sprint = false
		elif id == -2:
			touch_look += event.position - last_look_pos
			last_look_pos = event.position


func _physics_process(_delta: float) -> void:
	if screen == SC.MATCH and player_node != null and touch_look != Vector2.ZERO:
		var sens: float = Settings.MOUSE_SENSITIVITY * 1.5
		player_node.rotation_input = -touch_look.x * sens
		player_node.tilt_input = -touch_look.y * sens
		touch_look = Vector2.ZERO
