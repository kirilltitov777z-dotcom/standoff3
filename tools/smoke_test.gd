extends SceneTree

# Дымовой тест STANDOFF 3 (Godot 4.5) для CI.
# Запуск: godot --headless -s tools/smoke_test.gd

const Maps3D = preload("res://scripts/maps_3d.gd")

var fails := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("SMOKE ok: " + what)
	else:
		fails += 1
		print("SMOKE FAIL: " + what)


func _init() -> void:
	call_deferred("run")


func run() -> void:
	var scene: PackedScene = load("res://levels/main/main.tscn")
	check(scene != null, "main.tscn loaded")
	if scene == null:
		quit(1)
		return
	var g = scene.instantiate()
	root.add_child(g)
	await process_frame
	await process_frame

	check(Maps3D.MAPS.size() == 2, "two maps")
	check(Maps3D.MAPS[0]["name"] == "ПЕСЧАНЫЙ ДВОР", "desert map")
	check(Maps3D.MAPS[1]["name"] == "КАМЕННЫЙ ГОРОД", "stone map")
	check(Maps3D.MAPS[0]["walls"].size() > 25, "desert geometry")
	check(Maps3D.MAPS[1]["walls"].size() > 25, "stone geometry")
	check(load("res://entities/player/player.tscn") != null, "FPS template player")
	check(load("res://scenes/bot_3d.tscn") != null, "3D bot")
	var wdb = root.get_node("WeaponDatabase")
	check(wdb.get_weapon("ak47") != null, "modular AK47 resource")
	check(wdb.get_weapon("pistol") != null, "modular pistol resource")
	check((root.get_node("Constants") as Node).get("PLAYER_SPEED") > 0.0, "state-driven player constants")
	check(g.screen == g.SC.MENU, "starts in menu")

	var m = Maps3D.new().build_map(0)
	root.add_child(m)
	await process_frame
	check(m.get_child_count() > 20, "3D map geometry built")
	m.queue_free()

	g.start_match(0)
	await process_frame
	await process_frame
	check(g.screen == g.SC.MATCH, "match started")
	check(g.bots.size() == 9, "5v5 with bots")
	check((root.get_node("Global") as Node).get("player") != null, "template player spawned")
	check(g.player_node.WEAPON_CONTROLLER.WEAPON_TYPE.name == &"ak47", "AK47 equipped")
	g.money = 10000
	g.buy_item("awp")
	check(g.player_node.WEAPON_CONTROLLER.WEAPON_TYPE.name == &"awp", "modular weapon swap")

	g._process(0.016)
	await process_frame

	if fails == 0:
		print("SMOKE RESULT: OK")
		quit(0)
	else:
		print("SMOKE RESULT: " + str(fails) + " FAILED")
		quit(1)
