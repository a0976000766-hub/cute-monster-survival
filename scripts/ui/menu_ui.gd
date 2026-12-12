extends CanvasLayer
## 萌怪大冒險 menu screens (P2-01): main menu, lobby, hero select,
## results. Emits signals; main.gd owns game state via GameManager.

signal start_pressed
signal hero_chosen(hero_id: String)
signal back_to_lobby
signal play_again

var _root: Control
var _title: Label
var _body: Label
var _buttons: VBoxContainer
var _hero_row: HBoxContainer


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.22, 0.16, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-330, -300)
	panel.size = Vector2(660, 600)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.96)
	style.set_corner_radius_all(30)
	style.content_margin_left = 36
	style.content_margin_right = 36
	style.content_margin_top = 30
	style.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", style)
	_root.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 54)
	_title.add_theme_color_override("font_color", Color(0.20, 0.55, 0.35))
	vbox.add_child(_title)
	_body = Label.new()
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 25)
	_body.add_theme_color_override("font_color", Color(0.30, 0.35, 0.30))
	vbox.add_child(_body)
	_hero_row = HBoxContainer.new()
	_hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hero_row.add_theme_constant_override("separation", 14)
	vbox.add_child(_hero_row)
	_buttons = VBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 12)
	vbox.add_child(_buttons)


func _clear() -> void:
	for c in _buttons.get_children():
		c.queue_free()
	for c in _hero_row.get_children():
		c.queue_free()
	_hero_row.visible = false


func _add_button(text: String, callable: Callable, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 68)
	b.add_theme_font_size_override("font_size", 30)
	b.disabled = disabled
	b.pressed.connect(callable)
	_buttons.add_child(b)
	return b


func show_main_menu(player: PlayerData) -> void:
	visible = true
	_clear()
	_title.text = "萌怪大冒險"
	_body.text = "Cute Monster Survival\n\n金幣 %d　最佳存活 %s　最佳擊敗 %d\n遊玩次數 %d" % [
		player.total_coins, _fmt(player.best_time), player.best_kills,
		player.games_played]
	_add_button("進入大廳", func() -> void: start_pressed.emit())


func show_lobby(player: PlayerData) -> void:
	visible = true
	_clear()
	_title.text = "遊戲大廳"
	var hero: Dictionary = HeroData.HEROES[player.selected_hero]
	_body.text = "目前英雄：%s（%s）\n金幣 %d" % [hero.name, hero.title, player.total_coins]
	_add_button("單人冒險", func() -> void: hero_chosen.emit(player.selected_hero))
	_add_button("選擇英雄", func() -> void: _show_hero_select(player))
	_add_button("多人合作（P2-07 開發中）", func() -> void: pass, true)


func _show_hero_select(player: PlayerData) -> void:
	visible = true
	_clear()
	_title.text = "選擇英雄"
	_body.text = "點選英雄卡片開始冒險"
	_hero_row.visible = true
	for hero_id in HeroData.ORDER:
		var hero: Dictionary = HeroData.HEROES[hero_id]
		var card := Button.new()
		card.custom_minimum_size = Vector2(186, 240)
		card.add_theme_font_size_override("font_size", 23)
		card.text = "%s\n%s\n\n生命 %d\n速度 %d\n傷害 %.1f\n\n%s" % [
			hero.name, hero.title, int(hero.max_hp), int(hero.speed),
			hero.damage, hero.desc]
		card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var id: String = hero_id
		card.pressed.connect(func() -> void: hero_chosen.emit(id))
		_hero_row.add_child(card)
	_add_button("返回大廳", func() -> void: back_to_lobby.emit())


func show_results(time_survived: float, kills: int, level: int, coins: int,
		player: PlayerData) -> void:
	visible = true
	_clear()
	_title.text = "冒險結算"
	_body.text = "存活時間：%s\n擊敗怪物：%d\n到達等級：%d\n獲得金幣：%d\n\n總金幣 %d　最佳存活 %s" % [
		_fmt(time_survived), kills, level, coins,
		player.total_coins, _fmt(player.best_time)]
	_add_button("再玩一次", func() -> void: play_again.emit())
	_add_button("返回大廳", func() -> void: back_to_lobby.emit())


func hide_all() -> void:
	visible = false


func _fmt(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]
