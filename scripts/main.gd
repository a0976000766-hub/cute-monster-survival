extends Node3D
## 萌怪大冒險 battle scene (P2-02: 3D chibi heroes, top-down).
## Modular: data/ numbers, managers/ flow+save, ui/ menus.
## Project 2 only; never mix with Project 1 (Lost Island).
## Units: 1 unit = 10 px of the old 2D design; speeds scaled /10.

const PLAYER_RADIUS := 0.55
const SCALE := 0.1
const MONSTER_SCALE := 0.027
const SPEED_SCALE := 0.02

var _game := GameManager.new()
var _player := PlayerData.new()
var _hero: Dictionary = {}
var _menu: CanvasLayer

var _player_pos := Vector3.ZERO
var _player_hp := 100.0
var _level := 1
var _xp := 0
var _xp_next := 5
var _damage := 1.0
var _fire_interval := 0.5
var _fire_timer := 0.0
var _spawn_timer := 0.0
var _hurt_cooldown := 0.0
var _hurt_flash := 0.0
var _death_timer := -1.0
var _revives_left := 0
var _damage_numbers: Array[Dictionary] = []
var _walk_phase := 0.0
var _aim_dir := Vector3.FORWARD
var _mouse_aim := false
var _toast := ""
var _toast_timer := 0.0

var _monsters: Array[Dictionary] = []
var _projectiles: Array[Dictionary] = []
var _stars: Array[Dictionary] = []
var _coins: Array[Dictionary] = []

var _camera: Camera3D
var _hero_node: Node3D
var _hero_parts: Dictionary = {}
var _hero_hp_fill: MeshInstance3D
var _world: Node3D
var _hud: CanvasLayer
var _hp_bar: ProgressBar
var _xp_bar: ProgressBar
var _info_label: Label
var _toast_label: Label
var _joystick: Control
var _joy_vector := Vector2.ZERO
var _joy_touch_id := -1
var _joy_press_time := 0.0
var _joy_press_pos := Vector2.ZERO
var _joy_move_mode := false
var _skills_owned := {}
var _skill_timers := {}
var _shield_hp := 0.0
var _shield_regen_delay := 0.0
var _choosing := false
var _pending_choices := 0
var _choice_panel: PanelContainer
var _choice_buttons: Array[Button] = []
var _whirl_blades: Array[Node3D] = []
var _whirl_angle := 0.0
var _effects: Array[Dictionary] = []
var _boss_spawned := false
var _boss_bar: ProgressBar
var _boss_label: Label

var _rng := RandomNumberGenerator.new()
var _mat_cache: Dictionary = {}


func _mat(color: Color) -> StandardMaterial3D:
	if _mat_cache.has(color):
		return _mat_cache[color]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	_mat_cache[color] = m
	return m


func _mat_unique(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _sphere(parent: Node3D, pos: Vector3, radius: float, color: Color,
		squash_y := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 12
	mi.mesh = mesh
	mi.material_override = _mat(color)
	mi.position = pos
	mi.scale.y = squash_y
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _ready() -> void:
	_rng.randomize()
	_player.load_data()
	_hero = HeroData.HEROES[_player.selected_hero]
	_build_world()
	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_build_hero()
	_build_hud()
	_menu = load("res://scripts/ui/menu_ui.gd").new()
	add_child(_menu)
	_menu.start_pressed.connect(_on_enter_lobby)
	_menu.hero_chosen.connect(_on_hero_chosen)
	_menu.back_to_lobby.connect(_on_enter_lobby)
	_menu.play_again.connect(func() -> void: _on_hero_chosen(_player.selected_hero))
	_game.go_to(GameManager.Screen.MAIN_MENU)
	_menu.show_main_menu(_player)


func _build_world() -> void:
	_world = Node3D.new()
	add_child(_world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.72, 0.66)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 1.0
	env.environment = e
	_world.add_child(env)
	# Checker meadow via shader.
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var size := MonsterData.WORLD_SIZE * SCALE
	plane.size = Vector2(size, size)
	ground.mesh = plane
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 cell = floor(wp.xz / 4.0);
	float c = mod(cell.x + cell.y, 2.0);
	ALBEDO = mix(vec3(0.55, 0.82, 0.60), vec3(0.47, 0.76, 0.55), c);
	vec2 g = fract(wp.xz / 4.0);
	float sparkle = step(0.985, sin(wp.x * 12.9898 + wp.z * 78.233) * 43758.5453 - floor(sin(wp.x * 12.9898 + wp.z * 78.233) * 43758.5453));
	ALBEDO += vec3(0.35, 0.30, 0.10) * sparkle * step(0.92, g.x) * step(0.92, g.y);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = shader
	ground.material_override = sm
	_world.add_child(ground)
	# Border fence.
	var half := size / 2.0
	for i in 4:
		var pos: Vector3 = [Vector3(0, 0.4, -half), Vector3(0, 0.4, half),
			Vector3(-half, 0.4, 0), Vector3(half, 0.4, 0)][i]
		var sz := Vector3(size, 0.8, 0.4) if i < 2 else Vector3(0.4, 0.8, size)
		_box(_world, pos, sz, Color(0.45, 0.65, 0.40))
	# Flowers + trees decoration.
	for i in 140:
		var p := Vector3(_rng.randf_range(-half + 2, half - 2), 0.12,
			_rng.randf_range(-half + 2, half - 2))
		_sphere(_world, p, 0.16, Color(1.0, 0.75, 0.85), 0.6)
	for i in 26:
		var p := Vector3(_rng.randf_range(-half + 4, half - 4), 0,
			_rng.randf_range(-half + 4, half - 4))
		if p.length() < 8.0:
			continue
		_box(_world, p + Vector3(0, 0.7, 0), Vector3(0.45, 1.4, 0.45),
			Color(0.55, 0.38, 0.22))
		var magic := i % 3 == 0
		_sphere(_world, p + Vector3(0, 2.1, 0), 1.25,
			Color(0.45, 0.55, 0.85) if magic else Color(0.35, 0.72, 0.38))
		_sphere(_world, p + Vector3(0.7, 1.6, 0.3), 0.85,
			Color(0.60, 0.70, 0.95) if magic else Color(0.42, 0.78, 0.42))
	# Glowing mushrooms + crystals + fireflies (magic forest).
	for i in 46:
		var p := Vector3(_rng.randf_range(-half + 2, half - 2), 0,
			_rng.randf_range(-half + 2, half - 2))
		_box(_world, p + Vector3(0, 0.22, 0), Vector3(0.16, 0.44, 0.16),
			Color(0.95, 0.92, 0.85))
		_sphere(_world, p + Vector3(0, 0.52, 0), 0.34,
			Color(0.55, 0.85, 1.0) if i % 2 == 0 else Color(0.95, 0.55, 0.85), 0.55)
	for i in 22:
		var p := Vector3(_rng.randf_range(-half + 3, half - 3), 0,
			_rng.randf_range(-half + 3, half - 3))
		var crystal := _box(_world, p + Vector3(0, 0.55, 0),
			Vector3(0.34, 1.1, 0.34), Color(0.65, 0.55, 1.0))
		crystal.rotation_degrees = Vector3(12, _rng.randf_range(0, 360), 8)
	for i in 70:
		var p := Vector3(_rng.randf_range(-half + 2, half - 2),
			_rng.randf_range(0.8, 2.6), _rng.randf_range(-half + 2, half - 2))
		_sphere(_world, p, 0.07, Color(1.0, 0.95, 0.55))


func _build_hero() -> void:
	if _hero_node:
		_hero_node.queue_free()
	_hero_node = Node3D.new()
	_hero_node.scale = Vector3.ONE * 1.35
	add_child(_hero_node)
	_hero_parts.clear()
	# Character designs follow the user's pixel-art reference sheet:
	# knight (grey helm + spear), witch (purple hat/robe + crystal staff),
	# elf archer (blonde hair + green outfit + bow). Front = -Z.
	var skin := Color(1.0, 0.85, 0.70)
	var shadow := _sphere(_hero_node, Vector3(0, 0.03, 0), 0.55,
		Color(0, 0, 0, 0.18), 0.08)
	shadow.material_override = _mat_unique(Color(0, 0, 0, 0.18))
	var rig := Node3D.new()
	rig.name = "Rig"
	_hero_node.add_child(rig)
	_hero_parts["rig"] = rig
	var body_c: Color = _hero.body
	var body := _sphere(rig, Vector3(0, 0.66, 0), 0.56, body_c, 1.02)
	_hero_parts["body"] = body
	# Face (skin) slightly forward, eyes, cheeks.
	_sphere(rig, Vector3(0, 0.86, -0.30), 0.40, skin, 0.95)
	_sphere(rig, Vector3(-0.16, 0.92, -0.64), 0.07, Color(0.13, 0.16, 0.20))
	_sphere(rig, Vector3(0.16, 0.92, -0.64), 0.07, Color(0.13, 0.16, 0.20))
	_sphere(rig, Vector3(-0.30, 0.74, -0.56), 0.09, Color(1.0, 0.65, 0.70))
	_sphere(rig, Vector3(0.30, 0.74, -0.56), 0.09, Color(1.0, 0.65, 0.70))
	# Arms + feet with pivots for walk swing.
	for side in [-1.0, 1.0]:
		var arm_pivot := Node3D.new()
		arm_pivot.position = Vector3(side * 0.52, 0.82, 0)
		rig.add_child(arm_pivot)
		_sphere(arm_pivot, Vector3(side * 0.10, -0.26, 0), 0.16, body_c)
		_hero_parts["arm_l" if side < 0 else "arm_r"] = arm_pivot
		var foot_pivot := Node3D.new()
		foot_pivot.position = Vector3(side * 0.24, 0.26, 0)
		rig.add_child(foot_pivot)
		_sphere(foot_pivot, Vector3(0, -0.15, -0.08), 0.18,
			Color(0.35, 0.28, 0.24), 0.7)
		_hero_parts["foot_l" if side < 0 else "foot_r"] = foot_pivot
	match _player.selected_hero:
		"swordsman": # Knight: grey helmet dome, visor slits, spear.
			_sphere(rig, Vector3(0, 1.02, 0.02), 0.52, Color(0.78, 0.82, 0.88), 0.92)
			_box(rig, Vector3(0, 1.42, 0), Vector3(0.14, 0.22, 0.60),
				Color(0.65, 0.70, 0.78))
			for i in 5:
				_box(rig, Vector3(-0.24 + i * 0.12, 0.88, -0.52),
					Vector3(0.055, 0.30, 0.06), Color(0.16, 0.18, 0.22))
			_box(rig, Vector3(0, 0.48, -0.48), Vector3(0.62, 0.16, 0.10),
				Color(0.65, 0.70, 0.78))
			var spear := _box(rig, Vector3(0.82, 0.85, -0.15),
				Vector3(0.07, 1.70, 0.07), Color(0.60, 0.42, 0.24))
			spear.rotation_degrees.z = 6
			var tip := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.01
			cone.bottom_radius = 0.11
			cone.height = 0.42
			tip.mesh = cone
			tip.material_override = _mat(Color(0.95, 0.75, 0.35))
			tip.position = Vector3(0.73, 1.88, -0.15)
			rig.add_child(tip)
		"mage": # Witch: purple robe, big bent hat, white hair, crystal staff.
			_sphere(rig, Vector3(-0.42, 0.78, -0.18), 0.20, Color(0.95, 0.95, 0.98), 1.6)
			_sphere(rig, Vector3(0.42, 0.78, -0.18), 0.20, Color(0.95, 0.95, 0.98), 1.6)
			var brim := MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.top_radius = 0.72
			disc.bottom_radius = 0.72
			disc.height = 0.09
			brim.mesh = disc
			brim.material_override = _mat(Color(0.48, 0.22, 0.72))
			brim.position = Vector3(0, 1.28, 0)
			brim.rotation_degrees.z = -7
			rig.add_child(brim)
			var hat := MeshInstance3D.new()
			var cone2 := CylinderMesh.new()
			cone2.top_radius = 0.03
			cone2.bottom_radius = 0.46
			cone2.height = 0.95
			hat.mesh = cone2
			hat.material_override = _mat(Color(0.55, 0.28, 0.80))
			hat.position = Vector3(0.10, 1.72, 0)
			hat.rotation_degrees.z = -18
			rig.add_child(hat)
			_sphere(rig, Vector3(0, 0.62, -0.50), 0.13, Color(0.98, 0.80, 0.30))
			_box(rig, Vector3(-0.82, 0.85, -0.15), Vector3(0.07, 1.55, 0.07),
				Color(0.50, 0.34, 0.20))
			_sphere(rig, Vector3(-0.82, 1.72, -0.15), 0.19, Color(0.95, 0.45, 0.95), 1.35)
		"archer": # Elf archer: blonde hair, green outfit, bow.
			_sphere(rig, Vector3(0, 1.00, 0.16), 0.50, Color(0.98, 0.82, 0.35), 1.05)
			_sphere(rig, Vector3(-0.44, 0.72, -0.05), 0.19, Color(0.98, 0.82, 0.35), 1.7)
			_sphere(rig, Vector3(0.44, 0.72, -0.05), 0.19, Color(0.98, 0.82, 0.35), 1.7)
			_box(rig, Vector3(0, 0.44, -0.50), Vector3(0.58, 0.14, 0.10),
				Color(0.55, 0.38, 0.20))
			var bow := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.40
			torus.outer_radius = 0.48
			bow.mesh = torus
			bow.material_override = _mat(Color(0.60, 0.42, 0.22))
			bow.position = Vector3(0.78, 0.82, -0.25)
			bow.rotation_degrees = Vector3(0, 90, 0)
			rig.add_child(bow)
	# HP bar above hero (billboard quads).
	var bar_bg := _box(_hero_node, Vector3(0, 2.05, 0), Vector3(1.15, 0.14, 0.03),
		Color(0, 0, 0, 0.45))
	bar_bg.material_override = _mat_unique(Color(0, 0, 0, 0.45))
	(bar_bg.material_override as StandardMaterial3D).billboard_mode = \
		BaseMaterial3D.BILLBOARD_ENABLED
	_hero_hp_fill = _box(_hero_node, Vector3(0, 2.05, 0), Vector3(1.08, 0.09, 0.04),
		Color(0.45, 0.95, 0.50))
	_hero_hp_fill.material_override = _mat_unique(Color(0.45, 0.95, 0.50))
	(_hero_hp_fill.material_override as StandardMaterial3D).billboard_mode = \
		BaseMaterial3D.BILLBOARD_ENABLED


func _on_enter_lobby() -> void:
	_game.go_to(GameManager.Screen.LOBBY)
	_menu.show_lobby(_player)


func _on_hero_chosen(hero_id: String) -> void:
	_player.selected_hero = hero_id
	_player.save_data()
	_hero = HeroData.HEROES[hero_id]
	_build_hero()
	_start_battle()


func _start_battle() -> void:
	_game.start_run()
	_menu.hide_all()
	_clear_entities()
	_player_pos = Vector3.ZERO
	_player_hp = _hero.max_hp
	_level = 1
	_xp = 0
	_xp_next = 5
	_damage = _hero.damage
	_fire_interval = _hero.fire_interval
	_death_timer = -1.0
	_revives_left = SkillData.REVIVE_COUNT
	_boss_spawned = false
	if _boss_bar:
		_boss_bar.visible = false
		_boss_label.visible = false
	_skills_owned.clear()
	_skill_timers.clear()
	_shield_hp = 0.0
	_choosing = false
	_pending_choices = 0
	if _choice_panel:
		_choice_panel.visible = false
	for b in _whirl_blades:
		b.queue_free()
	_whirl_blades.clear()
	_toast = "%s 出發！怪物來了" % _hero.name
	_toast_timer = 2.5


func _clear_entities() -> void:
	for list in [_monsters, _projectiles, _stars, _coins]:
		for e in list:
			(e.node as Node3D).queue_free()
		list.clear()


func _end_battle() -> void:
	_game.go_to(GameManager.Screen.RESULTS)
	_game.run_level = _level
	_player.record_run(_game.run_time, _game.run_kills, _game.run_coins)
	_menu.show_results(_game.run_time, _game.run_kills, _level,
		_game.run_coins, _player)


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	_hp_bar = _make_bar(Vector2(18, 16), Vector2(300, 26), Color(0.95, 0.40, 0.50))
	_xp_bar = _make_bar(Vector2(18, 48), Vector2(300, 16), Color(0.35, 0.75, 1.0))
	_info_label = Label.new()
	_info_label.position = Vector2(18, 70)
	_info_label.add_theme_font_size_override("font_size", 26)
	_info_label.add_theme_color_override("font_color", Color(0.16, 0.30, 0.20))
	_hud.add_child(_info_label)
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.position = Vector2(-300, 90)
	_toast_label.size = Vector2(600, 50)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 38)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.15))
	_hud.add_child(_toast_label)
	_boss_label = Label.new()
	_boss_label.text = "森林巨獸"
	_boss_label.anchor_left = 0.5
	_boss_label.anchor_right = 0.5
	_boss_label.offset_left = -200
	_boss_label.offset_right = 200
	_boss_label.offset_top = 130
	_boss_label.offset_bottom = 175
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 36)
	_boss_label.add_theme_color_override("font_color", Color(0.85, 0.20, 0.15))
	_boss_label.visible = false
	_hud.add_child(_boss_label)
	_boss_bar = _make_bar(Vector2.ZERO, Vector2(700, 30), Color(0.85, 0.25, 0.20))
	_boss_bar.anchor_left = 0.5
	_boss_bar.anchor_right = 0.5
	_boss_bar.offset_left = -350
	_boss_bar.offset_right = 350
	_boss_bar.offset_top = 178
	_boss_bar.offset_bottom = 208
	_boss_bar.value = 100.0
	_boss_bar.visible = false
	# Virtual joystick (bottom-left), drawn by JoystickDraw below.
	_joystick = Control.new()
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.position = Vector2(30, -330)
	_joystick.size = Vector2(300, 300)
	_joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick.set_script(load("res://scripts/ui/joystick.gd"))
	_hud.add_child(_joystick)
	_load_joy_layout()
	_build_choice_panel()


func _make_bar(pos: Vector2, size_v: Vector2, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = size_v
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 100
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.25)
	bg.set_corner_radius_all(10)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(10)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	_hud.add_child(bar)
	return bar


func _format_time(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]


func _input(event: InputEvent) -> void:
	if _game.screen != GameManager.Screen.BATTLE or _choosing:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var center := _joystick.global_position + _joystick.size / 2.0
		if touch.pressed and touch.position.distance_to(center) < 240.0:
			_joy_touch_id = touch.index
			_joy_press_time = 0.0
			_joy_press_pos = touch.position
			_update_joy(touch.position)
		elif not touch.pressed and touch.index == _joy_touch_id:
			if _joy_move_mode:
				_save_joy_layout()
				_joy_move_mode = false
				_joystick.set("move_mode", false)
				_toast = "搖桿位置已固定"
				_toast_timer = 1.4
			_joy_touch_id = -1
			_joy_vector = Vector2.ZERO
			_joystick.set("knob", Vector2.ZERO)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_touch_id:
			if _joy_move_mode:
				# Drag by finger delta only (phone web lesson).
				_joystick.position += drag.relative
				var view := get_viewport().get_visible_rect().size
				_joystick.position.x = clampf(_joystick.position.x,
					-_joystick.global_position.x + 10.0,
					view.x - 210.0 - (_joystick.global_position.x - _joystick.position.x))
			else:
				if drag.position.distance_to(_joy_press_pos) > 110.0:
					_joy_press_time = -999.0 # moved: not a long press
				_update_joy(drag.position)
	elif event is InputEventMouseMotion:
		_mouse_aim = true


func _save_joy_layout() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("joystick", "global_position", _joystick.global_position)
	cfg.save("user://touch_layout.cfg")


func _load_joy_layout() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://touch_layout.cfg") == OK:
		var pos: Vector2 = cfg.get_value("joystick", "global_position", Vector2.ZERO)
		var view := get_viewport().get_visible_rect().size
		# Self-heal: discard off-screen saved positions.
		if pos.x > -50.0 and pos.y > -50.0 and pos.x < view.x - 100.0 \
				and pos.y < view.y - 100.0:
			_joystick.set_anchors_preset(Control.PRESET_TOP_LEFT)
			_joystick.global_position = pos


func _update_joy(screen_pos: Vector2) -> void:
	var center := _joystick.global_position + _joystick.size / 2.0
	var offset := screen_pos - center
	if offset.length() > 112.0:
		offset = offset.normalized() * 112.0
	_joy_vector = offset / 112.0
	_joystick.set("knob", offset)


func _process(delta: float) -> void:
	if _game.screen == GameManager.Screen.BATTLE:
		_update_battle(delta)
	_hud.visible = _game.screen == GameManager.Screen.BATTLE
	# Camera: angled top-down follow.
	# Portrait phones see far less horizontally: pull the camera back.
	var view := get_viewport().get_visible_rect().size
	var aspect: float = view.x / maxf(view.y, 1.0)
	var dist_mul := 1.0
	if aspect < 1.0:
		dist_mul = clampf(1.15 / maxf(aspect, 0.35), 1.6, 2.6)
	_camera.fov = 58.0 if aspect < 1.0 else 50.0
	var cam_target := _player_pos + Vector3(0, 14.5, 8.0) * dist_mul
	_camera.position = _camera.position.lerp(cam_target, minf(1.0, delta * 6.0)) \
		if _camera.position != Vector3.ZERO else cam_target
	_camera.look_at(_player_pos + Vector3(0, 0.5, -1.5), Vector3.UP)
	_hero_node.position = _player_pos
	_hp_bar.value = _player_hp / _hero.max_hp * 100.0
	_xp_bar.value = float(_xp) / float(_xp_next) * 100.0
	_info_label.text = "%s 等級 %d　擊敗 %d　金幣 %d　時間 %s" % [
		_hero.name, _level, _game.run_kills, _game.run_coins,
		_format_time(_game.run_time)]
	_toast_label.text = _toast if _toast_timer > 0.0 else ""
	if _hero_hp_fill:
		var ratio := clampf(_player_hp / _hero.max_hp, 0.0, 1.0)
		_hero_hp_fill.scale.x = maxf(ratio, 0.001)
		_hero_hp_fill.position.x = -0.54 * (1.0 - ratio)


func _update_battle(delta: float) -> void:
	if _choosing:
		return
	_game.run_time += delta
	_update_skills(delta)
	# Long-press joystick to enter move mode.
	if _joy_touch_id != -1 and not _joy_move_mode:
		_joy_press_time += delta
		if _joy_press_time > 0.5 and _joy_vector.length() < 0.35:
			_joy_move_mode = true
			_joy_vector = Vector2.ZERO
			_joystick.set("knob", Vector2.ZERO)
			_joystick.set("move_mode", true)
			_toast = "移動搖桿中，放開手指固定位置"
			_toast_timer = 1.6
	_toast_timer = maxf(0.0, _toast_timer - delta)
	_hurt_cooldown = maxf(0.0, _hurt_cooldown - delta)
	_hurt_flash = maxf(0.0, _hurt_flash - delta)

	if _death_timer >= 0.0:
		_death_timer += delta
		var rig: Node3D = _hero_parts.rig
		rig.rotation_degrees.x = -minf(_death_timer * 160.0, 88.0)
		rig.position.y = -minf(_death_timer * 0.25, 0.2)
		if _revives_left > 0:
			_toast = "復活倒數 %d" % maxi(0, int(ceil(SkillData.REVIVE_DELAY - _death_timer)))
			_toast_timer = 0.2
		if _death_timer > SkillData.REVIVE_DELAY and _revives_left > 0:
			_revives_left -= 1
			_death_timer = -1.0
			rig.rotation_degrees.x = 0.0
			rig.position.y = 0.0
			_player_hp = _hero.max_hp * SkillData.REVIVE_HP_RATIO
			_hurt_cooldown = 2.0
			_toast = "復活了！"
			_toast_timer = 2.0
			# Push nearby monsters back so revival is survivable.
			for m in _monsters:
				var away: Vector3 = m.pos - _player_pos
				away.y = 0
				if away.length() < 6.0 and away.length() > 0.01:
					m.pos += away.normalized() * 5.0
		elif _death_timer > 1.4 and _revives_left <= 0:
			_death_timer = -1.0
			rig.rotation_degrees.x = 0.0
			rig.position.y = 0.0
			_end_battle()
		return

	var move2 := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if _joy_vector.length() > 0.12:
		move2 = _joy_vector
	var move := Vector3(move2.x, 0, move2.y)
	if move.length() > 0.05:
		move = move.normalized()
		_player_pos += move * _hero.speed * SPEED_SCALE * delta
		_walk_phase += delta * 11.0
		if not _mouse_aim:
			_aim_dir = move
	var half := MonsterData.WORLD_SIZE * SCALE / 2.0 - PLAYER_RADIUS
	_player_pos.x = clampf(_player_pos.x, -half, half)
	_player_pos.z = clampf(_player_pos.z, -half, half)

	# Mouse aim: hero faces cursor ground point (desktop).
	if _mouse_aim and _joy_touch_id == -1:
		var mouse := get_viewport().get_mouse_position()
		var from := _camera.project_ray_origin(mouse)
		var dir := _camera.project_ray_normal(mouse)
		if absf(dir.y) > 0.001:
			var ground_point := from + dir * (-from.y / dir.y)
			var to_mouse := ground_point - _player_pos
			to_mouse.y = 0
			if to_mouse.length() > 0.6:
				_aim_dir = to_mouse.normalized()
	# Rotate hero toward aim smoothly.
	var target_yaw := atan2(-_aim_dir.x, -_aim_dir.z)
	_hero_node.rotation.y = lerp_angle(_hero_node.rotation.y, target_yaw,
		minf(1.0, delta * 12.0))
	# Walk animation: limb swing + bob; hurt flash.
	var swing := sin(_walk_phase) * (0.75 if move.length() > 0.05 else 0.0)
	(_hero_parts.arm_l as Node3D).rotation.x = swing
	(_hero_parts.arm_r as Node3D).rotation.x = -swing
	(_hero_parts.foot_l as Node3D).rotation.x = -swing
	(_hero_parts.foot_r as Node3D).rotation.x = swing
	(_hero_parts.rig as Node3D).position.y = absf(sin(_walk_phase)) * 0.09 \
		if move.length() > 0.05 else sin(Time.get_ticks_msec() * 0.003) * 0.03
	(_hero_parts.body as MeshInstance3D).material_override = \
		_mat(Color(1, 0.45, 0.45)) if _hurt_flash > 0.0 else _mat(_hero.body)

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = clampf(MonsterData.SPAWN_INTERVAL_START
			- _game.run_time * MonsterData.SPAWN_INTERVAL_DECAY,
			MonsterData.SPAWN_INTERVAL_MIN, MonsterData.SPAWN_INTERVAL_START)
		_spawn_monster()
	if not _boss_spawned and _game.run_time >= 120.0:
		_boss_spawned = true
		_spawn_boss()
	_update_boss_bar()
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = _fire_interval
		_fire()
	_update_projectiles(delta)
	_update_monsters(delta)
	_update_pickups(delta)
	_update_damage_numbers(delta)

	if _player_hp <= 0.0 and _death_timer < 0.0:
		_death_timer = 0.0
		_toast = "倒下了..."
		_toast_timer = 1.4


func _spawn_monster() -> void:
	if _monsters.size() >= MonsterData.MAX_ALIVE:
		return
	var t := _game.run_time
	var roll := _rng.randf()
	var kind := "slime"
	if t > 75.0 and roll < 0.05:
		kind = "king"
	elif t > 55.0 and roll < 0.20:
		kind = "skeleton"
	elif t > 35.0 and roll < 0.38:
		kind = "bat"
	elif t > 20.0 and roll < 0.55:
		kind = "goblin"
	elif t > 15.0 and roll < 0.72:
		kind = "jelly"
	elif t > 40.0 and roll < 0.85:
		kind = "grape"
	var data: Dictionary = MonsterData.TYPES[kind]
	var angle := _rng.randf_range(0.0, TAU)
	var pos := _player_pos + Vector3(cos(angle), 0, sin(angle)) * \
		_rng.randf_range(15.0, 18.0)
	var half := MonsterData.WORLD_SIZE * SCALE / 2.0 - 1.5
	pos.x = clampf(pos.x, -half, half)
	pos.z = clampf(pos.z, -half, half)
	var hp_scale := 1.0 + t * MonsterData.HP_SCALE_PER_SECOND
	var node := _build_monster_node(kind, data)
	node.position = pos
	add_child(node)
	_monsters.append({"kind": kind, "pos": pos, "hp": data.hp * hp_scale,
		"max_hp": data.hp * hp_scale, "wobble": _rng.randf_range(0.0, TAU),
		"flash": 0.0, "node": node, "state_timer": _rng.randf_range(1.2, 2.4),
		"dashing": 0.0})


func _build_monster_node(kind: String, data: Dictionary) -> Node3D:
	var node := Node3D.new()
	var r: float = data.radius * MONSTER_SCALE
	var fly_y := 1.15 if kind == "bat" else 0.0
	var body := _sphere(node, Vector3(0, r * 0.82 + fly_y, 0), r, data.color, 0.88)
	body.name = "Body"
	_sphere(node, Vector3(-r * 0.34, r * 1.02 + fly_y, -r * 0.82), r * 0.13,
		Color(0.15, 0.15, 0.20))
	_sphere(node, Vector3(r * 0.34, r * 1.02 + fly_y, -r * 0.82), r * 0.13,
		Color(0.15, 0.15, 0.20))
	_sphere(node, Vector3(-r * 0.62, r * 0.72 + fly_y, -r * 0.72), r * 0.18, data.cheek)
	_sphere(node, Vector3(r * 0.62, r * 0.72 + fly_y, -r * 0.72), r * 0.18, data.cheek)
	match kind:
		"boss": # Tree beast: trunk, canopy, branch arms, glowing eyes, antlers.
			_box(node, Vector3(0, r * 0.9, 0), Vector3(r * 1.15, r * 1.9, r * 1.0),
				Color(0.42, 0.30, 0.18))
			_sphere(node, Vector3(0, r * 2.25, 0), r * 1.15, Color(0.30, 0.62, 0.32))
			_sphere(node, Vector3(-r * 0.85, r * 1.95, 0.2), r * 0.8,
				Color(0.38, 0.70, 0.36))
			_sphere(node, Vector3(r * 0.85, r * 1.95, -0.2), r * 0.8,
				Color(0.45, 0.55, 0.85))
			for side in [-1.0, 1.0]:
				var arm := _box(node, Vector3(side * r * 1.05, r * 1.05, 0),
					Vector3(r * 0.95, r * 0.34, r * 0.34), Color(0.42, 0.30, 0.18))
				arm.rotation_degrees.z = side * 28.0
				_sphere(node, Vector3(side * r * 0.34, r * 1.28, -r * 0.55),
					r * 0.17, Color(1.0, 0.85, 0.25))
				var antler := _box(node, Vector3(side * r * 0.62, r * 2.95, 0),
					Vector3(0.14, r * 0.95, 0.14), Color(0.60, 0.45, 0.28))
				antler.rotation_degrees.z = side * -32.0
			_box(node, Vector3(0, r * 0.82, -r * 0.54), Vector3(r * 0.55, 0.12, 0.06),
				Color(0.15, 0.10, 0.06))
		"king":
			_box(node, Vector3(0, r * 1.78, 0), Vector3(r * 0.9, r * 0.42, r * 0.9),
				Color(1.0, 0.82, 0.25))
		"goblin": # Pointy ears + dagger.
			for side in [-1.0, 1.0]:
				var ear := MeshInstance3D.new()
				var cone := CylinderMesh.new()
				cone.top_radius = 0.01
				cone.bottom_radius = r * 0.22
				cone.height = r * 0.85
				ear.mesh = cone
				ear.material_override = _mat(data.color)
				ear.position = Vector3(side * r * 0.95, r * 1.15, 0)
				ear.rotation_degrees.z = side * -72.0
				node.add_child(ear)
			var dagger := _box(node, Vector3(r * 1.05, r * 0.55, -r * 0.4),
				Vector3(0.07, r * 0.9, 0.16), Color(0.85, 0.88, 0.92))
			dagger.rotation_degrees.x = 40
		"skeleton": # Dark eye sockets + rib lines.
			_sphere(node, Vector3(-r * 0.34, r * 1.02, -r * 0.86), r * 0.20,
				Color(0.10, 0.10, 0.12))
			_sphere(node, Vector3(r * 0.34, r * 1.02, -r * 0.86), r * 0.20,
				Color(0.10, 0.10, 0.12))
			for i in 3:
				_box(node, Vector3(0, r * (0.42 + i * 0.22), -r * 0.80),
					Vector3(r * 1.05, 0.06, 0.05), Color(0.55, 0.55, 0.52))
		"bat": # Flapping wings (animated in update).
			for side in [-1.0, 1.0]:
				var pivot := Node3D.new()
				pivot.name = "WingL" if side < 0 else "WingR"
				pivot.position = Vector3(side * r * 0.7, r * 0.95 + fly_y, 0)
				node.add_child(pivot)
				_sphere(pivot, Vector3(side * r * 0.75, 0, 0), r * 0.72,
					Color(0.55, 0.42, 0.78), 0.28)
			_sphere(node, Vector3(-r * 0.30, r * 1.55 + fly_y, 0), r * 0.20,
				data.color, 1.5)
			_sphere(node, Vector3(r * 0.30, r * 1.55 + fly_y, 0), r * 0.20,
				data.color, 1.5)
	# HP bar.
	var bg := _box(node, Vector3(0, r * 2.05 + fly_y, 0), Vector3(r * 1.8, 0.11, 0.03),
		Color(0, 0, 0, 0.45))
	bg.material_override = _mat_unique(Color(0, 0, 0, 0.45))
	(bg.material_override as StandardMaterial3D).billboard_mode = \
		BaseMaterial3D.BILLBOARD_ENABLED
	var fill := _box(node, Vector3(0, r * 2.05 + fly_y, 0), Vector3(r * 1.72, 0.07, 0.04),
		Color(0.45, 0.90, 0.45))
	fill.name = "HpFill"
	fill.material_override = _mat_unique(Color(0.45, 0.90, 0.45))
	(fill.material_override as StandardMaterial3D).billboard_mode = \
		BaseMaterial3D.BILLBOARD_ENABLED
	return node


func _fire() -> void:
	if _monsters.is_empty():
		return
	var nearest: Dictionary = {}
	var best := INF
	for m in _monsters:
		var d: float = _player_pos.distance_squared_to(m.pos)
		if d < best:
			best = d
			nearest = m
	var dir: Vector3 = (nearest.pos - _player_pos)
	dir.y = 0
	if dir.length() > _hero.attack_range:
		return
	dir = dir.normalized()
	var node := Node3D.new()
	_sphere(node, Vector3(0, 0.85, 0), _hero.projectile_radius * SCALE * 0.55,
		_hero.projectile)
	node.position = _player_pos + dir * (PLAYER_RADIUS + 0.25)
	add_child(node)
	_projectiles.append({"pos": node.position,
		"vel": dir * _hero.projectile_speed * SPEED_SCALE, "life": 1.4, "node": node})


func _update_projectiles(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for p in _projectiles:
		p.pos += p.vel * delta
		p.life -= delta
		(p.node as Node3D).position = p.pos
		var hit := false
		for m in _monsters:
			var data: Dictionary = MonsterData.TYPES[m.kind]
			if p.pos.distance_to(m.pos) < data.radius * MONSTER_SCALE + _hero.projectile_radius * SCALE:
				var kind_p: String = str(p.get("kind", "basic"))
				if kind_p == "fireball":
					for m2 in _monsters:
						if p.pos.distance_to(m2.pos) < float(p.aoe):
							m2.hp -= float(p.damage)
							m2.flash = 0.15
							_spawn_damage_number(m2.pos, float(p.damage), false)
					var boom := Node3D.new()
					_sphere(boom, Vector3(0, 0.8, 0), float(p.aoe) * 0.8,
						Color(1.0, 0.55, 0.20, 0.55))
					boom.position = p.pos
					add_child(boom)
					_effects.append({"node": boom, "life": 0.28})
					hit = true
					break
				var is_crit: bool = _rng.randf() < _hero.crit_chance
				var dealt: float = _damage * (SkillData.CRIT_MULTIPLIER if is_crit else 1.0)
				if kind_p == "ice":
					dealt = float(p.damage)
					m.slow_timer = float(p.slow)
				m.hp -= dealt
				m.flash = 0.12
				var kb: Vector3 = p.vel
				kb.y = 0
				if kb.length() > 0.01:
					m.pos += kb.normalized() * _hero.knockback
				_spawn_damage_number(m.pos, dealt, is_crit)
				hit = true
				break
		if hit or p.life <= 0.0:
			(p.node as Node3D).queue_free()
		else:
			kept.append(p)
	_projectiles = kept


func _update_monsters(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for m in _monsters:
		var data: Dictionary = MonsterData.TYPES[m.kind]
		m.flash = maxf(0.0, m.flash - delta)
		m.wobble += delta * 7.0
		if m.hp <= 0.0:
			_game.run_kills += 1
			for i in int(data.xp):
				_spawn_pickup(_stars, m.pos, Color(1.0, 0.85, 0.25), 0.20)
			if _rng.randf() < data.coin_chance:
				_spawn_pickup(_coins, m.pos, Color(1.0, 0.82, 0.25), 0.22)
			(m.node as Node3D).queue_free()
			continue
		var to_player: Vector3 = _player_pos - m.pos
		to_player.y = 0
		var reach: float = data.radius * MONSTER_SCALE + PLAYER_RADIUS - 0.15
		if to_player.length() > reach:
			var dir := to_player.normalized()
			var speed_mul := 1.0
			match str(data.get("behavior", "chase")):
				"dash":
					m.state_timer -= delta
					if m.dashing > 0.0:
						m.dashing -= delta
						speed_mul = 3.2
					elif m.state_timer <= 0.0 and to_player.length() < 7.0:
						m.dashing = 0.38
						m.state_timer = _rng.randf_range(1.6, 2.6)
				"sine":
					var side := Vector3(-dir.z, 0, dir.x)
					dir = (dir + side * sin(m.wobble * 1.7) * 0.85).normalized()
			if m.kind == "boss":
				m.summon_timer = float(m.summon_timer) - delta
				if float(m.summon_timer) <= 0.0:
					m.summon_timer = 7.0
					for s_i in 3:
						_spawn_minion(m.pos)
				if float(m.slam_timer) > 0.0:
					m.slam_timer = float(m.slam_timer) - delta
					speed_mul = 0.0
					if float(m.slam_timer) <= 0.0:
						_boss_slam(m.pos)
				elif to_player.length() < 4.6:
					m.slam_timer = 0.85
					var ring := Node3D.new()
					_sphere(ring, Vector3(0, 0.06, 0), 3.6,
						Color(1.0, 0.25, 0.15, 0.40), 0.05)
					ring.position = m.pos
					add_child(ring)
					_effects.append({"node": ring, "life": 0.85})
			var slow_mul := 1.0
			if float(m.get("slow_timer", 0.0)) > 0.0:
				m.slow_timer = float(m.slow_timer) - delta
				slow_mul = 0.45
			m.pos += dir * data.speed * SPEED_SCALE * speed_mul * slow_mul * delta
		elif _hurt_cooldown <= 0.0:
			var dmg: float = data.damage
			if _shield_hp > 0.0:
				var absorbed := minf(_shield_hp, dmg)
				_shield_hp -= absorbed
				dmg -= absorbed
			_shield_regen_delay = 4.0
			_player_hp -= dmg
			_hurt_cooldown = SkillData.HURT_COOLDOWN
			_hurt_flash = 0.25
			_toast = "好痛！"
			_toast_timer = 0.8
		var node := m.node as Node3D
		node.position = m.pos
		if to_player.length() > 0.1:
			node.rotation.y = atan2(-to_player.x, -to_player.z)
		var body := node.get_node("Body") as MeshInstance3D
		body.scale.y = 0.88 + sin(m.wobble) * 0.10
		body.material_override = _mat(Color(1, 1, 1)) if m.flash > 0.0 \
			else _mat(data.color)
		if m.kind == "bat":
			var flap := sin(m.wobble * 3.2) * 0.85
			(node.get_node("WingL") as Node3D).rotation.z = flap
			(node.get_node("WingR") as Node3D).rotation.z = -flap
			node.position.y = sin(m.wobble * 1.6) * 0.22
		var fill := node.get_node("HpFill") as MeshInstance3D
		var ratio := clampf(m.hp / m.max_hp, 0.0, 1.0)
		fill.scale.x = maxf(ratio, 0.001)
		fill.visible = m.hp < m.max_hp
		kept.append(m)
	_monsters = kept


func _spawn_pickup(list: Array[Dictionary], pos: Vector3, color: Color,
		radius: float) -> void:
	var node := Node3D.new()
	_sphere(node, Vector3(0, 0.45, 0), radius, color, 1.25)
	node.position = pos + Vector3(_rng.randf_range(-0.6, 0.6), 0,
		_rng.randf_range(-0.6, 0.6))
	add_child(node)
	list.append({"pos": node.position, "spin": _rng.randf_range(0.0, TAU),
		"node": node})


func _update_pickups(delta: float) -> void:
	_stars = _update_pickup_list(_stars, delta, func() -> void: _gain_xp(1))
	_coins = _update_pickup_list(_coins, delta,
		func() -> void: _game.run_coins += 1)


func _update_pickup_list(list: Array[Dictionary], delta: float,
		on_pick: Callable) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for s in list:
		s.spin += delta * 4.0
		var d: float = s.pos.distance_to(_player_pos)
		if d < 3.6:
			s.pos = s.pos.move_toward(_player_pos, 10.5 * delta)
		(s.node as Node3D).position = s.pos + Vector3(0, sin(s.spin) * 0.12, 0)
		(s.node as Node3D).rotation.y = s.spin
		if d < PLAYER_RADIUS + 0.35:
			on_pick.call()
			(s.node as Node3D).queue_free()
		else:
			kept.append(s)
	return kept


func _gain_xp(amount: int) -> void:
	_xp += amount
	while _xp >= _xp_next:
		_xp -= _xp_next
		_level += 1
		_xp_next = int(_xp_next * 1.45) + 2
		_damage += SkillData.LEVEL_DAMAGE_GAIN
		_fire_interval = maxf(SkillData.LEVEL_MIN_INTERVAL,
			_fire_interval * SkillData.LEVEL_INTERVAL_FACTOR)
		_player_hp = minf(_hero.max_hp, _player_hp + SkillData.LEVEL_HEAL)
		_toast = "升級了！等級 %d" % _level
		_toast_timer = 2.2
		_pending_choices += 1
	if _pending_choices > 0 and not _choosing:
		_show_choices()


func _spawn_damage_number(pos: Vector3, amount: float, is_crit: bool) -> void:
	var label := Label3D.new()
	label.text = ("暴擊 %d" % int(round(amount * 10.0))) if is_crit \
		else str(int(round(amount * 10.0)))
	label.font_size = 72 if is_crit else 52
	label.modulate = Color(1.0, 0.45, 0.20) if is_crit else Color(1, 1, 1)
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = pos + Vector3(_rng.randf_range(-0.3, 0.3), 1.6, 0)
	add_child(label)
	_damage_numbers.append({"node": label, "life": 0.8})


func _update_damage_numbers(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for d in _damage_numbers:
		d.life -= delta
		var label := d.node as Label3D
		label.position.y += delta * 1.6
		label.modulate.a = clampf(d.life / 0.8, 0.0, 1.0)
		if d.life <= 0.0:
			label.queue_free()
		else:
			kept.append(d)
	_damage_numbers = kept


func _build_choice_panel() -> void:
	_choice_panel = PanelContainer.new()
	_choice_panel.anchor_left = 0.5
	_choice_panel.anchor_right = 0.5
	_choice_panel.anchor_top = 0.5
	_choice_panel.anchor_bottom = 0.5
	_choice_panel.offset_left = -330
	_choice_panel.offset_right = 330
	_choice_panel.offset_top = -230
	_choice_panel.offset_bottom = 230
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.16, 0.28, 0.96)
	style.corner_radius_top_left = 24
	style.corner_radius_top_right = 24
	style.corner_radius_bottom_left = 24
	style.corner_radius_bottom_right = 24
	_choice_panel.add_theme_stylebox_override("panel", style)
	_choice_panel.visible = false
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	_choice_panel.add_child(vbox)
	var title := Label.new()
	title.text = "升級！選擇一個技能"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	vbox.add_child(title)
	for i in 3:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(600, 140)
		btn.add_theme_font_size_override("font_size", 42)
		btn.pressed.connect(_on_skill_chosen.bind(i))
		vbox.add_child(btn)
		_choice_buttons.append(btn)
	_hud.add_child(_choice_panel)


var _current_choices: Array[String] = []


func _show_choices() -> void:
	var pool: Array[String] = []
	for id in SkillData.SKILLS:
		if id != "bubble":
			pool.append(id)
	pool.shuffle()
	_current_choices = pool.slice(0, 3)
	for i in 3:
		var id: String = _current_choices[i]
		var info: Dictionary = SkillData.SKILLS[id]
		var lv: int = int(_skills_owned.get(id, 0))
		_choice_buttons[i].text = "%s Lv.%d\n%s" % [info.name, lv + 1, info.desc]
	var view := get_viewport().get_visible_rect().size
	var w := minf(920.0, view.x - 48.0)
	_choice_panel.offset_left = -w / 2.0
	_choice_panel.offset_right = w / 2.0
	_choice_panel.offset_top = -300
	_choice_panel.offset_bottom = 300
	_choice_panel.visible = true
	_choosing = true


func _on_skill_chosen(index: int) -> void:
	var id: String = _current_choices[index]
	_skills_owned[id] = int(_skills_owned.get(id, 0)) + 1
	if id == "shield":
		_shield_hp = 15.0 * int(_skills_owned[id])
	if id == "whirlwind":
		_rebuild_whirl_blades()
	_pending_choices -= 1
	_choice_panel.visible = false
	_choosing = false
	_toast = "學會 %s Lv.%d" % [SkillData.SKILLS[id].name, int(_skills_owned[id])]
	_toast_timer = 1.8
	if _pending_choices > 0:
		_show_choices()


func _rebuild_whirl_blades() -> void:
	for b in _whirl_blades:
		b.queue_free()
	_whirl_blades.clear()
	var count: int = int(_skills_owned.get("whirlwind", 0))
	for i in count:
		var blade := Node3D.new()
		_box(blade, Vector3.ZERO, Vector3(0.16, 0.9, 0.42), Color(0.75, 0.95, 1.0))
		add_child(blade)
		_whirl_blades.append(blade)


func _nearest_monster(max_dist: float) -> Dictionary:
	var best := {}
	var best_d := max_dist * max_dist
	for m in _monsters:
		var d: float = _player_pos.distance_squared_to(m.pos)
		if d < best_d:
			best_d = d
			best = m
	return best


func _update_skills(delta: float) -> void:
	# Effects cleanup.
	var kept_fx: Array[Dictionary] = []
	for fx in _effects:
		fx.life -= delta
		if fx.life > 0.0:
			kept_fx.append(fx)
		else:
			(fx.node as Node3D).queue_free()
	_effects = kept_fx
	# Heal regen + shield regen.
	var heal_lv: int = int(_skills_owned.get("heal", 0))
	if heal_lv > 0:
		_player_hp = minf(_hero.max_hp, _player_hp + 0.9 * heal_lv * delta)
	var shield_lv: int = int(_skills_owned.get("shield", 0))
	if shield_lv > 0:
		_shield_regen_delay = maxf(0.0, _shield_regen_delay - delta)
		if _shield_regen_delay <= 0.0:
			_shield_hp = minf(15.0 * shield_lv, _shield_hp + 2.5 * delta)
	# Timed offensive skills.
	for id in ["fireball", "ice_arrow", "lightning"]:
		var lv: int = int(_skills_owned.get(id, 0))
		if lv <= 0:
			continue
		var timer: float = float(_skill_timers.get(id, 0.5)) - delta
		if timer <= 0.0:
			timer = SkillData.SKILL_INTERVAL[id]
			_cast_skill(id, lv)
		_skill_timers[id] = timer
	# Whirlwind blades orbit and damage.
	if not _whirl_blades.is_empty():
		_whirl_angle += delta * 3.4
		var lv: int = int(_skills_owned.get("whirlwind", 1))
		var tick: float = float(_skill_timers.get("whirlwind", 0.0)) - delta
		var do_damage := tick <= 0.0
		if do_damage:
			tick = 0.4
		_skill_timers["whirlwind"] = tick
		for i in _whirl_blades.size():
			var a := _whirl_angle + TAU * float(i) / float(_whirl_blades.size())
			var bp := _player_pos + Vector3(cos(a), 0.8, sin(a)) * 2.3
			_whirl_blades[i].position = bp
			_whirl_blades[i].rotation.y = -a
			if do_damage:
				for m in _monsters:
					if bp.distance_to(m.pos) < 1.15:
						m.hp -= 1.2 + 0.9 * lv
						m.flash = 0.12
						_spawn_damage_number(m.pos, 1.2 + 0.9 * lv, false)


func _cast_skill(id: String, lv: int) -> void:
	match id:
		"fireball":
			var target := _nearest_monster(16.0)
			if target.is_empty():
				return
			var dir: Vector3 = target.pos - _player_pos
			dir.y = 0
			dir = dir.normalized()
			var node := Node3D.new()
			_sphere(node, Vector3(0, 0.9, 0), 0.42, Color(1.0, 0.45, 0.15))
			_sphere(node, Vector3(0, 0.9, 0), 0.26, Color(1.0, 0.80, 0.30))
			node.position = _player_pos + dir * 0.8
			add_child(node)
			_projectiles.append({"pos": node.position, "vel": dir * 9.0,
				"life": 1.8, "node": node, "kind": "fireball",
				"damage": 3.0 + 2.0 * lv, "aoe": 2.4 + 0.3 * lv})
		"ice_arrow":
			var target := _nearest_monster(15.0)
			if target.is_empty():
				return
			var dir: Vector3 = target.pos - _player_pos
			dir.y = 0
			dir = dir.normalized()
			var node := Node3D.new()
			var shard := _box(node, Vector3(0, 0.9, 0), Vector3(0.18, 0.18, 0.85),
				Color(0.55, 0.85, 1.0))
			shard.rotation.y = atan2(dir.x, dir.z)
			node.position = _player_pos + dir * 0.8
			add_child(node)
			_projectiles.append({"pos": node.position, "vel": dir * 13.0,
				"life": 1.4, "node": node, "kind": "ice",
				"damage": 1.6 + 1.1 * lv, "slow": 1.6 + 0.4 * lv})
		"lightning":
			if _monsters.is_empty():
				return
			var shuffled := _monsters.duplicate()
			shuffled.shuffle()
			var count := mini(1 + lv, shuffled.size())
			for i in count:
				var m: Dictionary = shuffled[i]
				var dmg := 2.5 + 1.6 * lv
				m.hp -= dmg
				m.flash = 0.15
				_spawn_damage_number(m.pos, dmg, false)
				var bolt := Node3D.new()
				_box(bolt, Vector3(0, 2.6, 0), Vector3(0.22, 5.2, 0.22),
					Color(1.0, 0.95, 0.45))
				bolt.position = m.pos
				add_child(bolt)
				_effects.append({"node": bolt, "life": 0.22})


func _spawn_boss() -> void:
	_toast = "警告！森林巨獸出現了！"
	_toast_timer = 3.0
	var data: Dictionary = MonsterData.TYPES["boss"]
	var angle := _rng.randf_range(0.0, TAU)
	var pos := _player_pos + Vector3(cos(angle), 0, sin(angle)) * 17.0
	var half := MonsterData.WORLD_SIZE * SCALE / 2.0 - 3.0
	pos.x = clampf(pos.x, -half, half)
	pos.z = clampf(pos.z, -half, half)
	var node := _build_monster_node("boss", data)
	node.position = pos
	add_child(node)
	_monsters.append({"kind": "boss", "pos": pos, "hp": data.hp,
		"max_hp": data.hp, "wobble": 0.0, "flash": 0.0, "node": node,
		"state_timer": 4.0, "dashing": 0.0, "slam_timer": 0.0,
		"summon_timer": 6.0})
	if _boss_bar:
		_boss_bar.visible = true
		_boss_label.visible = true


func _update_boss_bar() -> void:
	if not _boss_bar or not _boss_bar.visible:
		return
	for m in _monsters:
		if m.kind == "boss":
			_boss_bar.value = clampf(m.hp / m.max_hp * 100.0, 0.0, 100.0)
			return
	_boss_bar.visible = false
	_boss_label.visible = false
	_toast = "森林巨獸被打敗了！大量金幣！"
	_toast_timer = 3.0
	_game.run_coins += 50


func _spawn_minion(near: Vector3) -> void:
	var data: Dictionary = MonsterData.TYPES["slime"]
	var pos := near + Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-3, 3))
	var node := _build_monster_node("slime", data)
	node.position = pos
	add_child(node)
	_monsters.append({"kind": "slime", "pos": pos, "hp": data.hp * 2.0,
		"max_hp": data.hp * 2.0, "wobble": _rng.randf_range(0.0, TAU),
		"flash": 0.0, "node": node, "state_timer": 2.0, "dashing": 0.0})


func _boss_slam(at: Vector3) -> void:
	var boom := Node3D.new()
	_sphere(boom, Vector3(0, 0.5, 0), 3.4, Color(0.55, 0.40, 0.22, 0.65), 0.45)
	boom.position = at
	add_child(boom)
	_effects.append({"node": boom, "life": 0.35})
	if _player_pos.distance_to(at) < 3.9 and _hurt_cooldown <= 0.0:
		var dmg := 26.0
		if _shield_hp > 0.0:
			var absorbed := minf(_shield_hp, dmg)
			_shield_hp -= absorbed
			dmg -= absorbed
		_player_hp -= dmg
		_hurt_cooldown = SkillData.HURT_COOLDOWN
		_hurt_flash = 0.25
		_toast = "被森林巨獸重擊！"
		_toast_timer = 1.4
