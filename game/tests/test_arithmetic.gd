extends SceneTree
const State = preload("res://scenes/games/arithmetic/arithmetic_state.gd")
var failures = 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _initialize() -> void:
	var state = State.new()
	state.rng.seed = 1234
	for level in 3:
		for mode in 3:
			for run in 20:
				state.start(level, mode)
				check(state.questions.size() == 10, "Ten questions")
				var seen: Array[String] = []
				var plus = 0
				for q in state.questions:
					check(q.a >= 0 and q.b >= 0 and q.a <= State.LIMITS[level] and q.b <= State.LIMITS[level], "Operands in range")
					check(q.answer >= 0 and q.answer <= State.LIMITS[level], "Non-negative answer within range")
					check(q.answer == (q.a + q.b if q.sign == "+" else q.a - q.b), "Correct arithmetic")
					check(level != 2 or maxi(q.a, q.b) >= 10, "Hard includes two digits")
					check(mode != 1 or q.sign == "+", "Addition mode")
					check(mode != 2 or q.sign == "−", "Subtraction mode")
					var key = "%d%s%d" % [q.a, q.sign, q.b]
					check(not seen.has(key), "No repeated questions")
					seen.append(key)
					if q.sign == "+": plus += 1
				check(mode != 0 or plus == 5, "Mixed round balances operations")
				for i in 10:
					check(not state.advance(), "Must solve before advancing")
					check(not state.submit(-1) and state.index == i, "Wrong answer allows retry")
					check(state.submit(state.current().answer), "Correct answer accepted")
					check(not state.submit(state.current().answer), "Cannot score twice")
					check(state.advance(), "Advance after success")
				check(state.finished() and state.current().is_empty(), "Round complete")
				check(not state.submit(0) and not state.advance(), "Completed round locked")
	_check_scene.call_deferred()

func _check_scene() -> void:
	var scene = load("res://scenes/games/arithmetic/arithmetic.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(scene.setup_panel.visible and not scene.play_panel.visible, "Start on difficulty selection")
	scene._start(2)
	scene._input_digit("1")
	scene._input_digit("2")
	scene._input_digit("3")
	check(scene.answer == "12", "Answer limited to two digits")
	scene._input_digit("1つ けす")
	check(scene.answer == "1", "Backspace")
	scene._input_digit("けす")
	check(scene.submit_button.disabled, "Empty submission disabled")
	scene.answer = str((scene.state.current().answer + 1) % 100)
	scene._submit()
	check(not scene.state.solved and scene.answer == "", "Incorrect answer clears for retry")
	for i in 10:
		scene.answer = str(scene.state.current().answer)
		scene._submit()
		check(scene.next_button.visible and not scene.keypad.visible, "Correct feedback waits for next")
		scene._next()
	check(scene.result_panel.visible and not scene.play_panel.visible, "Show completion")
	scene._start(0)
	check(scene.state.index == 0 and scene.play_panel.visible, "Restart resets progress")
	for dimensions in [Vector2(480, 760), Vector2(760, 480), Vector2(1280, 800)]:
		scene.size = dimensions
		await process_frame
		await process_frame
		check(scene.column.get_combined_minimum_size().x <= dimensions.x - 32, "Content fits viewport width")
	scene.queue_free()
	await process_frame
	var menu = load("res://scenes/game_select/game_select.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	check(menu.column.get_child(2).get_child_count() == 7, "Seven games registered")
	menu.queue_free()
	if failures == 0: print("Arithmetic checks passed")
	quit(1 if failures else 0)
