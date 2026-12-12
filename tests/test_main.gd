extends SceneTree
## P2-01 smoke test: menu -> lobby -> hero select -> battle -> results.

func _init() -> void:
	var ps: PackedScene = load("res://scenes/main.tscn")
	var scene = ps.instantiate()
	root.add_child(scene)
	for i in 2:
		await process_frame
	var ok := true
	if scene._game.screen != GameManager.Screen.MAIN_MENU:
		ok = false
	scene._on_enter_lobby()
	if scene._game.screen != GameManager.Screen.LOBBY:
		ok = false
	scene._on_hero_chosen("mage")
	if scene._game.screen != GameManager.Screen.BATTLE:
		ok = false
	if scene._hero.name != "女巫" or scene._player_hp != 85.0:
		ok = false
	for i in 240:
		scene._player_hp = maxf(scene._player_hp, 60.0)
		if scene._choosing:
			scene._on_skill_chosen(0)
		scene._process(0.05)
	print("monsters=", scene._monsters.size(), " kills=", scene._game.run_kills,
		" hp=", scene._player_hp, " time=", scene._game.run_time)
	if scene._game.run_time < 11.0:
		ok = false
	var king_node: Node3D = scene._build_monster_node("king", MonsterData.TYPES.king)
	scene.add_child(king_node)
	scene._monsters.append({"kind": "king", "pos": scene._player_pos + Vector3(1.5, 0, 0),
		"hp": 0.5, "max_hp": 45.0, "wobble": 0.0, "flash": 0.0, "node": king_node})
	for i in 80:
		scene._player_hp = maxf(scene._player_hp, 60.0)
		if scene._choosing:
			scene._on_skill_chosen(0)
		scene._process(0.05)
	scene._gain_xp(10)
	print("after combat kills=", scene._game.run_kills, " level=", scene._level,
		" coins=", scene._game.run_coins)
	if scene._game.run_kills < 1 or scene._level < 2:
		ok = false
	if scene._hero_node == null or scene._joystick == null:
		ok = false
	# Joystick regression: touch near joystick must produce a move vector
	# and move the hero (P2-02 phone bug: gui consumed the touch).
	var center: Vector2 = scene._joystick.global_position + scene._joystick.size / 2.0
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.index = 0
	touch.position = center + Vector2(70, 0)
	scene._input(touch)
	var before: Vector3 = scene._player_pos
	for i in 20:
		scene._player_hp = maxf(scene._player_hp, 60.0)
		if scene._choosing:
			scene._on_skill_chosen(0)
		scene._process(0.05)
	print("joy_vector=", scene._joy_vector, " moved=", scene._player_pos - before)
	if scene._joy_vector.x < 0.5 or scene._player_pos.x - before.x < 0.5:
		ok = false
	touch.pressed = false
	scene._input(touch)
	# P2-03: first death revives at 50% HP, second death ends the run.
	scene._player_hp = 0.0
	for i in 80:
		if scene._choosing:
			scene._on_skill_chosen(0)
		scene._process(0.05)
	print("after first death hp=", scene._player_hp, " revives=", scene._revives_left)
	if scene._player_hp <= 0.0 or scene._revives_left != 0:
		ok = false
	if scene._game.screen != GameManager.Screen.BATTLE:
		ok = false
	scene._player_hp = 0.0
	scene._hurt_cooldown = 0.0
	for i in 40:
		if scene._choosing:
			scene._on_skill_chosen(0)
		scene._process(0.05)
	if scene._game.screen != GameManager.Screen.RESULTS:
		ok = false
	print("PASS: P2-01 flow test" if ok else "FAIL: P2-01 flow test")
	quit()
