extends Node2D
## 萌怪大冒險 (Cute Monster Survival) — MVP.
## Top-down cute survival: move, auto bubble skill, slime waves,
## XP stars, level ups, timer. Everything drawn in code (no shared
## assets with the Lost Island game). Touch: drag to move.

const PLAYER_RADIUS := 30.0
const PLAYER_SPEED := 270.0
const PLAYER_MAX_HP := 100.0

var _state := "menu" # menu | playing | over
var _player_pos := Vector2.ZERO
var _player_hp := PLAYER_MAX_HP
var _level := 1
var _xp := 0
var _xp_next := 5
var _kills := 0
var _time := 0.0
var _damage := 1.0
var _fire_interval := 0.55
var _fire_timer := 0.0
var _spawn_timer := 0.0
var _hurt_cooldown := 0.0
var _facing := 1.0
var _bob := 0.0
var _toast := ""
var _toast_timer := 0.0

var _monsters: Array[Dictionary] = []
var _projectiles: Array[Dictionary] = []
var _stars: Array[Dictionary] = []
var _flowers: Array[Vector2] = []

var _camera: Camera2D
var _hud: CanvasLayer
var _hp_bar: ProgressBar
var _xp_bar: ProgressBar
var _info_label: Label
var _toast_label: Label
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _panel_button: Button

var _touch_active := false
var _touch_origin := Vector2.ZERO
var _touch_current := Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_camera = Camera2D.new()
	add_child(_camera)
	_camera.make_current()
	for i in 220:
		_flowers.append(Vector2(
			_rng.randf_range(-GameData.WORLD_SIZE / 2, GameData.WORLD_SIZE / 2),
			_rng.randf_range(-GameData.WORLD_SIZE / 2, GameData.WORLD_SIZE / 2)))
	_build_hud()
	_show_menu()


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
	_toast_label.position = Vector2(-250, 90)
	_toast_label.size = Vector2(500, 50)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 38)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.15))
	_hud.add_child(_toast_label)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.position = Vector2(-260, -190)
	_panel.size = Vector2(520, 380)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.94)
	style.corner_radius_top_left = 28
	style.corner_radius_top_right = 28
	style.corner_radius_bottom_left = 28
	style.corner_radius_bottom_right = 28
	style.content_margin_left = 36
	style.content_margin_right = 36
	style.content_margin_top = 30
	style.content_margin_bottom = 30
	_panel.add_theme_stylebox_override("panel", style)
	_hud.add_child(_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	_panel.add_child(vbox)
	_panel_title = Label.new()
	_panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_title.add_theme_font_size_override("font_size", 52)
	_panel_title.add_theme_color_override("font_color", Color(0.20, 0.55, 0.35))
	vbox.add_child(_panel_title)
	_panel_body = Label.new()
	_panel_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_body.add_theme_font_size_override("font_size", 26)
	_panel_body.add_theme_color_override("font_color", Color(0.30, 0.35, 0.30))
	vbox.add_child(_panel_body)
	_panel_button = Button.new()
	_panel_button.custom_minimum_size = Vector2(280, 72)
	_panel_button.add_theme_font_size_override("font_size", 32)
	_panel_button.pressed.connect(_on_panel_button)
	vbox.add_child(_panel_button)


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
	bg.corner_radius_top_left = 10
	bg.corner_radius_top_right = 10
	bg.corner_radius_bottom_left = 10
	bg.corner_radius_bottom_right = 10
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.corner_radius_top_left = 10
	fill.corner_radius_top_right = 10
	fill.corner_radius_bottom_left = 10
	fill.corner_radius_bottom_right = 10
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	_hud.add_child(bar)
	return bar


func _show_menu() -> void:
	_state = "menu"
	_panel.visible = true
	_panel_title.text = "萌怪大冒險"
	_panel_body.text = "Cute Monster Survival\n\n移動：WASD／方向鍵／手指拖曳\n泡泡會自動攻擊最近的怪物\n收集星星升級，活得越久越好！"
	_panel_button.text = "開始冒險"


func _show_game_over() -> void:
	_state = "over"
	_panel.visible = true
	_panel_title.text = "冒險結束"
	_panel_body.text = "存活時間：%s\n擊敗怪物：%d\n到達等級：%d\n\n小萌怪辛苦了，再試一次吧！" % [
		_format_time(_time), _kills, _level]
	_panel_button.text = "再玩一次"


func _on_panel_button() -> void:
	_start_game()


func _start_game() -> void:
	_state = "playing"
	_panel.visible = false
	_player_pos = Vector2.ZERO
	_player_hp = PLAYER_MAX_HP
	_level = 1
	_xp = 0
	_xp_next = 5
	_kills = 0
	_time = 0.0
	_damage = GameData.SKILL_BUBBLE.base_damage
	_fire_interval = GameData.SKILL_BUBBLE.base_interval
	_monsters.clear()
	_projectiles.clear()
	_stars.clear()
	_toast = "怪物來了，小心！"
	_toast_timer = 2.5


func _format_time(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_touch_active = true
			_touch_origin = touch.position
			_touch_current = touch.position
		else:
			_touch_active = false
	elif event is InputEventScreenDrag:
		_touch_current = (event as InputEventScreenDrag).position


func _process(delta: float) -> void:
	if _state == "playing":
		_update_game(delta)
	_camera.position = _player_pos
	_hp_bar.value = _player_hp / PLAYER_MAX_HP * 100.0
	_xp_bar.value = float(_xp) / float(_xp_next) * 100.0
	_info_label.text = "等級 %d　擊敗 %d　時間 %s" % [_level, _kills, _format_time(_time)]
	_toast_label.text = _toast if _toast_timer > 0.0 else ""
	queue_redraw()


func _update_game(delta: float) -> void:
	_time += delta
	_toast_timer = maxf(0.0, _toast_timer - delta)
	_hurt_cooldown = maxf(0.0, _hurt_cooldown - delta)

	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if _touch_active:
		var drag := _touch_current - _touch_origin
		if drag.length() > 24.0:
			move = drag.normalized()
	if move.length() > 0.05:
		_player_pos += move.normalized() * PLAYER_SPEED * delta
		_facing = signf(move.x) if absf(move.x) > 0.1 else _facing
		_bob += delta * 11.0
	var half := GameData.WORLD_SIZE / 2.0 - PLAYER_RADIUS
	_player_pos.x = clampf(_player_pos.x, -half, half)
	_player_pos.y = clampf(_player_pos.y, -half, half)

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = clampf(1.15 - _time * 0.006, 0.32, 1.15)
		_spawn_monster()

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = _fire_interval
		_fire_bubble()

	_update_projectiles(delta)
	_update_monsters(delta)
	_update_stars(delta)

	if _player_hp <= 0.0:
		_show_game_over()


func _spawn_monster() -> void:
	var roll := _rng.randf()
	var kind := "slime"
	if _time > 75.0 and roll < 0.05:
		kind = "king"
	elif _time > 40.0 and roll < 0.28:
		kind = "grape"
	elif _time > 15.0 and roll < 0.55:
		kind = "jelly"
	var data: Dictionary = GameData.MONSTER_TYPES[kind]
	var angle := _rng.randf_range(0.0, TAU)
	var dist := _rng.randf_range(620.0, 780.0)
	var pos := _player_pos + Vector2(cos(angle), sin(angle)) * dist
	var half := GameData.WORLD_SIZE / 2.0 - 60.0
	pos.x = clampf(pos.x, -half, half)
	pos.y = clampf(pos.y, -half, half)
	var hp_scale := 1.0 + _time / 90.0
	_monsters.append({
		"kind": kind, "pos": pos, "hp": data.hp * hp_scale,
		"max_hp": data.hp * hp_scale, "wobble": _rng.randf_range(0.0, TAU),
		"flash": 0.0,
	})


func _fire_bubble() -> void:
	if _monsters.is_empty():
		return
	var nearest: Dictionary = {}
	var best := INF
	for m in _monsters:
		var d: float = _player_pos.distance_squared_to(m.pos)
		if d < best:
			best = d
			nearest = m
	var dir: Vector2 = (nearest.pos - _player_pos).normalized()
	_projectiles.append({
		"pos": _player_pos + dir * (PLAYER_RADIUS + 8.0),
		"vel": dir * GameData.SKILL_BUBBLE.projectile_speed,
		"life": 1.4,
	})


func _update_projectiles(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for p in _projectiles:
		p.pos += p.vel * delta
		p.life -= delta
		var hit := false
		for m in _monsters:
			var data: Dictionary = GameData.MONSTER_TYPES[m.kind]
			if p.pos.distance_to(m.pos) < data.radius + GameData.SKILL_BUBBLE.projectile_radius:
				m.hp -= _damage
				m.flash = 0.12
				hit = true
				break
		if not hit and p.life > 0.0:
			kept.append(p)
	_projectiles = kept


func _update_monsters(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for m in _monsters:
		var data: Dictionary = GameData.MONSTER_TYPES[m.kind]
		m.flash = maxf(0.0, m.flash - delta)
		m.wobble += delta * 7.0
		if m.hp <= 0.0:
			_kills += 1
			for i in int(data.xp):
				_stars.append({
					"pos": m.pos + Vector2(_rng.randf_range(-26, 26), _rng.randf_range(-26, 26)),
					"spin": _rng.randf_range(0.0, TAU),
				})
			continue
		var to_player: Vector2 = _player_pos - m.pos
		if to_player.length() > data.radius + PLAYER_RADIUS - 6.0:
			m.pos += to_player.normalized() * data.speed * delta
		elif _hurt_cooldown <= 0.0:
			_player_hp -= data.damage
			_hurt_cooldown = 0.55
			_toast = "好痛！"
			_toast_timer = 0.8
		kept.append(m)
	_monsters = kept


func _update_stars(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for s in _stars:
		s.spin += delta * 4.0
		var d: float = s.pos.distance_to(_player_pos)
		if d < 150.0:
			s.pos = s.pos.move_toward(_player_pos, 420.0 * delta)
		if d < PLAYER_RADIUS + 14.0:
			_gain_xp(1)
		else:
			kept.append(s)
	_stars = kept


func _gain_xp(amount: int) -> void:
	_xp += amount
	while _xp >= _xp_next:
		_xp -= _xp_next
		_level += 1
		_xp_next = int(_xp_next * 1.45) + 2
		_damage += 0.6
		_fire_interval = maxf(0.22, _fire_interval * 0.92)
		_player_hp = minf(PLAYER_MAX_HP, _player_hp + 25.0)
		_toast = "升級了！等級 %d" % _level
		_toast_timer = 2.2


func _draw() -> void:
	var half := GameData.WORLD_SIZE / 2.0
	draw_rect(Rect2(-half, -half, GameData.WORLD_SIZE, GameData.WORLD_SIZE),
		Color(0.66, 0.88, 0.62))
	# Soft checker meadow.
	var cell := 200.0
	var start := Vector2(floor((_player_pos.x - 900.0) / cell), floor((_player_pos.y - 700.0) / cell))
	for ix in range(int(start.x), int(start.x) + 11):
		for iy in range(int(start.y), int(start.y) + 9):
			if (ix + iy) % 2 == 0:
				draw_rect(Rect2(ix * cell, iy * cell, cell, cell), Color(0.60, 0.84, 0.57))
	draw_rect(Rect2(-half, -half, GameData.WORLD_SIZE, GameData.WORLD_SIZE),
		Color(0.35, 0.60, 0.35), false, 10.0)
	for f in _flowers:
		if f.distance_to(_player_pos) < 1000.0:
			draw_circle(f, 6.0, Color(1.0, 0.75, 0.85))
			draw_circle(f, 2.6, Color(1.0, 0.95, 0.55))
	for s in _stars:
		_draw_star(s.pos, 13.0, s.spin)
	for p in _projectiles:
		draw_circle(p.pos, GameData.SKILL_BUBBLE.projectile_radius, Color(0.65, 0.90, 1.0, 0.75))
		draw_circle(p.pos + Vector2(-4, -4), 4.0, Color(1, 1, 1, 0.9))
	for m in _monsters:
		_draw_monster(m)
	_draw_player()


func _draw_star(center: Vector2, r: float, spin: float) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var angle := spin + i * PI / 5.0 - PI / 2.0
		var rad := r if i % 2 == 0 else r * 0.45
		points.append(center + Vector2(cos(angle), sin(angle)) * rad)
	draw_colored_polygon(points, Color(1.0, 0.85, 0.25))


func _draw_monster(m: Dictionary) -> void:
	var data: Dictionary = GameData.MONSTER_TYPES[m.kind]
	var squash := 1.0 + sin(m.wobble) * 0.08
	var r: float = data.radius
	var body_color: Color = data.color
	if m.flash > 0.0:
		body_color = Color(1, 1, 1)
	# Shadow + jelly body (ellipse via scaled circle points).
	draw_circle(m.pos + Vector2(0, r * 0.72), r * 0.8, Color(0, 0, 0, 0.14))
	var points := PackedVector2Array()
	for i in 28:
		var a := i * TAU / 28.0
		points.append(m.pos + Vector2(cos(a) * r / squash, sin(a) * r * squash - r * 0.12))
	draw_colored_polygon(points, body_color)
	# Crown for the king.
	if m.kind == "king":
		var crown := PackedVector2Array([
			m.pos + Vector2(-20, -r - 6), m.pos + Vector2(-20, -r - 26),
			m.pos + Vector2(-7, -r - 12), m.pos + Vector2(0, -r - 30),
			m.pos + Vector2(7, -r - 12), m.pos + Vector2(20, -r - 26),
			m.pos + Vector2(20, -r - 6)])
		draw_colored_polygon(crown, Color(1.0, 0.82, 0.25))
	# Eyes, cheeks, mouth.
	var eye_y: float = m.pos.y - r * 0.22
	draw_circle(Vector2(m.pos.x - r * 0.34, eye_y), r * 0.11, Color(0.15, 0.15, 0.20))
	draw_circle(Vector2(m.pos.x + r * 0.34, eye_y), r * 0.11, Color(0.15, 0.15, 0.20))
	draw_circle(Vector2(m.pos.x - r * 0.58, m.pos.y + r * 0.05), r * 0.16, data.cheek)
	draw_circle(Vector2(m.pos.x + r * 0.58, m.pos.y + r * 0.05), r * 0.16, data.cheek)
	draw_arc(Vector2(m.pos.x, m.pos.y + r * 0.02), r * 0.20, 0.25, PI - 0.25, 12,
		Color(0.35, 0.20, 0.25), 3.0)
	# HP bar when damaged.
	if m.hp < m.max_hp:
		var w := r * 1.7
		draw_rect(Rect2(m.pos.x - w / 2, m.pos.y - r - 16, w, 7), Color(0, 0, 0, 0.30))
		draw_rect(Rect2(m.pos.x - w / 2, m.pos.y - r - 16, w * m.hp / m.max_hp, 7),
			Color(0.45, 0.90, 0.45))


func _draw_player() -> void:
	var bounce := absf(sin(_bob)) * 5.0
	var center := _player_pos + Vector2(0, -bounce)
	draw_circle(_player_pos + Vector2(0, PLAYER_RADIUS * 0.78), PLAYER_RADIUS * 0.82,
		Color(0, 0, 0, 0.16))
	# Body: mint round monster.
	draw_circle(center, PLAYER_RADIUS, Color(0.55, 0.92, 0.78))
	draw_circle(center + Vector2(0, 8), PLAYER_RADIUS * 0.62, Color(0.92, 1.0, 0.95))
	# Horn + leaf.
	var horn := PackedVector2Array([
		center + Vector2(-8, -PLAYER_RADIUS + 4),
		center + Vector2(8, -PLAYER_RADIUS + 4),
		center + Vector2(0, -PLAYER_RADIUS - 20)])
	draw_colored_polygon(horn, Color(1.0, 0.80, 0.40))
	draw_circle(center + Vector2(13, -PLAYER_RADIUS - 6), 8.0, Color(0.40, 0.80, 0.40))
	# Eyes look toward facing, cheeks, smile.
	var look := _facing * 5.0
	draw_circle(center + Vector2(-11 + look, -6), 5.2, Color(0.13, 0.16, 0.20))
	draw_circle(center + Vector2(11 + look, -6), 5.2, Color(0.13, 0.16, 0.20))
	draw_circle(center + Vector2(-19, 4), 6.5, Color(1.0, 0.65, 0.70, 0.85))
	draw_circle(center + Vector2(19, 4), 6.5, Color(1.0, 0.65, 0.70, 0.85))
	draw_arc(center + Vector2(look, 2), 8.0, 0.3, PI - 0.3, 12, Color(0.30, 0.35, 0.30), 3.0)
	# Hurt flash ring.
	if _hurt_cooldown > 0.35:
		draw_arc(center, PLAYER_RADIUS + 7.0, 0, TAU, 40, Color(1.0, 0.40, 0.40, 0.8), 4.0)
