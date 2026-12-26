extends Control

const UI = preload("res://ui/ui.gd")
const State = preload("res://scenes/games/jump_runner/runner_state.gd")
const Field = preload("res://scenes/games/jump_runner/runner_field.gd")
var state = State.new()
var status: Label
var hint: Label
var field: Control
var jump_button: Button
var pause_button: Button
var paused = false

func _ready() -> void:
	UI.setup(self)
	var column = UI.column(self)
	column.add_child(UI.label("ぴょんぴょん ぼうけん", 28))
	status = UI.label("", 20)
	column.add_child(status)
	field = Field.new()
	field.state = state
	field.clip_contents = true
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.y = 240
	field.gui_input.connect(_field_input)
	column.add_child(field)
	hint = UI.label("", 18)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)
	jump_button = UI.button("", _jump)
	jump_button.focus_mode = Control.FOCUS_NONE
	column.add_child(jump_button)
	var row = HBoxContainer.new()
	column.add_child(row)
	pause_button = UI.button("ひとやすみ", _pause)
	pause_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.add_theme_font_size_override("font_size", 20)
	row.add_child(pause_button)
	var back = UI.button("ゲームを えらぶ", func(): get_tree().change_scene_to_file.call_deferred("res://scenes/game_select/game_select.tscn"))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.add_theme_font_size_override("font_size", 20)
	row.add_child(back)
	state.reset()
	_refresh()

func _physics_process(delta: float) -> void:
	if not paused: state.step(delta)
	_refresh()
	field.queue_redraw()

func _refresh() -> void:
	status.text = "%s　｜　%d m　｜　コイン %d" % ["ちか" if state.underground else "ちじょう", int(state.distance / 10), state.coins]
	if state.dead:
		hint.text = state.reason + "\nゲームオーバー！ タップで もういちど"
	elif paused:
		hint.text = "ひとやすみ中"
	else:
		hint.text = "タップで ジャンプ！ どかんの上に のると %sへ\n？を 下から たたくと コインが でるよ" % ["ちじょう" if state.underground else "ちか"]
	jump_button.text = "もういちど あそぶ" if state.dead else ("つづける" if paused else ("タップで スタート！" if not state.running else "ジャンプ！"))
	pause_button.text = "つづける" if paused else "ひとやすみ"
	pause_button.disabled = state.dead or not state.running

func _jump() -> void:
	if state.dead:
		state.reset()
		paused = false
	elif paused:
		paused = false
	else:
		state.jump()
	_refresh()

func _pause() -> void:
	paused = not paused
	_refresh()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state.running:
		paused = true

func _field_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_jump()
		field.accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_UP]:
		_jump()
		get_viewport().set_input_as_handled()
