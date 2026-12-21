extends SceneTree

const MapsData = preload("res://scripts/maps.gd")
const ShopData = preload("res://scripts/shop.gd")

# Дымовой тест STANDOFF 3 для CI.
# Запуск: godot --headless -s tools/smoke_test.gd

var fails = 0
var g = null


func check(cond, what):
	if cond:
		print("SMOKE ok: " + what)
	else:
		fails += 1
		print("SMOKE FAIL: " + what)


func _init():
	call_deferred("run")


func run():
	var scene = load("res://scenes/main.tscn")
	check(scene != null, "main.tscn loaded")
	if scene == null:
		quit(1)
		return
	g = scene.instance()
	get_root().add_child(g)
	yield(self, "idle_frame")
	yield(self, "idle_frame")

	check(g.map_list.size() == 2, "two maps")
	check(g.map_list[0]["name"] == "ПЕСЧАНЫЙ ДВОР", "desert map name")
	check(g.map_list[1]["name"] == "КАМЕННЫЙ ГОРОД", "stone map name")
	check(g.map_list[0]["walls"].size() > 25, "desert geometry")
	check(g.map_list[1]["walls"].size() > 25, "stone geometry")
	check(g.MENU_ITEMS.size() == 9, "menu has 9 items")
	check(g.knives.size() == 6, "six knives")
	check(g.skins.size() == 4, "four procedural skins")
	check(g.buy_items.size() == 9, "buy menu items")
	check(g.font_ok, "font imported")
	check(g.bots_ai != null, "bots AI script attached")
	check(g.bots_ai.host == g, "bots AI host bound")
	check(MapsData.build().size() == 2, "maps module")
	check(ShopData.items().size() == 9, "shop module")

	g.start_match(true)
	yield(self, "idle_frame")
	check(g.actors.size() == 10, "5v5 match")
	check(g.screen == 1, "match screen")
	check(g.player["alive"], "player alive")
	check(g.round_time > 0.0, "round timer")

	# покупка
	g.money = 10000
	g.buy_action(3)
	check(g.player["weapon"] == 3, "AWP bought")
	var m0 = g.money
	g.buy_action(4)
	check(g.player["armor"] == 100 and g.money < m0, "armor bought")
	g.money = 0
	var w = g.player["weapon"]
	g.buy_action(2)
	check(g.player["weapon"] == w, "no money -> gray buy")

	# ножи и скины
	g.knife_index = 5
	g.inspect_t = 0.001
	g._process(0.1)
	check(g.inspect_t > 0.0, "knife inspect anim")
	g.skin_index = 3
	check(g.skins[3]["r"] == "МИФ", "myth skin")

	# кастомизация
	g.layout_buttons[0]["s"] = 120
	g.save_cfg()
	var s0 = g.layout_buttons[0]["s"]
	g.layout_buttons[0]["s"] = 60
	g.load_cfg()
	check(g.layout_buttons[0]["s"] == s0, "layout saved")

	# секретка
	g.secret_on = true
	check(g.secret_on, "secret toggles")
	g.secret_on = false

	# раунд
	g.end_round(0, "TEST")
	check(g.score[0] == 1, "round score")
	check(g.round_no == 2, "next round")

	g._process(0.016)
	yield(self, "idle_frame")

	if fails == 0:
		print("SMOKE RESULT: OK")
		quit(0)
	else:
		print("SMOKE RESULT: " + str(fails) + " FAILED")
		quit(1)
