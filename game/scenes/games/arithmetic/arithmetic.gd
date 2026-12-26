extends Control

const UI = preload("res://ui/ui.gd")
const State = preload("res://scenes/games/arithmetic/arithmetic_state.gd")
const LEVELS = ["やさしい", "ふつう", "むずかしい"]
var state = State.new()
var column: VBoxContainer
var setup_panel: VBoxContainer
var play_panel: VBoxContainer
var result_panel: VBoxContainer
var progress: Label
var question: Label
var answer_label: Label
var feedback: Label
var submit_button: Button
var next_button: Button
var keypad: GridContainer
var answer = ""
var mode = 0

func _ready() -> void:
	UI.setup(self)
	var scroll = ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 16)
	margin.add_theme_constant_override("margin_bottom", UI.BOTTOM_INSET + 16)
	scroll.add_child(margin)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	column.add_child(UI.label("さんすう ぼうけん", 30))
	setup_panel = _panel()
	setup_panel.add_child(UI.label("どの けいさんで あそぶ？", 22))
	var modes = HBoxContainer.new()
	setup_panel.add_child(modes)
	var group = ButtonGroup.new()
	for i in 3:
		var button = UI.button(["まぜまぜ", "たしざん", "ひきざん"][i], func(): mode = i)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == 0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 20)
		modes.add_child(button)
	setup_panel.add_child(UI.label("むずかしさを えらぼう", 24))
	for i in 3:
		setup_panel.add_child(UI.button(LEVELS[i] + "\n" + ["10 までの けいさん", "20 までの けいさん", "99 までの けいさん"][i], _start.bind(i)))
	var intro = UI.label("ぜんぶで 10 もん。\nゆっくりで だいじょうぶ！", 22)
	setup_panel.add_child(intro)
	play_panel = _panel()
	progress = UI.label("", 20)
	play_panel.add_child(progress)
	question = UI.label("", 44)
	play_panel.add_child(question)
	answer_label = UI.label("", 34)
	play_panel.add_child(answer_label)
	feedback = UI.label("", 22)
	play_panel.add_child(feedback)
	keypad = GridContainer.new()
	keypad.columns = 3
	keypad.add_theme_constant_override("h_separation", 8)
	keypad.add_theme_constant_override("v_separation", 8)
	play_panel.add_child(keypad)
	for key in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "けす", "0", "1つ けす"]:
		var button = UI.button(key, _input_digit.bind(key))
		button.custom_minimum_size.y = 56
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 22)
		keypad.add_child(button)
	submit_button = UI.button("こたえあわせ", _submit)
	play_panel.add_child(submit_button)
	next_button = UI.button("つぎへ →", _next)
	for style_name in ["normal", "hover", "pressed", "hover_pressed"]:
		var background = Color("205f53") if style_name in ["pressed", "hover_pressed"] else UI.GREEN
		next_button.add_theme_stylebox_override(style_name, UI.style(background))
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		next_button.add_theme_color_override(color_name, Color.WHITE)
	play_panel.add_child(next_button)
	play_panel.add_child(UI.button("むずかしさを えらびなおす", _show_setup))
	result_panel = _panel()
	result_panel.add_child(UI.label("★ ★ ★\n10 もん クリア！", 38))
	result_panel.add_child(UI.label("さいごまで よく がんばったね！", 22))
	result_panel.add_child(UI.button("もういちど あそぶ", func(): _start(state.difficulty)))
	result_panel.add_child(UI.button("むずかしさを えらぶ", _show_setup))
	column.add_child(UI.button("ゲームを えらぶ", func(): get_tree().change_scene_to_file.call_deferred("res://scenes/game_select/game_select.tscn")))
	_show_setup()

func _panel() -> VBoxContainer:
	var panel = VBoxContainer.new()
	panel.add_theme_constant_override("separation", 10)
	column.add_child(panel)
	return panel

func _show_setup() -> void:
	setup_panel.show()
	play_panel.hide()
	result_panel.hide()

func _start(level: int) -> void:
	state.start(level, mode)
	setup_panel.hide()
	result_panel.hide()
	play_panel.show()
	_refresh()

func _refresh() -> void:
	answer = ""
	var q = state.current()
	progress.text = "%s　｜　%d / 10 もん" % [LEVELS[state.difficulty], state.index + 1]
	question.text = "%d %s %d = ?" % [q.a, q.sign, q.b]
	feedback.text = "こたえを いれてね"
	feedback.add_theme_color_override("font_color", UI.INK)
	keypad.show()
	submit_button.show()
	next_button.hide()
	_update_answer()

func _input_digit(key: String) -> void:
	if state.solved: return
	if key == "けす": answer = ""
	elif key == "1つ けす": answer = answer.left(-1)
	elif answer.length() < 2:
		answer = key if answer == "0" else answer + key
	_update_answer()

func _update_answer() -> void:
	answer_label.text = "こたえ：" + ("？" if answer.is_empty() else answer)
	submit_button.disabled = answer.is_empty()

func _submit() -> void:
	if answer.is_empty() or state.solved: return
	if state.submit(int(answer)):
		feedback.text = "せいかい！ よく できたね ★"
		feedback.add_theme_color_override("font_color", UI.GREEN)
		question.text = "%d %s %d = %s" % [state.current().a, state.current().sign, state.current().b, answer]
		keypad.hide()
		submit_button.hide()
		next_button.text = "けっかを みる ★" if state.index == 9 else "つぎへ →"
		next_button.show()
		next_button.grab_focus()
	else:
		feedback.text = "おしい！ もういちど やってみよう"
		answer = ""
		_update_answer()

func _next() -> void:
	if not state.advance(): return
	if state.finished():
		play_panel.hide()
		result_panel.show()
	else:
		_refresh()

func _input(event: InputEvent) -> void:
	if play_panel == null or not play_panel.visible or not event is InputEventKey or not event.pressed or event.echo: return
	var code = event.keycode
	if code >= KEY_0 and code <= KEY_9:
		_input_digit(str(code - KEY_0))
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		_input_digit(str(code - KEY_KP_0))
	elif code == KEY_BACKSPACE:
		_input_digit("1つ けす")
	elif code == KEY_ENTER or code == KEY_KP_ENTER:
		if state.solved: _next()
		else: _submit()
	else: return
	get_viewport().set_input_as_handled()
