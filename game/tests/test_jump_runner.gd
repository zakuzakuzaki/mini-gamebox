extends SceneTree
const State = preload("res://scenes/games/jump_runner/runner_state.gd")
var failures = 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func simulate(state, seconds: float, fps: int = 60) -> void:
	for i in int(seconds * fps): state.step(1.0 / fps)

func fresh():
	var state = State.new()
	state.reset()
	return state

func _initialize() -> void:
	var state = fresh()
	simulate(state, 1)
	check(state.x == 120, "Wait for start")
	state.jump()
	var speed = state.velocity
	state.jump()
	check(state.velocity == speed, "No double jump")
	simulate(state, 1)
	check(state.grounded and not state.dead and state.x > 120, "Jump lands and auto scrolls")
	simulate(state, 2)
	check(state.dead, "Rock collision ends run")
	var stopped = state.x
	state.jump()
	simulate(state, 1)
	check(state.x == stopped, "Game over freezes simulation")
	state.reset()
	check(not state.dead and state.coins == 0 and not state.running, "Reset restores initial state")
	for fps in [30, 60, 120]:
		state = fresh()
		state.x = 550
		state.jump()
		simulate(state, 0.9, fps)
		check(not state.dead and state.x > 658, "Rock is jumpable at %d fps" % fps)
		state = fresh()
		state.x = 1735
		state.jump()
		simulate(state, 0.9, fps)
		check(not state.dead and state.grounded and state.x > 1880, "Hole is jumpable at %d fps" % fps)
		state = fresh()
		state.x = 1215
		state.jump()
		simulate(state, 0.8, fps)
		check(state.underground and not state.dead, "Landing enters pipe at %d fps" % fps)
		state.x = 1375
		state.y = State.FLOOR - State.BODY.y
		state.grounded = true
		state.jump()
		simulate(state, 0.8, fps)
		check(not state.underground and not state.dead and state.x > 1416, "Exit returns beyond surface pipe")
	for kind in ["rock", "pipe", "block"]:
		state = fresh()
		state.objects.clear()
		state.next_chunk = 10000
		state._add(kind, 150, 304, 76, 56)
		state.x = 120
		state.y = 261
		state.velocity = 150
		state.running = true
		simulate(state, 1.0 / 60)
		check(not state.dead and state.grounded, "Safe landing on " + kind)
		check(not state.underground, "Pipe edge supports player without entering")
	state = fresh()
	state.x = 1750
	state.running = true
	simulate(state, 1)
	check(state.dead and state.reason.contains("あな"), "Falling into a hole ends run")
	state = fresh()
	state.x = 1290
	state.running = true
	simulate(state, 0.5)
	check(state.dead and not state.underground, "Pipe side collision does not teleport")
	state = fresh()
	state.x = 930
	state.jump()
	simulate(state, 0.15)
	check(state.items.size() == 1, "Head hit produces visible item")
	simulate(state, 0.65)
	check(state.coins == 1, "Coin collected after emergence")
	state.x = 930
	state.y = State.FLOOR - State.BODY.y
	state.grounded = true
	state.jump()
	simulate(state, 0.8)
	check(state.coins == 1, "Used block does not dispense again")
	_check_scene.call_deferred()

func _check_scene() -> void:
	var scene = load("res://scenes/games/jump_runner/jump_runner.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(scene.field.size.x > 0, "Scene lays out playfield")
	scene._jump()
	check(scene.state.running, "Start input runs game")
	scene._pause()
	var old_x = scene.state.x
	scene._physics_process(0.1)
	check(scene.state.x == old_x, "Pause freezes game")
	scene._jump()
	check(not scene.paused, "Jump input resumes")
	scene.queue_free()
	await process_frame
	if failures == 0: print("Jump runner checks passed")
	quit(1 if failures else 0)
