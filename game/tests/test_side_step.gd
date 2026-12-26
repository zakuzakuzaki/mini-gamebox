extends SceneTree

const State = preload("res://scenes/games/side_step/dodge_state.gd")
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
	state.spawn_timer = 1000
	return state

func _initialize() -> void:
	var state = fresh()
	simulate(state, 1)
	check(state.x == 0 and state.elapsed == 0 and state.lane == 2, "Wait in middle of five lanes")
	for i in 10: state.move(-1)
	simulate(state, 1)
	check(state.lane == 0 and is_equal_approx(state.x, -3.3), "Repeated left taps stop at left edge")
	for i in 10: state.move(1)
	simulate(state, 1)
	check(state.lane == 4 and is_equal_approx(state.x, 3.3), "Queued right taps cross all five lanes and stop at edge")
	state.move(-1)
	simulate(state, 0.05)
	check(state.height() > 0 and state.x > state.lane_x(3), "Hop interpolates position with visible bounce")
	for fps in [30, 60, 120]:
		state = fresh()
		state.running = true
		state.add_ball(2, -2, 15)
		simulate(state, 0.5, fps)
		check(state.dead and state.score == 0, "Collision detected at %d fps" % fps)
		var old_x = state.x
		state.move(1)
		simulate(state, 0.5, fps)
		check(state.x == old_x and state.death_time > 0, "Dead player cannot move; blow-away animation advances")
		state = fresh()
		state.add_ball(2, -5, 15)
		state.move(1)
		simulate(state, 1, fps)
		check(not state.dead and state.score == 1 and state.balls.is_empty(), "Dodge, count once and remove passed ball at %d fps" % fps)
	state = fresh()
	state.running = true
	state.add_ball(2, -1, 9)
	state.move(1)
	state.step(0.04)
	check(state.dead, "Visual hop provides no invulnerability")
	state.reset()
	check(not state.dead and not state.running and state.score == 0 and state.balls.is_empty() and state.queued.is_empty() and state.lane == 2, "Retry resets state")
	for seed_value in 30:
		state = fresh()
		state.rng.seed = seed_value
		state.elapsed = 100
		state._spawn_wave()
		check(state.balls.size() == 2 and state.balls[0].lane != state.balls[1].lane, "Wave leaves three lanes open")
		for ball in state.balls:
			check(ball.lane >= 0 and ball.lane < 5 and ball.speed <= 15 and ball.z == -36, "Spawn stays within lane and speed limits")
	_check_scene.call_deferred()

func _check_scene() -> void:
	var scene = load("res://scenes/games/side_step/side_step.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(scene.play_area.size.x > 0 and scene.field.camera.current, "3D field and camera ready")
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = Vector2(scene.play_area.size.x * 0.25, 100)
	scene._field_input(event)
	check(scene.state.lane == 1 and scene.state.running, "Left half tap starts with one left hop")
	scene._notification(Control.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var before = scene.state.elapsed
	scene._physics_process(0.1)
	check(scene.state.elapsed == before, "Pause freezes simulation")
	scene._move(1)
	check(not scene.paused, "Tap resumes")
	scene.state.add_ball(1)
	scene.field.sync()
	check(scene.field.ball_nodes.size() == 1, "Ball has 3D representation")
	var camera_before_hit = scene.field.camera.transform
	scene.state.dead = true
	scene._physics_process(0.2)
	check(scene.field.player.position.y > 0 and scene.field.player.position.z > 0, "Collision launches player up and toward camera")
	check(scene.field.camera.transform == camera_before_hit, "Camera stops following during flight toward lens")
	check(scene.cracks.impact_age < 0, "Glass stays intact before camera impact")
	scene.state.death_time = scene.field.IMPACT_TIME
	scene._physics_process(0)
	check(is_zero_approx(scene.cracks.impact_age), "Glass breaks exactly on camera impact")
	var torso: Vector3 = scene.field.player.position + Vector3(0, 0.9, 0)
	check(is_equal_approx(torso.distance_to(camera_before_hit.origin), 0.9), "Character reaches the lens")
	scene._physics_process(0.2)
	check(scene.cracks.impact_age > 0 and scene.field.camera.position != camera_before_hit.origin, "Impact shakes camera and keeps cracks visible")
	scene._restart()
	check(scene.field.ball_nodes.is_empty() and scene.field.player.position == Vector3.ZERO, "Retry clears meshes and restores player")
	check(scene.cracks.impact_age < 0 and not scene.field.hit_started, "Retry clears cracked glass and restores tracking")
	event.position.x = scene.play_area.size.x * 0.75
	scene._field_input(event)
	check(scene.state.lane == 3, "Right half tap moves right")
	scene.set_physics_process(false)
	for dimensions in [Vector2(480, 760), Vector2(1280, 800)]:
		scene.size = dimensions
		scene._restart()
		await process_frame
		await process_frame
		var initial_rect: Rect2 = scene.play_area.get_rect()
		scene._move(1)
		await process_frame
		await process_frame
		check(scene.play_area.get_rect() == initial_rect, "Starting preserves playfield size")
		scene.state.dead = true
		scene.state.death_time = 1.3
		scene._refresh()
		await process_frame
		await process_frame
		check(scene.play_area.get_rect() == initial_rect, "Game over preserves playfield size")
		var back = scene.retry.get_parent().get_child(1)
		check(scene.retry.visible and is_equal_approx(scene.retry.global_position.y, back.global_position.y), "Retry and game selection share one row")
		check(back.get_global_rect().end.x <= dimensions.x, "Both buttons fit the screen")
		scene._restart()
		await process_frame
		await process_frame
		check(scene.play_area.get_rect() == initial_rect, "Retry preserves playfield size")
	scene.queue_free()
	await process_frame
	if failures == 0: print("Side step checks passed")
	quit(1 if failures else 0)
