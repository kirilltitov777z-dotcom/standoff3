extends RefCounted

# Общие примитивы отрисовки. Вызываются из main.gd через DrawTools.
# Никаких текстур — только draw_rect / draw_circle / draw_polygon.

static func rr(p, x, y, w, h, rad, col):
	var r = min(rad, min(w * 0.5, h * 0.5))
	p.draw_rect(Rect2(x + r, y, w - r * 2.0, h), col)
	p.draw_rect(Rect2(x, y + r, w, h - r * 2.0), col)
	p.draw_circle(Vector2(x + r, y + r), r, col)
	p.draw_circle(Vector2(x + w - r, y + r), r, col)
	p.draw_circle(Vector2(x + r, y + h - r), r, col)
	p.draw_circle(Vector2(x + w - r, y + h - r), r, col)


static func cbox(p, x, y, w, h, rad, fill, border):
	rr(p, x - 4, y - 4, w + 8, h + 8, rad + 4, border)
	rr(p, x, y, w, h, rad, fill)


static func star(p, x, y, radius, points, col):
	var v = PoolVector2Array()
	for i in range(points * 2):
		var a = -PI * 0.5 + float(i) * PI / float(points)
		var r = radius if i % 2 == 0 else radius * 0.45
		v.append(Vector2(x + cos(a) * r, y + sin(a) * r))
	p.draw_polygon(v, PoolColorArray([col]))
