extends SubViewportContainer

const CAMERA_OFFSET = Vector3(0, 2.5, 4.5)
const CAMERA_LOOK_AHEAD = Vector3(0, 1.0, -12.0)
const IMPACT_TIME = 0.7
const LAUNCH_ARC_HEIGHT = 2.2

var state
var world: Node3D
var player: Node3D
var camera: Camera3D
var viewport: SubViewport
var ball_nodes: Dictionary = {}
var ball_material: StandardMaterial3D
var hit_started = false
var hit_camera: Transform3D
var hit_start: Vector3

func material(color: String) -> StandardMaterial3D:
	var result = StandardMaterial3D.new()
	result.albedo_color = Color(color)
	result.roughness = 0.7
	return result

func mesh(parent: Node3D, shape: Mesh, position: Vector3, surface: Material) -> MeshInstance3D:
	var item = MeshInstance3D.new()
	item.mesh = shape
	item.material_override = surface
	item.position = position
	parent.add_child(item)
	return item

func box(parent: Node3D, dimensions: Vector3, position: Vector3, surface: Material) -> MeshInstance3D:
	var shape = BoxMesh.new()
	shape.size = dimensions
	return mesh(parent, shape, position, surface)

func sphere(parent: Node3D, radius: float, position: Vector3, surface: Material) -> MeshInstance3D:
	var shape = SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 20
	shape.rings = 10
	return mesh(parent, shape, position, surface)

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.handle_input_locally = false
	add_child(viewport)
	world = Node3D.new()
	viewport.add_child(world)
	var environment = WorldEnvironment.new()
	var sky = Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("b9e5ec")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("e2efff")
	sky.ambient_light_energy = 0.65
	environment.environment = sky
	world.add_child(environment)
	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, -30, 0)
	light.light_energy = 1.2
	world.add_child(light)
	camera = Camera3D.new()
	camera.position = CAMERA_OFFSET
	camera.fov = 59
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	world.add_child(camera)
	camera.look_at(CAMERA_LOOK_AHEAD)
	camera.current = true
	box(world, Vector3(200, 0.3, 180), Vector3(0, -0.4, -35), material("78bf9b"))
	for lane in 5:
		box(world, Vector3(1.63, 0.16, 53), Vector3(state.lane_x(lane), -0.1, -20), material("436d80" if lane % 2 == 0 else "4e7b8b"))
	var stripe = material("c3e4db")
	for boundary in 6:
		box(world, Vector3(0.035, 0.015, 53), Vector3((boundary - 2.5) * state.SPACING, 0, -20), stripe)
	for z in range(-44, 5, 4):
		for side in [-1, 1]:
			box(world, Vector3(0.18, 0.28, 1.1), Vector3(side * 4.4, 0.1, z), stripe)
	box(world, Vector3(8.2, 0.018, 0.09), Vector3(0, 0.01, 0), material("ffdb80"))
	player = Node3D.new()
	world.add_child(player)
	var shirt = material("ffcf66")
	var dark = material("243d58")
	var skin = material("ffe3bf")
	box(player, Vector3(0.62, 0.65, 0.42), Vector3(0, 0.85, 0), shirt)
	sphere(player, 0.3, Vector3(0, 1.48, 0), skin)
	sphere(player, 0.31, Vector3(0, 1.62, -0.025), dark)
	for side in [-1, 1]:
		box(player, Vector3(0.2, 0.42, 0.25), Vector3(side * 0.21, 0.35, 0), dark)
		box(player, Vector3(0.27, 0.16, 0.42), Vector3(side * 0.23, 0.09, -0.07), stripe)
		var arm = box(player, Vector3(0.2, 0.53, 0.23), Vector3(side * 0.47, 0.9, 0), shirt)
		arm.rotation.z = side * 0.5
	ball_material = material("f4775b")

func sync() -> void:
	var live: Dictionary = {}
	for ball in state.balls:
		live[ball.id] = true
		if not ball_nodes.has(ball.id):
			var ball_root = Node3D.new()
			world.add_child(ball_root)
			sphere(ball_root, 0.55, Vector3.ZERO, ball_material)
			var ring = TorusMesh.new()
			ring.inner_radius = 0.53
			ring.outer_radius = 0.566
			ring.rings = 20
			ring.ring_segments = 8
			mesh(ball_root, ring, Vector3.ZERO, material("fff0ca"))
			ball_nodes[ball.id] = ball_root
		var node: Node3D = ball_nodes[ball.id]
		node.position = Vector3(state.lane_x(ball.lane), 0.55, ball.z)
		node.rotation.x = ball.z / 0.55
	for id in ball_nodes.keys():
		if not live.has(id):
			ball_nodes[id].queue_free()
			ball_nodes.erase(id)
	if state.dead:
		if not hit_started:
			hit_started = true
			hit_camera = camera.transform
			hit_start = Vector3(state.x, state.height(), 0)
		# Stop following so the character can actually collide with the lens.
		camera.transform = hit_camera
		var progress: float = clampf(state.death_time / IMPACT_TIME, 0, 1)
		var contact = hit_camera.origin - hit_camera.basis.z * 0.9 - Vector3(0, 0.9, 0)
		player.position = hit_start.lerp(contact, progress)
		player.position.y += sin(progress * PI) * LAUNCH_ARC_HEIGHT
		player.rotation = Vector3(-TAU * progress, 0, sin(progress * PI) * 0.5)
		var after: float = maxf(0, state.death_time - IMPACT_TIME)
		if after > 0:
			player.position += Vector3(0, -5.5 * after * after, -after * 1.5)
			player.rotation.z += after * 1.3
			var shake = maxf(0, 1.0 - after / 0.35) * 0.09
			camera.position += hit_camera.basis.x * sin(after * 95) * shake
			camera.position += hit_camera.basis.y * sin(after * 73) * shake
	else:
		hit_started = false
		player.position = Vector3(state.x, state.height(), 0)
		player.rotation = Vector3(0, 0, -(state.lane_x(state.lane) - state.x) * 0.15)
		camera.position = player.position + CAMERA_OFFSET
		camera.look_at(player.position + CAMERA_LOOK_AHEAD)
