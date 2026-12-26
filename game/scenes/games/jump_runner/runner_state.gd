extends RefCounted

const FLOOR = 360.0
const SPEED = 210.0
const GRAVITY = 1600.0
const JUMP = -620.0
const BODY = Vector2(32, 42)
var x = 120.0
var y = FLOOR - BODY.y
var velocity = 0.0
var grounded = true
var running = false
var dead = false
var underground = false
var distance = 0.0
var coins = 0
var reason = ""
var objects: Array[Dictionary] = []
var items: Array[Dictionary] = []
var next_chunk = 0.0
var surface_return = 0.0

func reset() -> void:
	x = 120.0
	y = FLOOR - BODY.y
	velocity = 0.0
	grounded = true
	running = false
	dead = false
	underground = false
	distance = 0.0
	coins = 0
	reason = ""
	items.clear()
	objects.clear()
	next_chunk = 0.0
	_generate()

func jump() -> void:
	if dead: return
	running = true
	if grounded:
		velocity = JUMP
		grounded = false

func _add(kind: String, px: float, py: float, width: float, height: float) -> void:
	objects.append({"kind": kind, "rect": Rect2(px, py, width, height), "used": false})

func _generate() -> void:
	while next_chunk < x + 1600:
		if underground:
			for offset in [440, 760, 1080]:
				_add("block", next_chunk + offset, FLOOR - 112, 44, 44)
			_add("pipe", next_chunk + 1500, FLOOR - 56, 76, 56)
		else:
			_add("rock", next_chunk + 620, FLOOR - 38, 38, 38)
			_add("block", next_chunk + 960, FLOOR - 112, 44, 44)
			_add("pipe", next_chunk + 1340, FLOOR - 56, 76, 56)
			_add("hole", next_chunk + 1780, FLOOR, 100, 120)
		next_chunk += 2200.0

func _travel() -> void:
	if not underground: surface_return = x + 160.0
	underground = not underground
	x = 120.0 if underground else surface_return
	y = FLOOR - BODY.y
	velocity = 0.0
	grounded = true
	objects.clear()
	items.clear()
	next_chunk = 0.0 if underground else floorf(x / 2200.0) * 2200.0
	_generate()

func step(delta: float) -> void:
	if not running or dead: return
	var remaining = minf(delta, 0.1)
	while remaining > 0.00001 and not dead:
		var dt = minf(remaining, 1.0 / 120.0)
		_tick(dt)
		remaining -= dt

func _tick(dt: float) -> void:
	var old_bottom = y + BODY.y
	var old_top = y
	x += SPEED * dt
	distance += SPEED * dt
	velocity += GRAVITY * dt
	y += velocity * dt
	grounded = false
	var body = Rect2(Vector2(x, y), BODY)
	var over_hole = false
	for object in objects:
		var rect: Rect2 = object.rect
		if object.kind == "hole":
			if x + BODY.x > rect.position.x and x < rect.end.x: over_hole = true
			continue
		if body.end.x <= rect.position.x or body.position.x >= rect.end.x: continue
		if object.kind == "block":
			if velocity < 0 and old_top >= rect.end.y and y <= rect.end.y:
				y = rect.end.y
				velocity = 0.0
				if not object.used:
					object.used = true
					items.append({"position": rect.position + Vector2(22, -12), "age": 0.0})
			elif velocity >= 0 and old_bottom <= rect.position.y and body.end.y >= rect.position.y:
				y = rect.position.y - BODY.y
				velocity = 0.0
				grounded = true
			elif body.intersects(rect):
				_die("ブロックの よこに ぶつかった！")
		elif object.kind == "pipe" and velocity >= 0 and old_bottom <= rect.position.y and body.end.y >= rect.position.y:
			if x + BODY.x / 2 >= rect.position.x + 6 and x + BODY.x / 2 <= rect.end.x - 6:
				_travel()
				return
			y = rect.position.y - BODY.y
			velocity = 0.0
			grounded = true
		elif object.kind == "rock" and velocity >= 0 and old_bottom <= rect.position.y and body.end.y >= rect.position.y:
			y = rect.position.y - BODY.y
			velocity = 0.0
			grounded = true
		elif body.intersects(rect):
			_die("しょうがいぶつに ぶつかった！")
	if not over_hole and old_bottom <= FLOOR and y + BODY.y >= FLOOR and velocity >= 0:
		y = FLOOR - BODY.y
		velocity = 0.0
		grounded = true
	if y > FLOOR + 120: _die("あなに おちちゃった！")
	for item in items:
		item.age += dt
		if item.age >= 0.7: coins += 1
	items = items.filter(func(item): return item.age < 0.7)
	objects = objects.filter(func(object): return object.rect.end.x > x - 200)
	_generate()

func _die(message: String) -> void:
	dead = true
	reason = message
