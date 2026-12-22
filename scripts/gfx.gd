extends Reference

# Процедурная графика STANDOFF 3.
# Всё генерируется кодом: тайлы, стены, ящики, укрытия, виньетка, бойцы.
# Никаких внешних текстур и ассетов. Оптимизировано под GLES2 / слабый ПК.

const SCALE = 0.5

var map_cache = {}
var bg_cache = {}
var vig_cache = {}


static func _rnd(x, y, seed_v=0):
	var n = int(x) * 374761393 + int(y) * 668265263 + seed_v * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0x7fffffff) / 2147483647.0


static func _shade(c, k):
	return Color(clamp(c.r * k, 0.0, 1.0), clamp(c.g * k, 0.0, 1.0), clamp(c.b * k, 0.0, 1.0), c.a)


static func _mix(a, b, k):
	return Color(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, a.a)


static func _blend(img, x, y, c, a):
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var old = img.get_pixel(x, y)
	img.set_pixel(x, y, _mix(old, c, a))


static func _fill_blend(img, r, c, a):
	var x0 = max(0, int(r.position.x))
	var y0 = max(0, int(r.position.y))
	var x1 = min(img.get_width(), int(r.end.x))
	var y1 = min(img.get_height(), int(r.end.y))
	for y in range(y0, y1):
		for x in range(x0, x1):
			_blend(img, x, y, c, a)


static func _line(img, x0, y0, x1, y1, c, a, thick=1):
	var dx = x1 - x0
	var dy = y1 - y0
	var n = int(max(abs(dx), abs(dy)))
	if n < 1:
		return
	for i in range(n + 1):
		var x = int(x0 + dx * float(i) / float(n))
		var y = int(y0 + dy * float(i) / float(n))
		for t in range(-thick / 2, thick / 2 + 1):
			_blend(img, x + t, y, c, a)
			_blend(img, x, y + t, c, a)


static func _circle(img, cx, cy, rad, c, a, ring=false, thick=2):
	var r = int(rad)
	for y in range(cy - r - 1, cy + r + 2):
		for x in range(cx - r - 1, cx + r + 2):
			var d = sqrt(float((x - cx) * (x - cx) + (y - cy) * (y - cy)))
			if ring:
				if abs(d - rad) <= thick * 0.5:
					_blend(img, x, y, c, a)
			elif d <= rad:
				_blend(img, x, y, c, a)


static func _floor_tile(base, desert, seed_v):
	var img = Image.new()
	img.create(128, 128, false, Image.FORMAT_RGBA8)
	var tile_sz = 32 if desert else 32
	for y in range(128):
		for x in range(128):
			var n = (_rnd(x, y, seed_v) - 0.5) * (0.09 if desert else 0.12)
			var c = _shade(base, 1.0 + n)
			var tx = x % tile_sz
			var ty = y % tile_sz
			var row = int(y / tile_sz)
			var col = int(x / tile_sz)
			var shift = 16 if (row % 2 == 1) else 0
			var gx = (x + shift) % tile_sz
			if tx == 0 or ty == 0 or gx == 0:
				c = _shade(c, 0.80)
			elif tx == 1 or ty == 1:
				c = _shade(c, 1.07)
			var stone = _rnd(col, row, seed_v + 7)
			c = _shade(c, 0.94 + stone * 0.12)
			img.set_pixel(x, y, c)
	# трещины и пятна
	for i in range(14):
		var x = int(_rnd(i, 1, seed_v) * 120.0)
		var y = int(_rnd(i, 2, seed_v) * 120.0)
		var seg_len = 6 + int(_rnd(i, 3, seed_v) * 22.0)
		var ang = _rnd(i, 4, seed_v) * TAU
		_line(img, x, y, x + int(cos(ang) * seg_len), y + int(sin(ang) * seg_len), Color(0, 0, 0), 0.16, 1)
	return img


func map_texture(m, theme_seed=0):
	if map_cache.has(m["name"]):
		return map_cache[m["name"]]
	var desert = m["theme"] == "desert"
	var base = Color(0.76, 0.68, 0.52) if desert else Color(0.39, 0.42, 0.44)
	var wall_base = Color(0.84, 0.78, 0.64) if desert else Color(0.52, 0.55, 0.56)
	var crate_base = Color(0.52, 0.38, 0.23) if desert else Color(0.40, 0.31, 0.22)
	var W = int(m["size"].x * SCALE)
	var H = int(m["size"].y * SCALE)
	var img = Image.new()
	img.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(_shade(base, 0.96))

	var tile = _floor_tile(base, desert, 11 + theme_seed)
	for ty in range(0, H, 128):
		for tx in range(0, W, 128):
			img.blit_rect(tile, Rect2(0, 0, min(128, W - tx), min(128, H - ty)), Vector2(tx, ty))

	# общий световой градиент (солнце сверху-слева)
	for y in range(0, H, 4):
		var k = 0.94 + 0.10 * (1.0 - float(y) / float(H))
		if k < 0.999:
			_fill_blend(img, Rect2(0, y, W, 4), Color(1, 0.96, 0.86), (1.0 - k) * 0.5)

	# пятна / разметка зон A и B
	for s_idx in range(2):
		var s = m["a"] if s_idx == 0 else m["b"]
		var cx = int(s.x * SCALE)
		var cy = int(s.y * SCALE)
		_circle(img, cx, cy, 58 * SCALE, Color(0.72, 0.20, 0.14), 0.16, false)
		_circle(img, cx, cy, 58 * SCALE, Color(0.85, 0.28, 0.20), 0.75, true, 3)
		_circle(img, cx, cy, 44 * SCALE, Color(0.85, 0.28, 0.20), 0.35, true, 2)
		for k in range(4):
			var ang = k * PI * 0.5 + PI * 0.25
			_line(img, cx + int(cos(ang) * 30), cy + int(sin(ang) * 30),
				cx + int(cos(ang) * 58), cy + int(sin(ang) * 58), Color(0.85, 0.28, 0.20), 0.55, 2)

	# тени от всех объектов (сдвиг вправо-вниз)
	var shadow = Color(0.05, 0.06, 0.07)
	for w in m["walls"]:
		var r = Rect2(w[0] * SCALE, w[1] * SCALE, w[2] * SCALE, w[3] * SCALE)
		var drop = 8.0 if w[4] == 1 or w[4] == 2 else 15.0
		_fill_blend(img, Rect2(r.position.x + 7, r.position.y + drop, r.size.x, r.size.y), shadow, 0.30)
		_fill_blend(img, Rect2(r.position.x + 4, r.position.y + drop - 3, r.size.x + 3, 4), shadow, 0.16)

	# сами объекты
	for w in m["walls"]:
		var r = Rect2(w[0] * SCALE, w[1] * SCALE, w[2] * SCALE, w[3] * SCALE)
		var t = w[4]
		if t == 1:
			# деревянный ящик: доски, диагональные укосины, металл по углам
			img.fill_rect(r, _shade(crate_base, 0.95))
			var plank = 9
			for py in range(int(r.position.y), int(r.end.y), plank):
				var pcol = _shade(crate_base, 0.86 + _rnd(py, int(r.position.x), 3) * 0.22)
				img.fill_rect(Rect2(r.position.x, py, r.size.x, plank - 1), pcol)
				_line(img, int(r.position.x), py + plank - 1, int(r.end.x), py + plank - 1, Color(0.10, 0.07, 0.04), 0.55, 1)
			_line(img, int(r.position.x) + 2, int(r.position.y) + 2, int(r.end.x) - 2, int(r.end.y) - 2, Color(0.32, 0.23, 0.14), 0.75, 3)
			_line(img, int(r.end.x) - 2, int(r.position.y) + 2, int(r.position.x) + 2, int(r.end.y) - 2, Color(0.32, 0.23, 0.14), 0.75, 3)
			img.fill_rect(Rect2(r.position.x, r.position.y, r.size.x, 3), Color(0.68, 0.60, 0.42))
			img.fill_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), Color(0.16, 0.11, 0.07))
			var cs = 7
			for corner in [r.position, Vector2(r.end.x - cs, r.position.y), Vector2(r.position.x, r.end.y - cs), r.end - Vector2(cs, cs)]:
				img.fill_rect(Rect2(corner, Vector2(cs, cs)), Color(0.26, 0.25, 0.22))
				_circle(img, int(corner.x + cs * 0.5), int(corner.y + cs * 0.5), 1, Color(0.70, 0.68, 0.60), 0.8)
		elif t == 2:
			# низкое укрытие: мешки с песком
			img.fill_rect(r, _shade(crate_base, 0.80))
			var bw = 22
			var bh = 11
			var row = 0
			for by in range(int(r.position.y), int(r.end.y), bh):
				var offx = bw * 0.5 if row % 2 == 1 else 0
				for bx in range(int(r.position.x) - int(offx), int(r.end.x), bw):
					var br = Rect2(max(r.position.x, bx + 1), by + 1, min(bw - 2, r.end.x - bx - 1), bh - 2)
					if br.size.x > 3:
						var bc = _shade(crate_base, 1.05 + _rnd(bx, by, 9) * 0.18)
						img.fill_rect(br, bc)
						img.fill_rect(Rect2(br.position.x, br.position.y, br.size.x, 2), _shade(bc, 1.14))
						img.fill_rect(Rect2(br.position.x, br.end.y - 2, br.size.x, 2), _shade(bc, 0.75))
				row += 1
		else:
			# стена / колонна: объёмная кладка с фаской и швами
			var face_col = _shade(wall_base, 0.56)
			img.fill_rect(Rect2(r.position.x, r.end.y - 4, r.size.x, 8), face_col)
			img.fill_rect(Rect2(r.end.x - 4, r.position.y, 8, r.size.y), _shade(wall_base, 0.68))
			img.fill_rect(r, wall_base)
			# кирпичная кладка
			var bwid = 26
			var bhei = 12
			var brow = 0
			for by in range(int(r.position.y), int(r.end.y), bhei):
				var sh = bwid * 0.5 if brow % 2 == 1 else 0
				for bx in range(int(r.position.x) - int(sh), int(r.end.x), bwid):
					var br = Rect2(max(r.position.x, bx), by, 0, 0)
					br.size.x = min(bwid, r.end.x - max(r.position.x, bx))
					br.size.y = min(bhei, r.end.y - by)
					if br.size.x > 2 and br.size.y > 2:
						var bcol = _shade(wall_base, 0.92 + _rnd(bx, by, 5 + theme_seed) * 0.16)
						img.fill_rect(Rect2(br.position.x + 1, br.position.y + 1, max(1, br.size.x - 2), max(1, br.size.y - 2)), bcol)
				brow += 1
			# фаска: свет сверху/слева, тень снизу/справа
			img.fill_rect(Rect2(r.position.x, r.position.y, r.size.x, 3), _shade(wall_base, 1.22))
			img.fill_rect(Rect2(r.position.x, r.position.y, 3, r.size.y), _shade(wall_base, 1.16))
			img.fill_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), _shade(wall_base, 0.62))
			img.fill_rect(Rect2(r.end.x - 3, r.position.y, 3, r.size.y), _shade(wall_base, 0.70))

	var tex = ImageTexture.new()
	tex.create_from_image(img, Texture.FILTER_LINEAR)
	map_cache[m["name"]] = tex
	return tex


func bg_texture():
	if bg_cache.size() > 0:
		return bg_cache["bg"]
	var W = 640
	var H = 360
	var img = Image.new()
	img.create(W, H, false, Image.FORMAT_RGBA8)
	for y in range(H):
		for x in range(W):
			var n = (_rnd(x, y, 21) - 0.5) * 0.08
			var grad = 1.0 - float(x) / float(W) * 0.35
			var c = Color((0.10 + n) * grad, (0.12 + n) * grad, (0.13 + n) * grad, 1.0)
			img.set_pixel(x, y, c)
	# диагональные лучи света
	for i in range(6):
		var x0 = 40 + i * 105
		for y in range(H):
			var sx = x0 + int(float(y) * 0.55)
			for t in range(-14, 15):
				_blend(img, sx + t, y, Color(0.55, 0.58, 0.50), 0.045 * (1.0 - abs(t) / 15.0))
	# техническая сетка
	for x in range(0, W, 40):
		_line(img, x, 0, x, H, Color(0.60, 0.65, 0.60), 0.05, 1)
	for y in range(0, H, 40):
		_line(img, 0, y, W, y, Color(0.60, 0.65, 0.60), 0.05, 1)
	var tex = ImageTexture.new()
	tex.create_from_image(img, Texture.FILTER_LINEAR)
	bg_cache["bg"] = tex
	return tex


func vignette(vw, vh):
	var key = str(int(vw)) + "x" + str(int(vh))
	if vig_cache.has(key):
		return vig_cache[key]
	var W = max(64, int(vw / 6))
	var H = max(64, int(vh / 6))
	var img = Image.new()
	img.create(W, H, false, Image.FORMAT_RGBA8)
	var cx = W * 0.5
	var cy = H * 0.5
	var maxd = sqrt(cx * cx + cy * cy)
	for y in range(H):
		for x in range(W):
			var d = sqrt(float((x - cx) * (x - cx) + (y - cy) * (y - cy))) / maxd
			var a = clamp((d - 0.48) * 0.95, 0.0, 0.55)
			img.set_pixel(x, y, Color(0.02, 0.03, 0.04, a))
	var tex = ImageTexture.new()
	tex.create_from_image(img, Texture.FILTER_LINEAR)
	vig_cache.clear()
	vig_cache[key] = tex
	return tex


# ---------------- динамика ----------------

static func _pt(pos, fwd, side, lx, ly):
	return pos + fwd * lx + side * ly


static func draw_soldier(p, a, is_player, clock, walk_phase, muzzle, skin_col):
	var pos = a["pos"]
	var fwd = Vector2(cos(a["aim"]), sin(a["aim"]))
	var side = Vector2(-fwd.y, fwd.x)

	# тень
	p.draw_circle(pos + Vector2(5, 7), 19, Color(0, 0, 0, 0.28))
	p.draw_arc(pos + Vector2(5, 7), 19, 0, TAU, 16, Color(0, 0, 0, 0.12), 4.0, true)

	var team_col = Color(0.22, 0.48, 0.72) if a["team"] == 0 else Color(0.72, 0.24, 0.20)
	if is_player:
		team_col = Color(0.24, 0.68, 0.42)
	var cloth = Color(0.26, 0.30, 0.26)
	var dark = Color(0.11, 0.13, 0.12)
	var bob = sin(walk_phase) * 2.0

	# ботинки и ноги
	for sgn in [-1.0, 1.0]:
		var step = sin(walk_phase + (0.0 if sgn < 0 else PI)) * 4.0
		p.draw_line(_pt(pos, fwd, side, -3.0, sgn * 6.0), _pt(pos, fwd, side, -5.0 + step, sgn * 7.5), dark, 6.0, true)
		p.draw_circle(_pt(pos, fwd, side, -6.0 + step, sgn * 8.0), 3.5, dark)

	# рюкзак
	var pack = [_pt(pos, fwd, side, -13, -8), _pt(pos, fwd, side, -7, -9), _pt(pos, fwd, side, -7, 9), _pt(pos, fwd, side, -13, 8)]
	p.draw_colored_polygon(PoolVector2Array(pack), Color(0.20, 0.22, 0.18, 1.0))
	p.draw_polyline(PoolVector2Array(pack + [pack[0]]), dark, 1.5)

	# торс и бронежилет
	var body = [_pt(pos, fwd, side, -8, -12), _pt(pos, fwd, side, 8, -12), _pt(pos, fwd, side, 10, -8), _pt(pos, fwd, side, 10, 8), _pt(pos, fwd, side, 8, 12), _pt(pos, fwd, side, -8, 12)]
	p.draw_colored_polygon(PoolVector2Array(body), cloth)
	p.draw_polyline(PoolVector2Array(body + [body[0]]), dark, 2.0)
	var vest = [_pt(pos, fwd, side, -6, -9), _pt(pos, fwd, side, 7, -9), _pt(pos, fwd, side, 8, 9), _pt(pos, fwd, side, -6, 9)]
	p.draw_colored_polygon(PoolVector2Array(vest), team_col)
	p.draw_line(_pt(pos, fwd, side, -2, -7), _pt(pos, fwd, side, -2, 7), dark, 1.5, true)
	p.draw_line(_pt(pos, fwd, side, 4, -7), _pt(pos, fwd, side, 4, 7), dark, 1.5, true)
	p.draw_circle(_pt(pos, fwd, side, 2, -12 + bob * 0.2), 5.0, _shade(cloth, 0.85))
	p.draw_circle(_pt(pos, fwd, side, 2, 12 - bob * 0.2), 5.0, _shade(cloth, 0.85))

	# руки
	p.draw_line(_pt(pos, fwd, side, 4, -11), _pt(pos, fwd, side, 15, -4), _shade(cloth, 1.1), 4.5, true)
	p.draw_line(_pt(pos, fwd, side, 4, 11), _pt(pos, fwd, side, 15, 4), _shade(cloth, 1.1), 4.5, true)
	p.draw_circle(_pt(pos, fwd, side, 15, -4), 2.8, dark)
	p.draw_circle(_pt(pos, fwd, side, 15, 4), 2.8, dark)

	# оружие
	var wp = int(a["weapon"])
	var barrel = 32.0 if wp == 3 else (28.0 if wp == 2 else 23.0)
	var gun_col = skin_col if is_player else Color(0.16, 0.17, 0.16)
	p.draw_line(_pt(pos, fwd, side, 9, 3), _pt(pos, fwd, side, barrel, 3), dark, 5.5, true)
	p.draw_line(_pt(pos, fwd, side, 10, 3), _pt(pos, fwd, side, barrel - 1, 3), gun_col, 3.5, true)
	p.draw_line(_pt(pos, fwd, side, barrel - 6, 3), _pt(pos, fwd, side, barrel + 4, 3), Color(0.10, 0.10, 0.10), 2.5, true)
	if wp == 3:
		p.draw_line(_pt(pos, fwd, side, 11, 3), _pt(pos, fwd, side, 22, 3), Color(0.08, 0.09, 0.09), 4.0, true)
		p.draw_circle(_pt(pos, fwd, side, 17, 3), 2.2, Color(0.25, 0.32, 0.35))
	elif wp == 0:
		p.draw_circle(_pt(pos, fwd, side, 13, 3), 4.0, gun_col)
	if muzzle > 0.0:
		var fl = 7.0 + muzzle * 12.0
		p.draw_circle(_pt(pos, fwd, side, barrel + 6, 3), fl * 0.55, Color(1.0, 0.82, 0.35, 0.55))
		p.draw_circle(_pt(pos, fwd, side, barrel + 6, 3), fl * 0.28, Color(1.0, 0.96, 0.70, 0.95))
		p.draw_line(_pt(pos, fwd, side, barrel + 2, 3), _pt(pos, fwd, side, barrel + 6 + fl, 3), Color(1.0, 0.85, 0.40, 0.8), 2.5, true)

	# шлем и визор
	p.draw_circle(_pt(pos, fwd, side, 1, 0), 7.5, _shade(cloth, 0.70))
	p.draw_circle(_pt(pos, fwd, side, 0, 0), 7.0, Color(0.18, 0.21, 0.18))
	p.draw_arc(_pt(pos, fwd, side, 0, 0), 7.0, a["aim"] - 1.1, a["aim"] + 1.1, 10, team_col, 2.5, true)
	p.draw_line(_pt(pos, fwd, side, 4, -4), _pt(pos, fwd, side, 4, 4), Color(0.06, 0.08, 0.09), 3.0, true)

	# полоска здоровья
	if not is_player:
		var bw = 34.0
		var hp = clamp(a["hp"] / 100.0, 0.0, 1.0)
		p.draw_rect(Rect2(pos.x - bw * 0.5, pos.y - 30, bw, 5), Color(0.05, 0.06, 0.06, 0.8))
		var hc = Color(0.35, 0.85, 0.45) if a["team"] == 0 else Color(0.90, 0.35, 0.28)
		p.draw_rect(Rect2(pos.x - bw * 0.5, pos.y - 30, bw * hp, 5), hc)
	elif a["bomb"]:
		p.draw_arc(pos, 24, 0, TAU, 20, Color(0.90, 0.30, 0.20, 0.8), 2.0, true)
