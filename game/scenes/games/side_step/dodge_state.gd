extends RefCounted

const LANES = 5
const SPACING = 1.65
const HOP_TIME = 0.18
const HIT_RADIUS = 0.83
var rng = RandomNumberGenerator.new()
var lane = 2
var x = 0.0
var hop_from = 0.0
var hop_time = HOP_TIME
var queued: Array[int] = []
var balls: Array[Dictionary] = []
var running = false
var dead = false
var elapsed = 0.0
var death_time = 0.0
var score = 0
var spawn_timer = 0.8
var next_id = 0

func reset() -> void:
	lane = 2
	x = 0.0
	hop_from = 0.0
	hop_time = HOP_TIME
	queued.clear()
	balls.clear()
	running = false
	dead = false
	elapsed = 0.0
	death_time = 0.0
	score = 0
	spawn_timer = 0.8
	next_id = 0

func lane_x(index: int) -> float:
	return (index - 2) * SPACING

func move(direction: int) -> void:
	if dead or direction not in [-1, 1]: return
	running = true
	var future_lane = lane
	for pending in queued: future_lane += pending
	if future_lane + direction < 0 or future_lane + direction >= LANES: return
	if hop_time < HOP_TIME:
		if queued.size() < 4: queued.append(direction)
	else:
		_begin_hop(direction)

func _begin_hop(direction: int) -> void:
	hop_from = x
	lane += direction
	hop_time = 0.0

func height() -> float:
	if hop_time >= HOP_TIME: return 0.0
	return sin(minf(hop_time / HOP_TIME, 1.0) * PI) * 0.32

func add_ball(index: int, z: float = -36.0, speed: float = 9.0) -> void:
	balls.append({"id": next_id, "lane": index, "z": z, "speed": speed, "scored": false})
	next_id += 1

func _spawn_wave() -> void:
	# At most two blocked lanes, with enough time to cross all five lanes.
	var first = rng.randi_range(0, LANES - 1)
	var speed = minf(9.0 + elapsed * 0.09, 15.0)
	add_ball(first, -36.0, speed)
	if elapsed > 12.0:
		add_ball((first + rng.randi_range(1, LANES - 1)) % LANES, -36.0, speed)
	spawn_timer += maxf(1.1, 2.0 - elapsed * 0.008)

func step(delta: float) -> void:
	if not running: return
	var remaining = minf(delta, 0.25)
	while remaining > 0.000001:
		var dt = minf(remaining, 1.0 / 120.0)
		remaining -= dt
		if dead:
			death_time += dt
			continue
		elapsed += dt
		hop_time = minf(hop_time + dt, HOP_TIME)
		x = lerpf(hop_from, lane_x(lane), smoothstep(0.0, 1.0, hop_time / HOP_TIME))
		if hop_time >= HOP_TIME and not queued.is_empty():
			_begin_hop(queued.pop_front())
		spawn_timer -= dt
		if spawn_timer <= 0: _spawn_wave()
		for ball in balls:
			ball.z += ball.speed * dt
			# Hopping is lateral only: the small visual bounce cannot jump over balls.
			if Vector2(x - lane_x(ball.lane), ball.z).length() < HIT_RADIUS:
				dead = true
				queued.clear()
				break
			if ball.z > HIT_RADIUS and not ball.scored:
				ball.scored = true
				score += 1
		if not dead:
			balls = balls.filter(func(ball): return ball.z < 7.0)
