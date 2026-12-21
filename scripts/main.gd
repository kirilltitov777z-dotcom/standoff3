extends Node2D

# STANDOFF 3 — некоммерческий фан-проект.
# Оригинальные карты, процедурная графика через _draw. Godot 3.5, только update().

enum SC { MENU, MATCH, BUY, KNIVES, SKINS, CUSTOM, SETTINGS, LAN, PAUSE, RESULT }

const VERSION = "v0.1.0"
const PORT = 7766

var screen = SC.MENU
var return_screen = SC.MENU
var vp = Vector2(1280, 720)
var off = Vector2(0, 0)
var cam = Vector2(0, 0)
var shake = 0.0
var clock = 0.0
var font_ok = false
var fonts = {}

var hover = -1
var menu_rects = []
var MENU_ITEMS = [
	"ИГРАТЬ", "ПРОТИВ БОТОВ", "ПО LAN", "ЗАКУПКА", "НОЖИ",
	"СКИНЫ", "КАСТОМИЗАЦИЯ", "НАСТРОЙКИ", "ВЫХОД"
]

var settings = {"shaders": true, "shadows": true, "sens": 0.35, "bots": 1}
var layout_buttons = []

var secret_seq = ""
var secret_on = false
var secret_shown = false
var secret_match_msg = false
var secret_silhouette = 0.0

var map_list = []
var map_index = 0
var actors = []
var player = null
var round_no = 1
var score = [0, 0]
var round_time = 100.0
var phase = 0
var bomb_state = 0
var bomb_pos = Vector2(0, 0)
var bomb_timer = 0.0
var plant_progress = 0.0
var defuse_progress = 0.0
var round_msg = ""
var round_msg_t = 0.0
var money = 800
var score_visible = false
var killfeed = []

var buy_items = []
var buy_rects = []
var knives = []
var knife_index = 0
var inspect_t = 0.0
var skins = []
var skin_index = 0

var net_state = 0
var net_ip = "127.0.0.1"
var net_players = []
var peer = null

var cfg = ConfigFile.new()


func _ready():
	var f = File.new()
	font_ok = f.file_exists("res://assets/DejaVuSans.ttf")
	randomize()
	build_maps()
	build_items()
	build_layout()
	load_cfg()
	menu_layout()
	get_tree().connect("network_peer_connected", self, "_peer_connected")
	get_tree().connect("network_peer_disconnected", self, "_peer_disconnected")
	get_tree().connect("connected_to_server", self, "_connected_ok")
	get_tree().connect("server_disconnected", self, "_server_disconnected")


func F(sz):
	sz = int(clamp(sz, 8, 80))
	if fonts.has(sz):
		return fonts[sz]
	var f = DynamicFont.new()
	if font_ok:
		f.font_data = load("res://assets/DejaVuSans.ttf")
	f.size = sz
	fonts[sz] = f
	return f


func txt(pos, s, sz, col, align_mode=0):
	var str_s = str(s)
	var f = F(sz)
	var x = pos.x
	if align_mode == 1:
		x -= f.get_string_size(str_s).x * 0.5
	elif align_mode == 2:
		x -= f.get_string_size(str_s).x
	draw_string(f, Vector2(x, pos.y), str_s, col)


func ink():
	return Color(0.08, 0.10, 0.12)


func sand():
	return Color(0.86, 0.78, 0.60)


func rr(x, y, w, h, rad, col):
	var r = min(rad, min(w * 0.5, h * 0.5))
	draw_rect(Rect2(x + r, y, w - r * 2.0, h), col)
	draw_rect(Rect2(x, y + r, w, h - r * 2.0), col)
	draw_circle(Vector2(x + r, y + r), r, col)
	draw_circle(Vector2(x + w - r, y + r), r, col)
	draw_circle(Vector2(x + r, y + h - r), r, col)
	draw_circle(Vector2(x + w - r, y + h - r), r, col)


func cbox(x, y, w, h, rad, fill, border):
	rr(x - 4, y - 4, w + 8, h + 8, rad + 4, border)
	rr(x, y, w, h, rad, fill)


func star(x, y, radius, points, col):
	var v = PoolVector2Array()
	for i in range(points * 2):
		var a = -PI * 0.5 + float(i) * PI / float(points)
		var r = radius if i % 2 == 0 else radius * 0.45
		v.append(Vector2(x + cos(a) * r, y + sin(a) * r))
	draw_polygon(v, PoolColorArray([col]))


# ---------------- карты (оригинальная геометрия) ----------------

func build_maps():
	# t: 0 = сплошная стена, 1 = ящик, 2 = низкое укрытие, 3 = арка/колонна
	map_list = [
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


func build_items():
	buy_items = [
		{"n": "ПИСТОЛЕТ", "p": 200, "dmg": 26, "rate": 0.22, "mag": 15, "kind": 0},
		{"n": "СМГ", "p": 1250, "dmg": 19, "rate": 0.09, "mag": 30, "kind": 1},
		{"n": "ВИНТОВКА", "p": 2700, "dmg": 34, "rate": 0.11, "mag": 30, "kind": 2},
		{"n": "AWP", "p": 4750, "dmg": 95, "rate": 1.15, "mag": 5, "kind": 3},
		{"n": "БРОНЯ", "p": 650, "kind": 4},
		{"n": "ШЛЕМ", "p": 350, "kind": 5},
		{"n": "ГРАНАТА", "p": 300, "kind": 6},
		{"n": "ДЫМ", "p": 300, "kind": 7},
		{"n": "ФЛЕШКА", "p": 200, "kind": 8}
	]
	knives = [
		{"n": "КИНЖАЛ", "p": 0}, {"n": "МАЧЕТЕ", "p": 900},
		{"n": "БАБОЧКА", "p": 1400}, {"n": "ШТЫК", "p": 700},
		{"n": "ТОПОРИК", "p": 1100}, {"n": "КАТАНА", "p": 2200}
	]
	skins = [
		{"n": "ПЕСОК", "r": "ОБЫЧНЫЙ", "a": Color(0.84, 0.76, 0.58), "b": Color(0.45, 0.38, 0.27)},
		{"n": "КАМУФЛЯЖ", "r": "ПРОМО", "a": Color(0.38, 0.45, 0.30), "b": Color(0.22, 0.27, 0.18)},
		{"n": "НОЧЬ", "r": "РЕДКИЙ", "a": Color(0.16, 0.19, 0.28), "b": Color(0.06, 0.08, 0.13)},
		{"n": "ЛЁД", "r": "МИФ", "a": Color(0.62, 0.76, 0.86), "b": Color(0.34, 0.48, 0.60)}
	]


func load_cfg():
	var path = "user://standoff3.cfg"
	if cfg.load(path) != OK:
		return
	settings["shaders"] = bool(cfg.get_value("opt", "shaders", true))
	settings["shadows"] = bool(cfg.get_value("opt", "shadows", true))
	settings["sens"] = float(cfg.get_value("opt", "sens", 0.35))
	settings["bots"] = int(cfg.get_value("opt", "bots", 1))
	skin_index = int(cfg.get_value("game", "skin", 0))
	knife_index = int(cfg.get_value("game", "knife", 0))
	var arr = cfg.get_value("custom", "buttons", [])
	if arr != null and arr.size() > 0:
		layout_buttons = arr
	secret_shown = bool(cfg.get_value("game", "secret", false))


func save_cfg():
	cfg.set_value("opt", "shaders", settings["shaders"])
	cfg.set_value("opt", "shadows", settings["shadows"])
	cfg.set_value("opt", "sens", settings["sens"])
	cfg.set_value("opt", "bots", settings["bots"])
	cfg.set_value("game", "skin", skin_index)
	cfg.set_value("game", "knife", knife_index)
	cfg.set_value("game", "secret", secret_shown)
	cfg.set_value("custom", "buttons", layout_buttons)
	cfg.save("user://standoff3.cfg")


func build_layout():
	var defaults = [
		{"id": "fire", "label": "ОГОНЬ", "x": 1080, "y": 520, "s": 96, "a": 0.75, "c": 0},
		{"id": "reload", "label": "R", "x": 1150, "y": 400, "s": 62, "a": 0.70, "c": 1},
		{"id": "buy", "label": "B", "x": 1050, "y": 300, "s": 62, "a": 0.70, "c": 2},
		{"id": "pause", "label": "II", "x": 1210, "y": 40, "s": 56, "a": 0.65, "c": 3},
		{"id": "bomb", "label": "E", "x": 900, "y": 420, "s": 62, "a": 0.70, "c": 0}
	]
	if layout_buttons.size() == 0:
		layout_buttons = defaults


func menu_layout():
	menu_rects = []
	var x = 660
	var y = 168
	for i in range(MENU_ITEMS.size()):
		menu_rects.append(Rect2(x, y + i * 58, 540, 50))


func _resized():
	vp = get_viewport().size
	off = (vp - Vector2(1280, 720)) * 0.5
	off.x = max(0.0, off.x)
	off.y = max(0.0, off.y)
	menu_layout()
	update()


func set_screen(s):
	return_screen = screen
	screen = s
	if s == SC.BUY or s == SC.KNIVES or s == SC.SKINS or s == SC.CUSTOM or s == SC.SETTINGS or s == SC.LAN:
		return_screen = SC.MENU
	update()


# ---------------- матч ----------------

func start_match(with_bots):
	map_index = 0 if with_bots else int(randf() * 2.0)
	score = [0, 0]
	round_no = 1
	money = 800
	secret_match_msg = false
	secret_silhouette = 0.0
	killfeed = []
	start_round()


func start_round():
	var m = map_list[map_index]
	actors = []
	player = {
		"pos": m["spawn0"] + Vector2(randf() * 60, randf() * 60), "aim": 0.0,
		"team": 0, "hp": 100, "armor": 0, "helmet": false, "alive": true,
		"bot": false, "name": "ИГРОК", "weapon": 2, "ammo": 30, "reserve": 90,
		"cd": 0.0, "reload": 0.0, "wp": 0, "think": 0.0, "target": null,
		"bomb": false, "kills": 0, "net_id": 1
	}
	actors.append(player)
	for i in range(9):
		var team = 0 if i < 4 else 1
		var b = {
			"pos": (m["spawn0"] if team == 0 else m["spawn1"]) + Vector2(randf() * 120 - 60, randf() * 120 - 60),
			"aim": 0.0, "team": team, "hp": 100, "armor": 0, "helmet": false,
			"alive": true, "bot": true,
			"name": "BOT " + str(i + 1), "weapon": 2 if i % 3 != 0 else 0,
			"ammo": 30, "reserve": 90, "cd": 0.0, "reload": 0.0,
			"wp": int(randf() * 6.0), "think": randf(), "target": null,
			"bomb": i == 9, "kills": 0, "net_id": i + 2
		}
		actors.append(b)
	round_time = 100.0
	phase = 0
	bomb_state = 0
	bomb_pos = Vector2(0, 0)
	bomb_timer = 0.0
	plant_progress = 0.0
	defuse_progress = 0.0
	round_msg = "РАУНД " + str(round_no)
	round_msg_t = 2.0
	cam = player["pos"].copy()
	screen = SC.MATCH


func wall_rect(w):
	return Rect2(w[0], w[1], w[2], w[3])


func solid_at(p):
	var m = map_list[map_index]
	for w in m["walls"]:
		if w[4] == 0 or w[4] == 1:
			if wall_rect(w).has_point(p):
				return true
	return false


func blocked_at(p):
	var m = map_list[map_index]
	for w in m["walls"]:
		if wall_rect(w).has_point(p):
			return true
	return false


func move_actor(a, step):
	var dx = Vector2(step.x, 0)
	if not solid_at(a["pos"] + dx):
		a["pos"] += dx
	var dy = Vector2(0, step.y)
	if not solid_at(a["pos"] + dy):
		a["pos"] += dy
	var m = map_list[map_index]
	var s = m["size"]
	a["pos"].x = clamp(a["pos"].x, 34.0, s.x - 34.0)
	a["pos"].y = clamp(a["pos"].y, 34.0, s.y - 34.0)


func los(a, b):
	var d = b - a
	var dist = d.length()
	if dist < 1.0:
		return true
	var steps = int(dist / 14.0)
	for i in range(1, steps):
		var p = a + d * (float(i) / float(steps))
		if blocked_at(p):
			return false
	return true


func nearest_enemy(a):
	var best = null
	var bd = 1.0e9
	for o in actors:
		if o == a or not o["alive"] or o["team"] == a["team"]:
			continue
		var d = a["pos"].distance_to(o["pos"])
		if d < bd and los(a["pos"], o["pos"]):
			bd = d
			best = o
	return best


func shoot( shooter, target ):
	if shooter["cd"] > 0.0 or shooter["reload"] > 0.0:
		return
	if shooter["ammo"] <= 0:
		shooter["reload"] = 1.7
		return
	shooter["ammo"] -= 1
	shooter["cd"] = buy_items[shooter["weapon"]]["rate"]
	var hit = false
	if los(shooter["pos"], target["pos"]):
		var d = shooter["pos"].distance_to(target["pos"])
		var spread = clamp(d / 900.0, 0.03, 0.35)
		if shooter["bot"]:
			var diff = float(settings["bots"])
			spread *= 1.4 - diff * 0.35
		if randf() > spread:
			hit = true
	if hit:
		var dmg = buy_items[shooter["weapon"]]["dmg"]
		if target["helmet"] and randf() < 0.4:
			dmg = int(dmg * 0.65)
		if target["armor"] > 0:
			target["armor"] = max(0, target["armor"] - int(dmg * 0.5))
			dmg = int(dmg * 0.6)
		target["hp"] -= dmg
		burst_pos(target["pos"], Color(0.85, 0.25, 0.20), 8)
		if target["hp"] <= 0:
			target["alive"] = false
			shooter["kills"] += 1
			if shooter == player:
				money += 200
				add_feed(shooter["name"] + " > " + target["name"])
			if target["bomb"] and bomb_state == 1:
				bomb_state = 0
	burst_pos(shooter["pos"] + Vector2(cos(shooter["aim"]), sin(shooter["aim"])) * 24, Color(1.0, 0.85, 0.35), 4)


func burst_pos(p, col, n):
	for i in range(n):
		var a = randf() * TAU
		var sp = 40.0 + randf() * 120.0
		particles.append({"p": p.copy(), "v": Vector2(cos(a), sin(a)) * sp, "t": 0.0, "life": 0.35 + randf() * 0.4, "c": col})


func add_feed(s):
	killfeed.append({"s": s, "t": 3.0})
	if killfeed.size() > 4:
		killfeed.remove(0)


func update_bots(delta):
	var m = map_list[map_index]
	var diff = float(settings["bots"])
	for a in actors:
		if not a["alive"] or not a["bot"]:
			continue
		a["cd"] = max(0.0, a["cd"] - delta)
		if a["reload"] > 0.0:
			a["reload"] -= delta
			if a["reload"] <= 0.0:
				a["ammo"] = buy_items[a["weapon"]]["mag"]
				a["reserve"] -= 1
		a["think"] -= delta
		var enemy = nearest_enemy(a)
		if enemy != null:
			var d = a["pos"].distance_to(enemy["pos"])
			a["aim"] = (enemy["pos"] - a["pos"]).angle()
			if d < 640 and a["think"] <= 0.0:
				shoot(a, enemy)
				a["think"] = (0.9 - diff * 0.2) + randf() * 0.6
			if d < 180 and a["weapon"] != 3:
				move_actor(a, -(enemy["pos"] - a["pos"]).normalized() * 60.0 * delta)
			continue
		if a["think"] <= 0.0:
			a["think"] = 0.7 + randf()
			a["wp"] = (a["wp"] + 1 + int(randf() * 3.0)) % m["wp"].size()
		var goal = m["wp"][a["wp"]]
		if a["bomb"] and bomb_state == 0:
			goal = m["a"] if a["team"] == 1 else m["b"]
		var dir = (goal - a["pos"]).normalized()
		a["aim"] = dir.angle()
		move_actor(a, dir * (62.0 + diff * 18.0) * delta)


func update_bomb(delta):
	var m = map_list[map_index]
	var near = false
	if player["alive"]:
		if bomb_state == 0 and player["bomb"]:
			near = player["pos"].distance_to(m["a"]) < 90 or player["pos"].distance_to(m["b"]) < 90
		if near and Input.is_key_pressed(KEY_E):
			plant_progress += delta
			if plant_progress >= 3.0:
				bomb_state = 2
				bomb_pos = player["pos"].copy()
				bomb_timer = 42.0
				player["bomb"] = false
				round_msg = "БОМБА УСТАНОВЛЕНА"
				round_msg_t = 2.5
				money += 300
		elif bomb_state == 2 and player["team"] == 0 and player["pos"].distance_to(bomb_pos) < 70:
			defuse_progress += delta
			if defuse_progress >= 5.0:
				end_round(0, "БОМБА ОБЕЗВРЕЖЕНА")
	else:
		plant_progress = 0.0
	for a in actors:
		if not a["alive"] or not a["bot"]:
			continue
		if bomb_state == 0 and a["bomb"] and a["team"] == 1:
			if a["pos"].distance_to(m["a"]) < 100 or a["pos"].distance_to(m["b"]) < 100:
				plant_progress += delta * 0.6
				if plant_progress >= 3.0:
					bomb_state = 2
					bomb_pos = a["pos"].copy()
					bomb_timer = 42.0
					a["bomb"] = false
		if bomb_state == 2 and a["team"] == 0 and a["pos"].distance_to(bomb_pos) < 70:
			defuse_progress += delta * 0.4
			if defuse_progress >= 5.0:
				end_round(0, "БОМБА ОБЕЗВРЕЖЕНА")
	if bomb_state == 2:
		bomb_timer -= delta
		if bomb_timer <= 0.0:
			end_round(1, "ВЗРЫВ")


func end_round(winner, reason):
	if screen != SC.MATCH:
		return
	score[winner] += 1
	round_msg = reason
	round_msg_t = 3.0
	money += 1400 if winner == 0 else 800
	if score[winner] >= 6:
		screen = SC.RESULT
		round_msg = ("ПОБЕДА" if winner == 0 else "ПОРАЖЕНИЕ") + " · " + str(score[0]) + ":" + str(score[1])
		save_cfg()
	else:
		round_no += 1
		start_round()


func update_match(delta):
	var m = map_list[map_index]
	score_visible = Input.is_key_pressed(KEY_TAB)
	if screen != SC.MATCH:
		return
	player["cd"] = max(0.0, player["cd"] - delta)
	if player["reload"] > 0.0:
		player["reload"] -= delta
		if player["reload"] <= 0.0:
			player["ammo"] = buy_items[player["weapon"]]["mag"]
			player["reserve"] -= 1

	var mv = Vector2.ZERO
	if Input.is_key_pressed(KEY_W): mv.y -= 1
	if Input.is_key_pressed(KEY_S): mv.y += 1
	if Input.is_key_pressed(KEY_A): mv.x -= 1
	if Input.is_key_pressed(KEY_D): mv.x += 1
	if stick_l != Vector2.ZERO: mv = stick_l
	if mv.length() > 1.0: mv = mv.normalized()
	if player["alive"]:
		move_actor(player, mv * 190.0 * delta)

	if stick_r != Vector2.ZERO and stick_r.length() > 0.2:
		player["aim"] = stick_r.angle()
	else:
		var mp = get_global_mouse_position() - off + cam
		player["aim"] = (mp - player["pos"]).angle()

	if fire_touch or Input.is_mouse_button_pressed(BUTTON_LEFT):
		if player["alive"]:
			var enemy = nearest_enemy(player)
			if enemy != null:
				shoot(player, enemy)
			else:
				shoot_in_air(player)

	update_bots(delta)
	update_bomb(delta)
	if screen != SC.MATCH:
		return

	for a in actors:
		if a["alive"] and a["ammo"] <= 0 and a["reload"] <= 0.0:
			a["reload"] = 1.7

	var alive = [0, 0]
	for a in actors:
		if a["alive"]:
			alive[a["team"]] += 1
	if alive[1] == 0 and bomb_state != 2:
		end_round(0, "ВРАГИ УНИЧТОЖЕНЫ")
		return
	if alive[0] == 0:
		end_round(1, "КОМАНДА УБИТА")
		return
	round_time -= delta
	if round_time <= 0.0:
		end_round(1 if bomb_state == 2 else 0, "ВРЕМЯ ВЫШЛО")

	if not secret_match_msg and secret_on and randf() < 0.0012:
		secret_match_msg = true
		round_msg = "timofei-Koing следит за раундом"
		round_msg_t = 3.5
	if secret_on and randf() < 0.003:
		secret_silhouette = 2.0
	secret_silhouette = max(0.0, secret_silhouette - delta)

	cam += (player["pos"] - cam) * min(1.0, delta * 5.0)
	var cs = Vector2(1280, 720) * 0.5
	var lim = m["size"] - cs
	cam.x = clamp(cam.x, cs.x, max(cs.x, lim.x))
	cam.y = clamp(cam.y, cs.y, max(cs.y, lim.y))
	shake = max(0.0, shake - delta * 24.0)

	if net_state != 0 and peer != null:
		rpc_unreliable("net_move", player["pos"].x, player["pos"].y, player["aim"])


func shoot_in_air(a):
	if a["cd"] > 0.0 or a["reload"] > 0.0 or a["ammo"] <= 0:
		return
	a["ammo"] -= 1
	a["cd"] = buy_items[a["weapon"]]["rate"]
	burst_pos(a["pos"] + Vector2(cos(a["aim"]), sin(a["aim"])) * 25, Color(1.0, 0.85, 0.35), 3)


remote func net_move(x, y, a):
	var id = get_tree().get_rpc_sender_id()
	for o in actors:
		if o["net_id"] == id:
			o["pos"] = Vector2(x, y)
			o["aim"] = a
			return
	var o = {"pos": Vector2(x, y), "aim": a, "team": 1, "hp": 100, "alive": true,
		"bot": false, "name": "LAN " + str(id), "weapon": 2, "ammo": 30,
		"reserve": 90, "cd": 0.0, "reload": 0.0, "wp": 0, "think": 0.0,
		"target": null, "bomb": false, "kills": 0, "net_id": id}
	actors.append(o)


var stick_l = Vector2.ZERO
var stick_r = Vector2.ZERO
var fire_touch = false
var touch_ids = {}
var particles = []
var floaters = []
var drag_btn = -1
var lan_typing = false

func layout_screens():
	buy_rects = []
	var x = 90
	var y = 170
	for i in range(buy_items.size()):
		var col = i % 3
		var row = i / 3
		buy_rects.append(Rect2(x + col * 370, y + row * 120, 340, 100))


func _draw():
	var d = off + Vector2(sin(clock * 31.0) * shake, cos(clock * 27.0) * shake)
	draw_rect(Rect2(0, 0, vp.x, vp.y), ink())
	draw_set_transform(d, 0, Vector2(1, 1))
	match screen:
		SC.MENU: draw_menu()
		SC.MATCH: draw_match()
		SC.BUY: draw_buy()
		SC.KNIVES: draw_knives()
		SC.SKINS: draw_skins()
		SC.CUSTOM: draw_custom()
		SC.SETTINGS: draw_settings()
		SC.LAN: draw_lan()
		SC.PAUSE: draw_pause()
		SC.RESULT: draw_result()
	draw_set_transform(d, 0, Vector2(1, 1))
	if secret_on:
		draw_secret()


func draw_menu():
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.07, 0.09, 0.11))
	for i in range(16):
		draw_line(Vector2(float(i) * 90 - 200, 720), Vector2(float(i) * 90 + 260, 0), Color(0.16, 0.19, 0.21, 0.35), 2.0, true)
	draw_rect(Rect2(620, 0, 660, 720), Color(0.09, 0.11, 0.13))
	draw_line(Vector2(620, 0), Vector2(620, 720), Color(0.45, 0.48, 0.42, 0.6), 3.0, true)
	draw_operator(150, 360)

	txt(Vector2(660, 74), "STANDOFF 3", 52, Color(0.92, 0.91, 0.82))
	txt(Vector2(662, 132), "ТАКТИЧЕСКИЙ ФАН-ПРОЕКТ", 18, Color(0.60, 0.64, 0.60))
	for i in range(MENU_ITEMS.size()):
		var r = menu_rects[i]
		var on = hover == i
		var fill = Color(0.18, 0.21, 0.22) if not on else Color(0.36, 0.38, 0.31)
		cbox(r.position.x, r.position.y, r.size.x, r.size.y, 6, fill, ink() if not on else Color(0.86, 0.78, 0.45))
		var tx = r.position.x + 22
		txt(Vector2(tx, r.position.y + 13), MENU_ITEMS[i], 23, Color(1, 1, 1) if on else Color(0.68, 0.71, 0.68))
		if on:
			draw_rect(Rect2(r.position.x - 12, r.position.y + 18, 6, 14), Color(0.90, 0.78, 0.38))
	txt(Vector2(24, 686), VERSION + "   FAN PROJECT", 16, Color(0.55, 0.58, 0.56))
	txt(Vector2(660, 686), "НЕ СВЯЗАН С STANDOFF И CS", 14, Color(0.45, 0.48, 0.46))


func draw_operator(x, y):
	var b = sin(clock * 1.8) * 3.0
	var c = Color(0.32, 0.36, 0.30)
	var dark = Color(0.12, 0.15, 0.14)
	var skin = Color(0.72, 0.58, 0.44)
	draw_circle(Vector2(x, y + 250 + b), 130, Color(0, 0, 0, 0.25))
	# ноги
	cbox(x - 66, y + 92 + b, 54, 170, 12, c, dark)
	cbox(x + 12, y + 92 + b, 54, 170, 12, c, dark)
	cbox(x - 74, y + 250 + b, 70, 28, 8, dark, dark)
	cbox(x + 8, y + 250 + b, 70, 28, 8, dark, dark)
	# броня и разгрузка
	cbox(x - 82, y - 60 + b, 164, 170, 18, c, dark)
	cbox(x - 70, y - 30 + b, 140, 60, 10, Color(0.40, 0.43, 0.35), dark)
	for i in range(3):
		draw_rect(Rect2(x - 58 + i * 42, y - 20 + b, 30, 40), Color(0.24, 0.27, 0.22))
	# руки
	cbox(x - 112, y - 30 + b, 40, 120, 12, c, dark)
	cbox(x + 72, y - 30 + b, 40, 120, 12, c, dark)
	# шея и голова
	draw_rect(Rect2(x - 18, y - 92 + b, 36, 40), skin)
	draw_circle(Vector2(x, y - 120 + b), 42, skin)
	# шлем
	rr(x - 48, y - 168 + b, 96, 66, 24, Color(0.18, 0.21, 0.19))
	draw_rect(Rect2(x - 54, y - 112 + b, 108, 14), Color(0.13, 0.16, 0.14))
	draw_rect(Rect2(x - 30, y - 136 + b, 60, 12), Color(0.09, 0.11, 0.10))
	draw_circle(Vector2(x - 16, y - 120 + b), 4, Color(0.80, 0.83, 0.72))
	draw_circle(Vector2(x + 16, y - 120 + b), 4, Color(0.80, 0.83, 0.72))
	# винтовка
	var gx = x + 10
	var gy = y + 10 + b
	draw_line(Vector2(gx - 96, gy), Vector2(gx + 110, gy - 8), dark, 12, true)
	draw_line(Vector2(gx + 40, gy - 6), Vector2(gx + 66, gy - 30), Color(0.18, 0.20, 0.18), 8, true)
	draw_rect(Rect2(gx - 30, gy + 8, 40, 26), Color(0.20, 0.22, 0.19))
	draw_line(Vector2(gx + 110, gy - 8), Vector2(gx + 150, gy - 10), Color(0.16, 0.18, 0.16), 6, true)


func draw_match():
	var m = map_list[map_index]
	var desert = m["theme"] == "desert"
	var floor_col = Color(0.74, 0.66, 0.50) if desert else Color(0.40, 0.43, 0.45)
	var wall_col = Color(0.86, 0.80, 0.65) if desert else Color(0.56, 0.58, 0.58)
	var crate_col = Color(0.58, 0.46, 0.30) if desert else Color(0.42, 0.34, 0.26)
	var edge = Color(0.28, 0.25, 0.20) if desert else Color(0.20, 0.22, 0.22)

	draw_set_transform(Vector2(off.x - cam.x, off.y - cam.y), 0, Vector2(1, 1))
	draw_rect(Rect2(0, 0, m["size"].x, m["size"].y), floor_col)
	for i in range(0, int(m["size"].x), 80):
		draw_line(Vector2(i, 0), Vector2(i, m["size"].y), Color(1, 1, 1, 0.05), 1.0, true)
	for i in range(0, int(m["size"].y), 80):
		draw_line(Vector2(0, i), Vector2(m["size"].x, i), Color(0, 0, 0, 0.05), 1.0, true)

	for w in m["walls"]:
		var r = wall_rect(w)
		var col = wall_col
		if w[4] == 1:
			col = crate_col
			draw_rect(r, col)
			draw_line(r.position, Vector2(r.end.x, r.end.y), edge, 3.0, true)
			draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), edge, 3.0, true)
		elif w[4] == 2:
			col = crate_col.lightened(0.08)
			draw_rect(r, col)
			draw_line(Vector2(r.position.x, r.end.y), r.end, edge, 3.0, true)
		else:
			draw_rect(r, col)
			if settings["shadows"]:
				draw_rect(Rect2(r.position.x + 6, r.end.y, r.size.x, 8), Color(0, 0, 0, 0.16))
			draw_line(Vector2(r.end.x, r.position.y), r.end, edge, 2.0, true)
		draw_rect(r, Color(0, 0, 0, 0.10), false, 2.0)

	for s in [m["a"], m["b"]]:
		draw_circle(s, 58, Color(0.82, 0.25, 0.18, 0.16))
		draw_arc(s, 58, 0, TAU, 28, Color(0.82, 0.25, 0.18, 0.7), 3.0, true)
		txt(s + Vector2(-12, -18), "A" if s == m["a"] else "B", 30, Color(0.86, 0.30, 0.22))
	if bomb_state == 2:
		draw_circle(bomb_pos, 24, Color(0.10, 0.10, 0.10))
		draw_arc(bomb_pos, 30 + sin(clock * 8.0) * 4, 0, TAU, 20, Color(0.90, 0.25, 0.20), 3.0, true)

	for p in particles:
		var k = clamp(1.0 - p["t"] / p["life"], 0.0, 1.0)
		draw_circle(p["p"], 3.5 * k, Color(p["c"].r, p["c"].g, p["c"].b, k))

	for a in actors:
		if not a["alive"]:
			draw_circle(a["pos"], 16, Color(0.30, 0.20, 0.18, 0.5))
			continue
		var ac = Color(0.38, 0.58, 0.82) if a["team"] == 0 else Color(0.84, 0.36, 0.30)
		if a == player:
			ac = Color(0.42, 0.86, 0.56)
		draw_circle(a["pos"] + Vector2(0, 4), 18, Color(0, 0, 0, 0.22))
		draw_circle(a["pos"], 16, ac)
		draw_arc(a["pos"], 16, 0, TAU, 20, ink(), 2.0, true)
		var aim = Vector2(cos(a["aim"]), sin(a["aim"])) * 26
		draw_line(a["pos"], a["pos"] + aim, ink(), 4.0, true)
		if a["bomb"]:
			star(a["pos"].x, a["pos"].y - 28, 8, 4, Color(0.90, 0.25, 0.20))
		draw_rect(Rect2(a["pos"] - Vector2(20, -26), Vector2(40, 5)), Color(0.10, 0.10, 0.10))
		draw_rect(Rect2(a["pos"] - Vector2(20, -26), Vector2(40.0 * clamp(a["hp"] / 100.0, 0, 1), 5)), Color(0.35, 0.85, 0.45))
		if secret_silhouette > 0.0 and a["team"] == 1 and a["bot"]:
			draw_circle(a["pos"] + Vector2(18, -10), 22, Color(0.05, 0.05, 0.07, 0.6))

	draw_set_transform(off, 0, Vector2(1, 1))
	draw_hud(m)


func draw_hud(m):
	# верхушка
	draw_rect(Rect2(off.x + 380, off.y + 8, 520, 62), Color(0.05, 0.06, 0.07, 0.75))
	txt(Vector2(off.x + 470, off.y + 22), str(score[0]) + "   :   " + str(score[1]), 32, Color(0.95, 0.92, 0.80), 1)
	txt(Vector2(off.x + 690, off.y + 28), "%02d:%02d" % [int(round_time) / 60, int(round_time) % 60], 26, Color(0.95, 0.92, 0.80), 1)
	txt(Vector2(off.x + 24, off.y + 16), "$ " + str(money), 28, Color(0.72, 0.86, 0.52))
	txt(Vector2(off.x + 24, off.y + 50), str(weapon_name()), 20, Color(0.86, 0.84, 0.76))
	txt(Vector2(off.x + 1230, off.y + 16), str(player["ammo"]) + "/" + str(player["reserve"]), 26, Color(0.92, 0.90, 0.82), 2)

	# миникарта
	var mx = off.x + 1000
	var my = off.y + 84
	var mw = 250
	var mh = 180
	var sc = min(mw / m["size"].x, mh / m["size"].y)
	var w2 = m["size"].x * sc
	var h2 = m["size"].y * sc
	draw_rect(Rect2(mx - 4, my - 4, w2 + 8, h2 + 8), Color(0.05, 0.06, 0.07, 0.7))
	draw_rect(Rect2(mx, my, w2, h2), Color(0.32, 0.34, 0.30, 0.8))
	for w in m["walls"]:
		var r = wall_rect(w)
		draw_rect(Rect2(mx + r.position.x * sc, my + r.position.y * sc, max(1.0, r.size.x * sc), max(1.0, r.size.y * sc)), Color(0.64, 0.64, 0.58))
	for s in [m["a"], m["b"]]:
		draw_circle(Vector2(mx + s.x * sc, my + s.y * sc), 5, Color(0.86, 0.28, 0.20))
	for a in actors:
		if not a["alive"]:
			continue
		var ac = Color(0.35, 0.75, 0.95) if a["team"] == 0 else Color(0.92, 0.32, 0.24)
		if a == player:
			ac = Color(0.45, 0.95, 0.55)
		draw_circle(Vector2(mx + a["pos"].x * sc, my + a["pos"].y * sc), 3.5, ac)

	if plant_progress > 0.0 and plant_progress < 3.0:
		txt(Vector2(off.x + 520, off.y + 300), "УСТАНОВКА " + str(int(plant_progress / 3.0 * 100.0)) + "%", 24, Color(0.95, 0.85, 0.35), 1)
	if defuse_progress > 0.0 and defuse_progress < 5.0:
		txt(Vector2(off.x + 520, off.y + 330), "ОБЕЗВРЕЖИВАНИЕ " + str(int(defuse_progress / 5.0 * 100.0)) + "%", 24, Color(0.55, 0.85, 0.95), 1)
	if round_msg_t > 0.0:
		txt(Vector2(off.x + 520, off.y + 200), round_msg, 40, Color(0.96, 0.90, 0.60), 1)
	for i in range(killfeed.size()):
		txt(Vector2(off.x + 30, off.y + 100 + i * 26), killfeed[i]["s"], 17, Color(0.90, 0.88, 0.80))

	if score_visible:
		draw_rect(Rect2(off.x + 340, off.y + 130, 600, 430), Color(0.05, 0.06, 0.07, 0.9))
		txt(Vector2(off.x + 380, off.y + 150), "СЧЁТ  " + str(score[0]) + " : " + str(score[1]), 30, Color(0.95, 0.90, 0.70))
		for i in range(actors.size()):
			var a = actors[i]
			var col = Color(0.60, 0.80, 0.95) if a["team"] == 0 else Color(0.95, 0.55, 0.45)
			txt(Vector2(off.x + 380, off.y + 200 + i * 24), a["name"] + "   " + str(a["kills"]), 19, col)

	draw_touch_controls()


func weapon_name():
	if player == null:
		return ""
	return buy_items[player["weapon"]]["n"]


func draw_touch_controls():
	for b in layout_buttons:
		var colarr = [Color(0.90, 0.85, 0.65), Color(0.55, 0.75, 0.90), Color(0.62, 0.85, 0.60), Color(0.90, 0.55, 0.50)]
		var c = colarr[int(b["c"]) % colarr.size()]
		c.a = float(b["a"])
		var s = float(b["s"])
		draw_circle(Vector2(off.x + b["x"], off.y + b["y"]), s * 0.5, c)
		draw_arc(Vector2(off.x + b["x"], off.y + b["y"]), s * 0.5, 0, TAU, 20, ink(), 3.0, true)
		txt(Vector2(off.x + b["x"], off.y + b["y"] - 10), b["label"], 16, ink(), 1)


func draw_buy():
	draw_rect(Rect2(off.x, off.y, 1280, 720), Color(0.06, 0.08, 0.09))
	txt(Vector2(off.x + 60, off.y + 50), "ЗАКУПКА   $" + str(money), 42, Color(0.92, 0.90, 0.78))
	for i in range(buy_items.size()):
		var r = buy_rects[i]
		var it = buy_items[i]
		var can = money >= it["p"]
		var fill = Color(0.20, 0.24, 0.23) if can else Color(0.13, 0.14, 0.14)
		var bd = Color(0.80, 0.74, 0.42) if can else Color(0.30, 0.31, 0.30)
		cbox(off.x + r.position.x, off.y + r.position.y, r.size.x, r.size.y, 8, fill, bd)
		var tc = Color(0.94, 0.93, 0.84) if can else Color(0.42, 0.43, 0.42)
		txt(Vector2(off.x + r.position.x + 16, off.y + r.position.y + 18), it["n"], 24, tc)
		txt(Vector2(off.x + r.position.x + 16, off.y + r.position.y + 56), "$" + str(it["p"]), 20, tc)
	txt(Vector2(off.x + 60, off.y + 660), "ESC — НАЗАД", 18, Color(0.60, 0.62, 0.58))


func draw_knives():
	draw_rect(Rect2(off.x, off.y, 1280, 720), Color(0.06, 0.08, 0.09))
	txt(Vector2(off.x + 60, off.y + 50), "НОЖИ", 42, Color(0.92, 0.90, 0.78))
	for i in range(knives.size()):
		var y = off.y + 150 + i * 74
		var sel = i == knife_index
		cbox(off.x + 60, y, 420, 62, 6, Color(0.22, 0.25, 0.23) if sel else Color(0.13, 0.15, 0.15), Color(0.84, 0.76, 0.40) if sel else Color(0.25, 0.27, 0.25))
		txt(Vector2(off.x + 80, y + 15), knives[i]["n"], 23, Color(0.94, 0.92, 0.82) if sel else Color(0.60, 0.62, 0.58))
	draw_knife(off.x + 870, off.y + 360, knife_index, inspect_t)
	txt(Vector2(off.x + 700, off.y + 610), "ОСМОТР — ПРОБЕЛ", 18, Color(0.65, 0.67, 0.62))
	txt(Vector2(off.x + 60, off.y + 660), "ESC — НАЗАД", 18, Color(0.60, 0.62, 0.58))


func draw_knife(x, y, idx, anim):
	var a = sin(anim * 2.0) * 0.7
	draw_set_transform(Vector2(x, y), a, Vector2(1, 1))
	var steel = Color(0.72, 0.75, 0.76)
	var dark = Color(0.16, 0.18, 0.17)
	if idx == 0:
		draw_polygon(PoolVector2Array([Vector2(-12, 70), Vector2(12, 70), Vector2(8, -20), Vector2(0, -90), Vector2(-8, -20)]), PoolColorArray([steel]))
		draw_rect(Rect2(-14, 60, 28, 70), dark)
	elif idx == 1:
		draw_polygon(PoolVector2Array([Vector2(-18, 40), Vector2(18, 40), Vector2(14, -70), Vector2(0, -120), Vector2(-14, -70)]), PoolColorArray([steel]))
		draw_rect(Rect2(-16, 30, 32, 90), dark)
	elif idx == 2:
		draw_polygon(PoolVector2Array([Vector2(-30, 0), Vector2(-6, -70), Vector2(0, -110), Vector2(6, -70), Vector2(30, 0), Vector2(6, 70), Vector2(-6, 70)]), PoolColorArray([steel]))
		draw_circle(Vector2(0, 0), 14, dark)
	elif idx == 3:
		draw_polygon(PoolVector2Array([Vector2(-10, 60), Vector2(10, 60), Vector2(7, -40), Vector2(0, -140), Vector2(-7, -40)]), PoolColorArray([steel]))
		draw_rect(Rect2(-16, 50, 32, 80), dark)
	elif idx == 4:
		draw_polygon(PoolVector2Array([Vector2(-30, -30), Vector2(30, -30), Vector2(22, -90), Vector2(0, -105), Vector2(-22, -90)]), PoolColorArray([steel]))
		draw_rect(Rect2(-12, -30, 24, 130), dark)
	else:
		draw_polygon(PoolVector2Array([Vector2(-14, 70), Vector2(14, 70), Vector2(10, -60), Vector2(0, -150), Vector2(-10, -60)]), PoolColorArray([steel]))
		draw_line(Vector2(0, -150), Vector2(0, 70), Color(0.42, 0.45, 0.46), 3.0, true)
		draw_rect(Rect2(-16, 60, 32, 80), dark)
	draw_set_transform(off, 0, Vector2(1, 1))


func draw_skins():
	draw_rect(Rect2(off.x, off.y, 1280, 720), Color(0.06, 0.08, 0.09))
	txt(Vector2(off.x + 60, off.y + 50), "СКИНЫ · ПРОЦЕДУРНЫЕ", 42, Color(0.92, 0.90, 0.78))
	for i in range(skins.size()):
		var s = skins[i]
		var x = off.x + 60 + i * 290
		var y = off.y + 160
		var sel = i == skin_index
		cbox(x, y, 260, 340, 10, Color(0.16, 0.18, 0.18) if sel else Color(0.10, 0.12, 0.12), s["a"] if sel else Color(0.25, 0.27, 0.25))
		draw_rect(Rect2(x + 20, y + 20, 220, 170), s["b"])
		for k in range(5):
			var px = x + 30 + k * 42
			draw_polygon(PoolVector2Array([Vector2(px, y + 40), Vector2(px + 26, y + 100), Vector2(px, y + 160), Vector2(px - 26, y + 100)]), PoolColorArray([s["a"]]))
		txt(Vector2(x + 20, y + 210), s["n"], 26, Color(0.94, 0.92, 0.82))
		txt(Vector2(x + 20, y + 250), s["r"], 18, s["a"])
	txt(Vector2(off.x + 60, off.y + 660), "БЕЗ РЕАЛЬНЫХ СКИНОВ ИЗ CS · ESC — НАЗАД", 18, Color(0.60, 0.62, 0.58))


func custom_rect(i):
	var b = layout_buttons[i]
	return Rect2(off.x + b["x"] - b["s"] * 0.5, off.y + b["y"] - b["s"] * 0.5, b["s"], b["s"])


func draw_custom():
	draw_rect(Rect2(off.x, off.y, 1280, 720), Color(0.06, 0.08, 0.09))
	txt(Vector2(off.x + 60, off.y + 40), "КАСТОМИЗАЦИЯ СЕНСОРА", 36, Color(0.92, 0.90, 0.78))
	txt(Vector2(off.x + 60, off.y + 620), "ТЯНИ КНОПКУ · РАЗМЕР -/+ · ПРОЗРАЧНОСТЬ -/+ · ЦВЕТ · СБРОС", 18, Color(0.65, 0.67, 0.62))
	for i in range(layout_buttons.size()):
		var r = custom_rect(i)
		var b = layout_buttons[i]
		var colarr = [Color(0.90, 0.85, 0.65), Color(0.55, 0.75, 0.90), Color(0.62, 0.85, 0.60), Color(0.90, 0.55, 0.50)]
		var c = colarr[int(b["c"]) % 4]
		c.a = float(b["a"])
		draw_circle(Vector2(off.x + b["x"], off.y + b["y"]), b["s"] * 0.5, c)
		txt(Vector2(off.x + b["x"], off.y + b["y"] - 10), b["label"], 16, ink(), 1)
	var bx = off.x + 60
	var by = off.y + 500
	var acts = ["РАЗМЕР -", "РАЗМЕР +", "ПРОЗР -", "ПРОЗР +", "ЦВЕТ", "СБРОС"]
	for i in range(acts.size()):
		var r = Rect2(bx + i * 170, by, 160, 56)
		cbox(r.position.x, r.position.y, r.size.x, r.size.y, 6, Color(0.18, 0.21, 0.20), Color(0.50, 0.52, 0.44))
		txt(r.position + Vector2(10, 16), acts[i], 18, Color(0.90, 0.89, 0.80))
	txt(Vector2(off.x + 60, off.y + 660), "ESC — НАЗАД (СОХРАНЯЕТСЯ)", 18, Color(0.60, 0.62, 0.58))


func draw_settings():
	draw_rect(Rect2(off.x, off.y, 1280, 720), Color(0.06, 0.08, 0.09))
	txt(Vector2(off.x + 60, off.y + 50), "НАСТРОЙКИ", 42, Color(0.92, 0.90, 0.78))
	var rows = [
		"ШЕЙДЕРЫ: " + ("ВКЛ" if settings["shaders"] else "ВЫКЛ"),
		"ТЕНИ: " + ("ВКЛ" if settings["shadows"] else "ВЫКЛ"),
		"ЧУВСТВИТЕЛЬНОСТЬ: " + str(settings["sens"]),
		"СЛОЖНОСТЬ БОТОВ: " + ["НОВИЧОК", "ОБЫЧНЫЙ", "ВЕТЕРАН"][int(settings["bots"]) - 1]
	]
	for i in range(rows.size()):
		var y = off.y + 170 + i * 90
		cbox(off.x + 60, y, 600, 70, 8, Color(0.16, 0.19, 0.18), Color(0.44, 0.46, 0.40))
		txt(Vector2(off.x + 84, y + 20), rows[i], 24, Color(0.92, 0.90, 0.80))
		txt(Vector2(off.x + 690, y + 20), "<   >", 24, Color(0.80, 0.76, 0.50))
	txt(Vector2(off.x + 60, off.y + 660), "ESC — НАЗАД", 18, Color(0.60, 0.62, 0.58))


func draw_lan():
	draw_rect(Rect2(off.x, off.y, 1280, 720), Color(0.06, 0.08, 0.09))
	txt(Vector2(off.x + 60, off.y + 50), "LAN-ЛОББИ", 42, Color(0.92, 0.90, 0.78))
	txt(Vector2(off.x + 60, off.y + 140), "IP: " + net_ip + ("" if not lan_typing else "_"), 30, Color(0.92, 0.90, 0.70))
	var acts = ["СОЗДАТЬ ЛОББИ", "ПОДКЛЮЧИТЬСЯ", "СТАРТ МАТЧА", "НАЗАД"]
	for i in range(acts.size()):
		var r = Rect2(off.x + 60, off.y + 220 + i * 80, 440, 64)
		cbox(r.position.x, r.position.y, r.size.x, r.size.y, 8, Color(0.18, 0.21, 0.20), Color(0.50, 0.52, 0.44))
		txt(r.position + Vector2(18, 18), acts[i], 23, Color(0.92, 0.90, 0.80))
	txt(Vector2(off.x + 560, off.y + 220), "ИГРОКИ В ЛОББИ:", 22, Color(0.80, 0.80, 0.72))
	for i in range(net_players.size()):
		txt(Vector2(off.x + 580, off.y + 260 + i * 30), str(net_players[i]), 19, Color(0.70, 0.84, 0.70))
	txt(Vector2(off.x + 60, off.y + 660), "КЛАВИАТУРА: ЦИФРЫ И ТОЧКА ДЛЯ IP · BACKSPACE", 18, Color(0.60, 0.62, 0.58))


func draw_pause():
	draw_match()
	draw_rect(Rect2(off.x, off.y, 1280, 720), Color(0, 0, 0, 0.6))
	txt(Vector2(off.x + 640, off.y + 260), "ПАУЗА", 54, Color(0.94, 0.90, 0.76), 1)
	txt(Vector2(off.x + 640, off.y + 350), "ESC — ПРОДОЛЖИТЬ   ·   M — В МЕНЮ", 22, Color(0.75, 0.76, 0.70), 1)


func draw_result():
	draw_rect(Rect2(off.x, off.y, 1280, 720), Color(0.06, 0.08, 0.09))
	txt(Vector2(off.x + 640, off.y + 240), round_msg, 54, Color(0.94, 0.90, 0.76), 1)
	txt(Vector2(off.x + 640, off.y + 340), "ИТОГ: " + str(score[0]) + " : " + str(score[1]), 32, Color(0.80, 0.82, 0.74), 1)
	txt(Vector2(off.x + 640, off.y + 430), "ENTER — ЕЩЁ МАТЧ   ·   ESC — МЕНЮ", 22, Color(0.70, 0.72, 0.66), 1)


func draw_secret():
	draw_rect(Rect2(0, 0, vp.x, vp.y), Color(0, 0, 0, 0.86))
	txt(Vector2(vp.x * 0.5, vp.y * 0.45), "Секретный агент timofei-Koing в сети", 34, Color(0.85, 0.90, 0.80), 1)
	txt(Vector2(vp.x * 0.5, vp.y * 0.55), "anything else stays off the record", 18, Color(0.50, 0.55, 0.52), 1)


# ---------------- ввод ----------------

func click_pos(ev):
	return ev.position - off


func _input(event):
	if event is InputEventKey and event.pressed:
		handle_key(event)
	elif event is InputEventMouseButton:
		if not event.pressed and event.button_index == BUTTON_LEFT:
			drag_btn = -1
		elif event.pressed and event.button_index == BUTTON_LEFT:
			handle_click(click_pos(event))
	elif event is InputEventMouseMotion:
		hover = -1
		if screen == SC.MENU:
			var p = click_pos(event)
			for i in range(menu_rects.size()):
				if menu_rects[i].has_point(p):
					hover = i
		if drag_btn >= 0 and drag_btn < layout_buttons.size():
			layout_buttons[drag_btn]["x"] = clamp(event.position.x - off.x, 30.0, vp.x - 30.0)
			layout_buttons[drag_btn]["y"] = clamp(event.position.y - off.y, 30.0, vp.y - 30.0)
			update()
		if stick_r == Vector2.ZERO and screen == SC.MATCH:
			pass
	elif event is InputEventScreenTouch:
		handle_touch(event)
	elif event is InputEventScreenDrag:
		handle_drag(event)


func handle_key(ev):
	var scancode = ev.scancode
	if secret_on:
		if scancode == KEY_ESCAPE:
			secret_on = false
		return
	if scancode >= KEY_A and scancode <= KEY_Z:
		secret_seq += char(scancode + 32)
		if secret_seq.length() > 7:
			secret_seq = secret_seq.right(7)
		if secret_seq == "timofei":
			secret_on = true
			secret_shown = true
			save_cfg()
			update()
	if screen == SC.LAN and lan_typing:
		if scancode == KEY_BACKSPACE:
			net_ip = net_ip.substr(0, max(0, net_ip.length() - 1))
		elif (scancode >= KEY_0 and scancode <= KEY_9) or scancode == KEY_PERIOD:
			net_ip += char(scancode)
		update()
		return
	if scancode == KEY_ESCAPE:
		if screen == SC.MATCH:
			screen = SC.PAUSE
		elif screen == SC.PAUSE:
			screen = SC.MATCH
		elif screen == SC.RESULT:
			screen = SC.MENU
		else:
			screen = SC.MENU
		update()
		return
	if screen == SC.MATCH:
		if scancode == KEY_R:
			player["reload"] = 1.7
		elif scancode == KEY_B:
			set_screen(SC.BUY)
		elif scancode == KEY_SPACE:
			inspect_t = 0.0
		return
	if screen == SC.RESULT and scancode == KEY_ENTER:
		start_match(true)
		return
	if screen == SC.KNIVES and scancode == KEY_SPACE:
		inspect_t = 0.001
		return
	if screen == SC.MENU and scancode == KEY_ENTER:
		start_match(true)


func handle_click(p):
	if screen == SC.MENU:
		for i in range(menu_rects.size()):
			if menu_rects[i].has_point(p):
				menu_action(i)
				return
	elif screen == SC.BUY:
		for i in range(buy_rects.size()):
			if buy_rects[i].has_point(p):
				buy_action(i)
				return
	elif screen == SC.KNIVES:
		for i in range(knives.size()):
			var r = Rect2(60, 150 + i * 74, 420, 62)
			if r.has_point(p):
				knife_index = i
				inspect_t = 0.001
				save_cfg()
				update()
				return
	elif screen == SC.SKINS:
		for i in range(skins.size()):
			var r = Rect2(60 + i * 290, 160, 260, 340)
			if r.has_point(p):
				skin_index = i
				save_cfg()
				update()
				return
	elif screen == SC.CUSTOM:
		custom_click(p)
	elif screen == SC.SETTINGS:
		for i in range(4):
			var r = Rect2(690, 170 + i * 90, 70, 70)
			if r.has_point(p):
				setting_action(i, 1 if p.x > 725 else -1)
				return
	elif screen == SC.LAN:
		for i in range(4):
			var r = Rect2(60, 220 + i * 80, 440, 64)
			if r.has_point(p):
				lan_action(i)
				return
	elif screen == SC.PAUSE:
		screen = SC.MATCH
		update()
	elif screen == SC.RESULT:
		screen = SC.MENU
		update()


func menu_action(i):
	play_ui()
	if i == 0 or i == 1:
		settings["bots"] = 1 if i == 1 else settings["bots"]
		start_match(true)
	elif i == 2:
		set_screen(SC.LAN)
	elif i == 3:
		set_screen(SC.BUY)
	elif i == 4:
		set_screen(SC.KNIVES)
	elif i == 5:
		set_screen(SC.SKINS)
	elif i == 6:
		set_screen(SC.CUSTOM)
	elif i == 7:
		set_screen(SC.SETTINGS)
	elif i == 8:
		get_tree().quit()


func buy_action(i):
	var it = buy_items[i]
	if money < it["p"]:
		play_bad()
		return
	money -= it["p"]
	if i <= 3:
		player["weapon"] = i
		player["ammo"] = it["mag"]
		player["reserve"] = it["mag"] * 3
	elif i == 4:
		player["armor"] = 100
	elif i == 5:
		player["helmet"] = true
	else:
		player["reserve"] += 1
	play_ui()
	update()


func setting_action(i, d):
	if i == 0:
		settings["shaders"] = not settings["shaders"]
	elif i == 1:
		settings["shadows"] = not settings["shadows"]
	elif i == 2:
		settings["sens"] = clamp(settings["sens"] + d * 0.05, 0.1, 1.0)
	elif i == 3:
		settings["bots"] = clamp(int(settings["bots"]) + d, 1, 3)
	save_cfg()
	update()


func custom_click(p):
	var acts = ["size-", "size+", "alpha-", "alpha+", "color", "reset"]
	for i in range(acts.size()):
		var r = Rect2(60 + i * 170, 500, 160, 56)
		if not r.has_point(p):
			continue
		var b = layout_buttons[0]
		if acts[i] == "size-":
			b["s"] = max(40, int(b["s"]) - 8)
		elif acts[i] == "size+":
			b["s"] = min(160, int(b["s"]) + 8)
		elif acts[i] == "alpha-":
			b["a"] = max(0.2, float(b["a"]) - 0.1)
		elif acts[i] == "alpha+":
			b["a"] = min(1.0, float(b["a"]) + 0.1)
		elif acts[i] == "color":
			for k in range(layout_buttons.size()):
				layout_buttons[k]["c"] = (int(layout_buttons[k]["c"]) + 1) % 4
		else:
			build_layout()
		save_cfg()
		update()
		return
	for i in range(layout_buttons.size()):
		if custom_rect(i).has_point(p):
			drag_btn = i
			return


func handle_touch(ev):
	var p = ev.position - off
	if screen == SC.MENU:
		if ev.pressed:
			handle_click(p)
		return
	if screen == SC.MATCH:
		for i in range(layout_buttons.size()):
			var b = layout_buttons[i]
			if Vector2(b["x"], b["y"]).distance_to(p) < b["s"] * 0.6:
				if ev.pressed:
					touch_ids[ev.index] = b["id"]
					if b["id"] == "fire": fire_touch = true
					elif b["id"] == "reload": player["reload"] = 1.7
					elif b["id"] == "buy": set_screen(SC.BUY)
					elif b["id"] == "pause": screen = SC.PAUSE
					elif b["id"] == "bomb" and Input.is_key_pressed(KEY_E):
						pass
				else:
					if touch_ids.get(ev.index, "") == "fire": fire_touch = false
					touch_ids.erase(ev.index)
				return
		if ev.pressed:
			if p.x < 500:
				touch_ids[ev.index] = "stickL"
				stick_l = (p - Vector2(160, 480)) / 140.0
				if stick_l.length() > 1.0: stick_l = stick_l.normalized()
			elif p.x > 780:
				touch_ids[ev.index] = "stickR"
				stick_r = (p - Vector2(1080, 480)) / 140.0
				if stick_r.length() > 1.0: stick_r = stick_r.normalized()
		else:
			if touch_ids.get(ev.index, "") == "stickL": stick_l = Vector2.ZERO
			if touch_ids.get(ev.index, "") == "stickR": stick_r = Vector2.ZERO
			touch_ids.erase(ev.index)
		update()
	else:
		if ev.pressed:
			handle_click(p)


func handle_drag(ev):
	if screen != SC.MATCH:
		return
	var id = touch_ids.get(ev.index, "")
	var p = ev.position - off
	if id == "stickL":
		stick_l = (p - Vector2(160, 480)) / 140.0
		if stick_l.length() > 1.0: stick_l = stick_l.normalized()
	elif id == "stickR":
		stick_r = (p - Vector2(1080, 480)) / 140.0
		if stick_r.length() > 1.0: stick_r = stick_r.normalized()


func play_ui():
	pass


func play_bad():
	pass


# ---------------- LAN ----------------

func lan_action(i):
	if i == 0:
		if peer != null:
			peer.free()
		peer = NetworkedMultiplayerENet.new()
		var e = peer.create_server(PORT, 8)
		if e == OK:
			get_tree().set_network_peer(peer)
			net_state = 1
			net_players = [str(get_tree().get_network_unique_id())]
			lan_typing = false
		else:
			net_players = ["ОШИБКА " + str(e)]
	elif i == 1:
		if peer != null:
			peer.free()
		peer = NetworkedMultiplayerENet.new()
		var e2 = peer.create_client(net_ip, PORT)
		if e2 == OK:
			get_tree().set_network_peer(peer)
			net_state = 2
			net_players = ["ПОДКЛЮЧЕНИЕ..."]
		else:
			net_players = ["ОШИБКА " + str(e2)]
	elif i == 2:
		if net_state != 0:
			start_match(true)
	elif i == 3:
		screen = SC.MENU
		if peer != null:
			get_tree().set_network_peer(null)
			peer.free()
			peer = null
		net_state = 0
	update()


func _peer_connected(id):
	if not net_players.has(str(id)):
		net_players.append(str(id))
	update()


func _peer_disconnected(id):
	net_players.erase(str(id))
	update()


func _connected_ok():
	net_players = ["ПОДКЛЮЧЕНО " + str(get_tree().get_network_unique_id())]
	update()


func _server_disconnected():
	net_players = ["ОТКЛЮЧЕНО"]
	update()


# ---------------- цикл ----------------

func _process(delta):
	clock += delta
	if vp != get_viewport().size:
		_resized()
	if round_msg_t > 0.0:
		round_msg_t -= delta
	if inspect_t > 0.0:
		inspect_t += delta
	for i in range(killfeed.size() - 1, -1, -1):
		killfeed[i]["t"] -= delta
		if killfeed[i]["t"] <= 0.0:
			killfeed.remove(i)
	for i in range(particles.size() - 1, -1, -1):
		var p = particles[i]
		p["t"] += delta
		p["p"] += p["v"] * delta
		if p["t"] >= p["life"]:
			particles.remove(i)
	if screen == SC.MATCH:
		update_match(delta)
	update()


