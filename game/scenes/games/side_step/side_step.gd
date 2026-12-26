extends Control

const UI = preload("res://ui/ui.gd")
const State = preload("res://scenes/games/side_step/dodge_state.gd")
const Field = preload("res://scenes/games/side_step/dodge_field.gd")
var state = State.new()
var field
var play_area: Control
var status: Label
var hint: Label
var retry: Button
var pause_button: Button
var paused = false

func _ready() -> void:
	UI.setup(self)
	var column = UI.column(self)
	column.add_child(UI.label("よこっと！ ボールよけ", 28))
	status = UI.label("", 20)
	column.add_child(status)
	play_area = Control.new()
	play_area.custom_minimum_size.y = 230
	play_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	play_area.clip_contents = true
	play_area.gui_input.connect(_field_input)
	column.add_child(play_area)
	field = Field.new()
	field.state = state
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	play_area.add_child(field)
	hint = UI.label("", 18)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)
	var directions = HBoxContainer.new()
	column.add_child(directions)
	for direction in [-1, 1]:
		var button = UI.button("← ひだり" if direction < 0 else "みぎ →", _move.bind(direction))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		directions.add_child(button)
	retry = UI.button("もういちど あそぶ", _restart)
	column.add_child(retry)
	var row = HBoxContainer.new()
	column.add_child(row)
	pause_button = UI.button("ひとやすみ", _pause)
	pause_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_button.add_theme_font_size_override("font_size", 18)
	pause_button.focus_mode = Control.FOCUS_NONE
	row.add_child(pause_button)
	var back = UI.button("ゲームを えらぶ", func(): get_tree().change_scene_to_file.call_deferred("res://scenes/game_select/game_select.tscn"))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.add_theme_font_size_override("font_size", 18)
	row.add_child(back)
	state.reset()
	_refresh()
	field.sync()

func _physics_process(delta: float) -> void:
	if not paused: state.step(delta)
	field.sync()
	_refresh()

func _refresh() -> void:
	status.text = "よけたボール %d　｜　%.1f 秒" % [state.score, state.elapsed]
	retry.visible = state.dead and state.death_time >= 1.2
	pause_button.disabled = not state.running or state.dead
	pause_button.text = "つづける" if paused else "ひとやすみ"
	if state.dead:
		hint.text = "わあっ！ ふっとんだ！　%d こ よけたよ" % state.score
	elif paused:
		hint.text = "ひとやすみ中 ― タップで つづける"
	elif not state.running:
		hint.text = "タップで スタート！\n画面の左で 左へ ／ 右で 右へ　1列ずつ よこ跳び"
	else:
		hint.text = "← 左をタップ　｜　右をタップ →\n5列を よこ跳びして ボールを よけよう！"

func _move(direction: int) -> void:
	if paused:
		paused = false
	else:
		state.move(direction)
	_refresh()

func _restart() -> void:
	state.reset()
	paused = false
	field.sync()
	_refresh()

func _pause() -> void:
	if not state.running or state.dead: return
	paused = not paused
	_refresh()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state.running and not state.dead:
		paused = true

func _field_input(event: InputEvent) -> void:
	# Touch is converted to mouse by the project settings; handle it only once.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_move(-1 if event.position.x < play_area.size.x / 2.0 else 1)
		play_area.accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_LEFT, KEY_RIGHT]:
		_move(-1 if event.keycode == KEY_LEFT else 1)
		get_viewport().set_input_as_handled()
