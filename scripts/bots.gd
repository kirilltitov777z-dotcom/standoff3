extends Node

# ИИ ботов. Вся логика вынесена из main.gd; host — ссылка на основной узел.

var host = null


func update(delta):
	if host == null:
		return
	var m = host.map_list[host.map_index]
	var diff = float(host.settings["bots"])
	for a in host.actors:
		if not a["alive"] or not a["bot"]:
			continue
		a["cd"] = max(0.0, a["cd"] - delta)
		if a["reload"] > 0.0:
			a["reload"] -= delta
			if a["reload"] <= 0.0:
				a["ammo"] = host.buy_items[a["weapon"]]["mag"]
				a["reserve"] -= 1
		a["think"] -= delta
		var prev = a["pos"]
		var enemy = host.nearest_enemy(a)
		if enemy != null:
			var d = a["pos"].distance_to(enemy["pos"])
			a["aim"] = (enemy["pos"] - a["pos"]).angle()
			if d < 640 and a["think"] <= 0.0:
				host.shoot(a, enemy)
				a["think"] = (0.9 - diff * 0.2) + randf() * 0.6
			if d < 180 and a["weapon"] != 3:
				host.move_actor(a, -(enemy["pos"] - a["pos"]).normalized() * 60.0 * delta)
			continue
		if a["think"] <= 0.0:
			a["think"] = 0.7 + randf()
			a["wp"] = (a["wp"] + 1 + int(randf() * 3.0)) % m["wp"].size()
		var goal = m["wp"][a["wp"]]
		if a["bomb"] and host.bomb_state == 0:
			goal = m["a"] if a["team"] == 1 else m["b"]
		var dir = (goal - a["pos"]).normalized()
		a["aim"] = dir.angle()
		host.move_actor(a, dir * (62.0 + diff * 18.0) * delta)
		a["walk"] = float(a.get("walk", 0.0)) + a["pos"].distance_to(prev) * 0.16
