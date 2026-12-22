extends Control

# Полноэкранный тактический интерфейс STANDOFF 3 (меню, закупка, HUD, счет, пауза).
# Масштабируется под любой экран без полей, всё рисуется кодом.

var game = null
var font: Font
var ui_scale := 1.0
var W := 1280.0
const H := 720.0
var hover := -1
var buttons: Array[Rect2] = []
var menu_x := 660.0

const MENU_ITEMS = [
	"ИГРАТЬ · ПЕСЧАНЫЙ ДВОР",
	"ИГРАТЬ · КАМЕННЫЙ ГОРОД",
	"АРСЕНАЛ И ЗАКУПКА",
	"НАСТРОЙКИ",
	"ВЫХОД"
]
const BUY_ITEMS = [
	{"n": "ПИСТОЛЕТ", "p": 200, "k": "pistol"},
	{"n": "АК-47", "p": 2700, "k": "ak47"},
	{"n": "AWP (СНАЙПЕРКА)", "p": 4750, "k": "awp"},
	{"n": "БРОНЯ + ШЛЕМ", "p": 1000, "k": "armor"},
	{"n": "АПТЕЧКА", "p": 500, "k": "medkit"}
]


func _ready():
	font = load("res://assets/DejaVuSans.ttf")
	mouse_filter = Control.MOUSE_FILTER_STOP
	resize()


func resize() -> void:
	var vp := get_viewport_rect().size
	ui_scale = maxf(0.35, vp.y / H)
	W = vp.x / ui_scale
	menu_x = W - 620.0
	build_buttons()
	queue_redraw()


func build_buttons() -> void:
	buttons = []
	if game == null:
		return
	match game.screen:
		game.SC.MENU:
			var x := menu_x + 40.0
			for i in range(MENU_ITEMS.size()):
				buttons.append(Rect2(x, 190 + i * 66, 540, 56))
		game.SC.BUY:
			for i in range(BUY_ITEMS.size()):
				buttons.append(Rect2(80, 170 + i * 86, 560, 72))
		game.SC.SETTINGS:
			for i in range(5):
				buttons.append(Rect2(80, 170 + i * 80, 620, 66))
		game.SC.PAUSE:
			buttons.append(Rect2(W * 0.5 - 180, 330, 360, 60))
			buttons.append(Rect2(W * 0.5 - 180, 410, 360, 60))
		game.SC.RESULT:
			buttons.append(Rect2(W * 0.5 - 180, 440, 360, 60))
			buttons.append(Rect2(W * 0.5 - 180, 520, 360, 60))


func txt(pos: Vector2, s: String, sz: int, col: Color, align: int = 0) -> void:
	var h_align := HORIZONTAL_ALIGNMENT_LEFT
	if align == 1:
		h_align = HORIZONTAL_ALIGNMENT_CENTER
	elif align == 2:
		h_align = HORIZONTAL_ALIGNMENT_RIGHT
	draw_string(font, pos, s, h_align, -1, sz, col)


func rr(x: float, y: float, w: float, h: float, rad: float, col: Color) -> void:
	var r := minf(rad, minf(w * 0.5, h * 0.5))
	draw_rect(Rect2(x + r, y, w - r * 2.0, h), col)
	draw_rect(Rect2(x, y + r, w, h - r * 2.0), col)
	draw_circle(Vector2(x + r, y + r), r, col)
	draw_circle(Vector2(x + w - r, y + r), r, col)
	draw_circle(Vector2(x + r, y + h - r), r, col)
	draw_circle(Vector2(x + w - r, y + h - r), r, col)


func cbox(x: float, y: float, w: float, h: float, rad: float, fill: Color, border: Color) -> void:
	rr(x - 3, y - 3, w + 6, h + 6, rad + 3, border)
	rr(x, y, w, h, rad, fill)


func _draw() -> void:
	if game == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(ui_scale, ui_scale))
	match game.screen:
		game.SC.MENU: draw_menu()
		game.SC.MATCH: draw_match_hud()
		game.SC.BUY:
			draw_match_hud()
			draw_buy()
		game.SC.SETTINGS: draw_settings()
		game.SC.PAUSE: draw_pause()
		game.SC.RESULT: draw_result()


func draw_panel_bg() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.04, 0.05, 0.06, 0.78))
	draw_rect(Rect2(menu_x, 0, W - menu_x, H), Color(0.05, 0.07, 0.08, 0.94))
	draw_line(Vector2(menu_x, 0), Vector2(menu_x, H), Color(0.78, 0.68, 0.38, 0.65), 2.0, true)
	# декоративные линии
	for i in range(7):
		var y := 90 + i * 92
		draw_line(Vector2(40, y), Vector2(menu_x - 40, y), Color(0.5, 0.55, 0.5, 0.08), 1.0, true)
	txt(Vector2(menu_x + 40, 68), "STANDOFF 3", 54, Color(0.94, 0.92, 0.82))
	draw_rect(Rect2(menu_x + 40, 130, 170, 3), Color(0.86, 0.74, 0.38))
	txt(Vector2(menu_x + 42, 144), "ТАКТИЧЕСКИЙ 3D FPS · ФАН-ПРОЕКТ", 16, Color(0.62, 0.66, 0.62))
	txt(Vector2(30, H - 34), game.VERSION + "   GODOT 4.4 / FPS TEMPLATE", 15, Color(0.55, 0.58, 0.55))
	txt(Vector2(menu_x + 40, H - 34), "НЕ СВЯЗАН С STANDOFF И CS", 14, Color(0.45, 0.48, 0.46))


func draw_menu() -> void:
	draw_panel_bg()
	for i in range(buttons.size()):
		var r := buttons[i]
		var on := hover == i
		var fill := Color(0.12, 0.15, 0.16, 0.95) if not on else Color(0.28, 0.30, 0.24, 0.98)
		var bd := Color(0.24, 0.28, 0.26) if not on else Color(0.88, 0.78, 0.42)
		cbox(r.position.x, r.position.y, r.size.x, r.size.y, 5, fill, bd)
		txt(Vector2(r.position.x + 22, r.position.y + 15), MENU_ITEMS[i], 23, Color(1, 1, 1) if on else Color(0.72, 0.75, 0.71))
		if on:
			draw_rect(Rect2(r.position.x - 12, r.position.y + 8, 5, 40), Color(0.90, 0.78, 0.38))
	txt(Vector2(menu_x + 40, 590), "WASD движение  ·  МЫШЬ обзор  ·  ЛКМ огонь  ·  R перезарядка", 16, Color(0.62, 0.66, 0.62))
	txt(Vector2(menu_x + 40, 616), "SHIFT бег  ·  CTRL присед  ·  SPACE прыжок  ·  ПКМ прицел", 16, Color(0.62, 0.66, 0.62))
	txt(Vector2(menu_x + 40, 642), "B закупка  ·  TAB счёт  ·  E установка бомбы  ·  ESC пауза", 16, Color(0.62, 0.66, 0.62))


func draw_match_hud() -> void:
	var m: Dictionary = Maps3D.MAPS[game.map_idx]
	# верхушка
	draw_rect(Rect2(0, 0, W, 74), Color(0.04, 0.05, 0.06, 0.78))
	draw_rect(Rect2(0, 73, W, 2), Color(0.60, 0.54, 0.34, 0.4))
	draw_rect(Rect2(W * 0.5 - 220, 8, 440, 58), Color(0.06, 0.07, 0.08, 0.85))
	draw_rect(Rect2(W * 0.5 - 220, 8, 440, 2), Color(0.80, 0.72, 0.40, 0.6))
	txt(Vector2(W * 0.5 - 110, 20), str(game.score[0]) + "   :   " + str(game.score[1]), 32, Color(0.95, 0.92, 0.80), 1)
	var secs := maxi(0, int(game.round_time))
	txt(Vector2(W * 0.5 + 105, 26), "%02d:%02d" % [secs / 60, secs % 60], 26, Color(0.95, 0.92, 0.80), 1)
	txt(Vector2(24, 12), "$ " + str(game.money), 28, Color(0.74, 0.88, 0.54))
	txt(Vector2(24, 46), "РАУНД " + str(game.round_no) + "  ·  " + m["name"], 18, Color(0.86, 0.84, 0.76))
	var wp = game.weapon_info()
	txt(Vector2(W - 24, 14), wp, 25, Color(0.94, 0.91, 0.82), 2)
	var p: Node = Global.player
	if p != null:
		txt(Vector2(W - 24, 46), "HP " + str(maxi(0, p.health)), 19, Color(0.90, 0.36, 0.28) if p.health < 35 else Color(0.74, 0.90, 0.64), 2)

	# миникарта
	draw_minimap(m)

	# прицел
	if game.screen == game.SC.MATCH:
		var cx := W * 0.5
		var cy := H * 0.5
		var gap := 8.0
		var col := Color(0.92, 0.95, 0.88, 0.9)
		draw_line(Vector2(cx - gap - 10, cy), Vector2(cx - gap, cy), col, 2.0, true)
		draw_line(Vector2(cx + gap, cy), Vector2(cx + gap + 10, cy), col, 2.0, true)
		draw_line(Vector2(cx, cy - gap - 10), Vector2(cx, cy - gap), col, 2.0, true)
		draw_line(Vector2(cx, cy + gap), Vector2(cx, cy + gap + 10), col, 2.0, true)
		draw_circle(Vector2(cx, cy), 1.5, col)
		if game.hit_marker > 0.0:
			var hc := Color(1.0, 0.30, 0.22, clampf(game.hit_marker / 0.2, 0.0, 1.0))
			for sgn in [-1.0, 1.0]:
				draw_line(Vector2(cx + sgn * 7, cy - 7), Vector2(cx + sgn * 14, cy - 14), hc, 2.0, true)
				draw_line(Vector2(cx + sgn * 7, cy + 7), Vector2(cx + sgn * 14, cy + 14), hc, 2.0, true)

	if game.damage_flash > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(0.75, 0.06, 0.05, game.damage_flash * 0.42))

	if game.round_msg_t > 0.0:
		txt(Vector2(W * 0.5, 200), game.round_msg, 42, Color(0.96, 0.90, 0.60), 1)
	for i in range(game.killfeed.size()):
		txt(Vector2(24, 96 + i * 26), game.killfeed[i], 17, Color(0.92, 0.90, 0.82))
	if game.score_visible:
		var sx := W * 0.5 - 300
		draw_rect(Rect2(sx, 120, 600, 440), Color(0.04, 0.05, 0.06, 0.92))
		draw_rect(Rect2(sx, 120, 600, 3), Color(0.80, 0.72, 0.40, 0.6))
		txt(Vector2(sx + 40, 142), "СЧЁТ  " + str(game.score[0]) + " : " + str(game.score[1]), 30, Color(0.95, 0.90, 0.70))
		for i in range(game.bots.size()):
			var b = game.bots[i]
			if not is_instance_valid(b):
				continue
			var c := Color(0.60, 0.80, 0.95) if b.team == 0 else Color(0.95, 0.55, 0.45)
			txt(Vector2(sx + 40, 194 + i * 26), ("СОЮЗНИК " if b.team == 0 else "ВРАГ ") + str(i + 1) + "   " + str(b.hp) + " HP", 18, c)


func draw_minimap(m: Dictionary) -> void:
	var mx := W - 274
	var my := 88
	var mw := 250.0
	var mh := 180.0
	var sc: float = minf(mw / m["size"].x, mh / m["size"].y)
	var w2: float = m["size"].x * sc
	var h2: float = m["size"].y * sc
	draw_rect(Rect2(mx - 5, my - 5, w2 + 10, h2 + 10), Color(0.04, 0.05, 0.06, 0.85))
	draw_rect(Rect2(mx - 5, my - 5, w2 + 10, h2 + 10), Color(0.62, 0.56, 0.40, 0.45), false, 1.5)
	draw_rect(Rect2(mx, my, w2, h2), Color(0.27, 0.30, 0.27, 0.9))
	for w in m["walls"]:
		draw_rect(Rect2(mx + w[0] * sc, my + w[1] * sc, maxf(1, w[2] * sc), maxf(1, w[3] * sc)), Color(0.66, 0.66, 0.60))
	for k in ["a", "b"]:
		var s: Vector2 = m[k]
		draw_circle(Vector2(mx + s.x * sc, my + s.y * sc), 5, Color(0.88, 0.28, 0.20))
	for b in game.bots:
		if not is_instance_valid(b) or not b.alive:
			continue
		var c := Color(0.35, 0.75, 0.95) if b.team == 0 else Color(0.92, 0.32, 0.24)
		draw_circle(Vector2(mx + b.global_position.x / Maps3D.S * sc, my + b.global_position.z / Maps3D.S * sc), 3.5, c)
	var p: Node = Global.player
	if p != null:
		draw_circle(Vector2(mx + p.global_position.x / Maps3D.S * sc, my + p.global_position.z / Maps3D.S * sc), 4.5, Color(0.45, 0.95, 0.55))

	if game.show_touch:
		draw_touch_controls()


func draw_touch_controls() -> void:
	var base: Vector2 = game.stick_center if game.stick_center != Vector2.ZERO else Vector2(150, H - 180)
	var knob: Vector2 = base + game.stick_l * 62.0
	draw_circle(base, 86, Color(0.05, 0.07, 0.08, 0.35))
	draw_arc(base, 86, 0, TAU, 28, Color(0.85, 0.82, 0.66, 0.45), 2.0, true)
	draw_circle(knob, 40, Color(0.85, 0.82, 0.66, 0.45))
	draw_arc(knob, 40, 0, TAU, 20, Color(0.05, 0.06, 0.06, 0.8), 2.0, true)
	var rects: Array = game.touch_button_rects()
	var labels := ["ОГОНЬ", "R", "ПРЫЖОК", "ПРИСЕД", "B", "II"]
	var cols := [Color(0.90, 0.42, 0.32, 0.62), Color(0.48, 0.68, 0.88, 0.55),
		Color(0.62, 0.85, 0.60, 0.55), Color(0.62, 0.85, 0.60, 0.55),
		Color(0.90, 0.80, 0.45, 0.55), Color(0.40, 0.44, 0.46, 0.55)]
	for i in range(rects.size()):
		var r: Rect2 = rects[i]
		var c: Color = cols[i]
		draw_circle(r.position + r.size * 0.5, minf(r.size.x, r.size.y) * 0.5, c)
		draw_arc(r.position + r.size * 0.5, minf(r.size.x, r.size.y) * 0.5, 0, TAU, 22, Color(0.05, 0.06, 0.06, 0.7), 2.0, true)
		txt(r.position + r.size * 0.5 + Vector2(0, -8), labels[i], 16 if i == 0 else 14, Color(0.95, 0.95, 0.90), 1)


func draw_buy() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.04, 0.05, 0.82))
	txt(Vector2(80, 60), "ЗАКУПКА   $ " + str(game.money), 42, Color(0.94, 0.92, 0.80))
	for i in range(buttons.size()):
		var r := buttons[i]
		var it: Dictionary = BUY_ITEMS[i]
		var can: bool = game.money >= it["p"]
		var on := hover == i
		var fill := Color(0.18, 0.22, 0.21) if on else (Color(0.13, 0.16, 0.16) if can else Color(0.09, 0.10, 0.10))
		var bd := Color(0.88, 0.78, 0.42) if on else (Color(0.68, 0.64, 0.40) if can else Color(0.28, 0.29, 0.28))
		cbox(r.position.x, r.position.y, r.size.x, r.size.y, 6, fill, bd)
		txt(Vector2(r.position.x + 20, r.position.y + 20), it["n"], 24, Color(0.95, 0.94, 0.85) if can else Color(0.45, 0.46, 0.45))
		txt(Vector2(r.position.x + r.size.x - 20, r.position.y + 20), "$" + str(it["p"]), 22, Color(0.78, 0.90, 0.56) if can else Color(0.45, 0.46, 0.45), 2)
	txt(Vector2(80, H - 50), "B или ESC — закрыть закупку", 18, Color(0.65, 0.68, 0.64))


func draw_settings() -> void:
	draw_panel_bg()
	var rows := [
		"ПОЛНЫЙ ЭКРАН: " + ("ВКЛ" if game.fullscreen else "ВЫКЛ"),
		"ЧУВСТВИТЕЛЬНОСТЬ: " + str(Settings.MOUSE_SENSITIVITY),
		"СЛОЖНОСТЬ БОТОВ: " + ["НОВИЧОК", "ОБЫЧНЫЙ", "ВЕТЕРАН"][game.bot_diff],
		"СЕНСОРНЫЕ КНОПКИ: " + ("ВКЛ" if game.show_touch else "ВЫКЛ"),
		"НАЗАД"
	]
	for i in range(buttons.size()):
		var r := buttons[i]
		var on := hover == i
		cbox(r.position.x, r.position.y, r.size.x, r.size.y, 6,
			Color(0.26, 0.28, 0.23) if on else Color(0.13, 0.16, 0.16),
			Color(0.88, 0.78, 0.42) if on else Color(0.44, 0.46, 0.40))
		txt(Vector2(r.position.x + 20, r.position.y + 18), rows[i], 23, Color(0.94, 0.92, 0.82))


func draw_pause() -> void:
	draw_match_hud()
	draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.65))
	txt(Vector2(W * 0.5, 240), "ПАУЗА", 56, Color(0.94, 0.90, 0.76), 1)
	for i in range(buttons.size()):
		var r := buttons[i]
		var on := hover == i
		cbox(r.position.x, r.position.y, r.size.x, r.size.y, 6,
			Color(0.26, 0.28, 0.23) if on else Color(0.13, 0.16, 0.16),
			Color(0.88, 0.78, 0.42) if on else Color(0.50, 0.52, 0.44))
		txt(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 16), "ПРОДОЛЖИТЬ" if i == 0 else "В ГЛАВНОЕ МЕНЮ", 24, Color(0.94, 0.92, 0.82), 1)


func draw_result() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.04, 0.05, 0.86))
	txt(Vector2(W * 0.5, 210), game.round_msg, 56, Color(0.94, 0.90, 0.76), 1)
	txt(Vector2(W * 0.5, 310), "ИТОГ: " + str(game.score[0]) + " : " + str(game.score[1]), 34, Color(0.82, 0.84, 0.76), 1)
	for i in range(buttons.size()):
		var r := buttons[i]
		var on := hover == i
		cbox(r.position.x, r.position.y, r.size.x, r.size.y, 6,
			Color(0.26, 0.28, 0.23) if on else Color(0.13, 0.16, 0.16),
			Color(0.88, 0.78, 0.42) if on else Color(0.50, 0.52, 0.44))
		txt(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 16), "ЕЩЁ МАТЧ" if i == 0 else "В МЕНЮ", 24, Color(0.94, 0.92, 0.82), 1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover = -1
		var p: Vector2 = event.position / ui_scale
		for i in range(buttons.size()):
			if buttons[i].has_point(p):
				hover = i
		if game.screen == game.SC.MENU and hover in [0, 1]:
			game.set_preview_map(hover)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position / ui_scale
		for i in range(buttons.size()):
			if buttons[i].has_point(p):
				game.ui_action(i)
				return
