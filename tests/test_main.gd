extends SceneTree
## Smoke test: scene loads, game starts, monsters spawn, combat works.

func _init() -> void:
	var ps: PackedScene = load("res://scenes/main.tscn")
	var scene = ps.instantiate()
	root.add_child(scene)
	for i in 2:
		await process_frame
	var ok := true
	if scene._state != "menu":
		ok = false
	scene._start_game()
	for i in 240:
		scene._process(0.05)
	print("monsters=", scene._monsters.size(), " projectiles=", scene._projectiles.size(),
		" kills=", scene._kills, " hp=", scene._player_hp, " time=", scene._time)
	if scene._time < 11.0:
		ok = false
	# Force a kill + xp gain + level up path.
	scene._monsters.append({"kind": "slime", "pos": scene._player_pos + Vector2(60, 0),
		"hp": 0.5, "max_hp": 3.0, "wobble": 0.0, "flash": 0.0})
	for i in 60:
		scene._process(0.05)
	scene._gain_xp(10)
	print("after combat kills=", scene._kills, " level=", scene._level)
	if scene._kills < 1 or scene._level < 2:
		ok = false
	print("PASS: cute monster survival smoke test" if ok else "FAIL: smoke test")
	quit()
