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
	# Fixed collision fixtures are independent of procedural generation.
	state.objects.clear()
	state.next_chunk = 10000
	state._add("rock", 620, 322, 38, 38)
	state._add("block", 960, 248, 44, 44)
	state._add("pipe", 1340, 304, 76, 56)
	state._add("hole", 1780, 360, 100, 120)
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
		state.objects.clear()
		state.next_chunk = 10000
		state._add("pipe", 1500, 304, 76, 56)
		state.x = 1375
		state.y = State.FLOOR - State.BODY.y
		state.grounded = true
		state.jump()
		simulate(state, 0.8, fps)
		check(not state.underground and not state.dead and state.x > 1416, "Exit returns beyond surface pipe")
	for fps in [30, 60, 120]:
		state = fresh()
		state.running = true
		state._travel()
		check(state.y == -State.BODY.y and not state.grounded, "Cave entry starts above screen")
		state.jump()
		check(state.velocity == 0, "No midair jump during entrance")
		simulate(state, 0.2, fps)
		check(state.y + State.BODY.y > 0 and state.velocity > 0 and not state.grounded, "Player visibly falls into cave")
		simulate(state, 0.6, fps)
		check(state.grounded and not state.dead and state.y == State.FLOOR - State.BODY.y, "Entrance lands safely")
		check(state.x + State.BODY.x < state.objects[0].rect.position.x, "Landing precedes first obstacle")
		state.jump()
		check(state.velocity == State.JUMP, "Jump available after entrance landing")
		state._travel()
		check(not state.underground and state.grounded, "Surface return remains grounded")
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
	_check_generation()
	_check_scene.call_deferred()

func _check_generation() -> void:
	var layouts: Array[String] = []
	for seed_value in 30:
		var state = State.new()
		state.rng.seed = seed_value
		state.reset()
		layouts.append(str(state.objects))
		for object in state.objects:
			var trial = State.new()
			trial.objects.append(object.duplicate(true))
			trial.next_chunk = 10000
			var lead = {"rock": 70, "hole": 45, "pipe": 125, "block": 30}
			trial.x = object.rect.position.x - lead[object.kind]
			trial.jump()
			simulate(trial, 0.9, 30)
			check(not trial.dead, "Generated feature can be jumped: " + object.kind)
			if object.kind == "pipe": check(trial.underground, "Generated pipe can be entered")
			if object.kind == "block": check(trial.coins == 1, "Generated block can be hit")
		var previous_end = 120.0
		var kinds: Dictionary = {}
		for section in 20:
			for object in state.objects:
				var rect: Rect2 = object.rect
				check(rect.position.x - previous_end >= 260, "Safe recovery gap")
				previous_end = rect.end.x
				kinds[object.kind] = true
				if object.kind == "hole": check(rect.size.x <= 100, "Jumpable hole width")
			state.objects.clear()
			state.x = state.next_chunk
			state._generate()
		check(kinds.size() == 4, "All surface features appear")
		state.reset()
		var before = state.objects.duplicate(true)
		var cursor = state.next_chunk
		state._travel()
		check(state.underground and state.objects[0].rect.position.x >= 480, "Safe underground entrance")
		state.x = 2200
		state._generate()
		var has_exit = false
		for object in state.objects:
			if object.kind == "pipe": has_exit = true
		check(has_exit, "Underground exit guaranteed")
		state._travel()
		check(state.objects.slice(0, before.size()) == before and state.next_chunk >= cursor, "Surface layout preserved after underground")
	check(layouts[0] != layouts[1], "Different seeds produce different layouts")
	var repeat = State.new()
	repeat.rng.seed = 0
	repeat.reset()
	check(str(repeat.objects) == layouts[0], "Seed reproduces layout for debugging")
	repeat.reset()
	check(str(repeat.objects) != layouts[0], "Retry generates new layout")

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
