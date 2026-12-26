extends Control

var impact_age = -1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if impact_age < 0: return
	var flash = maxf(0, 1.0 - impact_age / 0.16)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.95, 0.85, flash * 0.7))
	var center = size * Vector2(0.5, 0.5)
	var reach = size.length()
	var spread = clampf(impact_age / 0.12, 0.05, 1.0)
	var inner = PackedVector2Array()
	var middle = PackedVector2Array()
	# Fixed irregular rays keep the fractures still between frames and on resize.
	for i in 11:
		var angle = TAU * i / 11.0 + sin(i * 8.3) * 0.13
		var direction = Vector2.from_angle(angle)
		var sideways = direction.orthogonal()
		var p1 = center + direction * reach * (0.035 + 0.012 * sin(i * 2.1)) * spread
		var p2 = center + (direction * reach * (0.13 + 0.025 * cos(i * 3.7)) + sideways * reach * 0.018) * spread
		var p3 = center + (direction * reach * 0.3 - sideways * reach * 0.025) * spread
		var edge = center + direction * reach * spread
		inner.append(p1)
		middle.append(p2)
		_fracture(PackedVector2Array([center, p1, p2, p3, edge]), 1.5)
		_fracture(PackedVector2Array([p2, p2 + (direction + sideways * 0.6) * reach * 0.12 * spread, p2 + (direction + sideways) * reach * 0.3 * spread]), 0.8)
	for i in 11:
		var next = (i + 1) % 11
		_fracture(PackedVector2Array([inner[i], inner[next]]), 1.0)
		if i % 3 != 0:
			_fracture(PackedVector2Array([middle[i], middle[next]]), 0.8)
		if i % 3 == 0:
			draw_colored_polygon(PackedVector2Array([inner[i], middle[i], middle[next], inner[next]]), Color(0.86, 0.95, 1, 0.12))

func _fracture(points: PackedVector2Array, width: float) -> void:
	draw_polyline(points, Color(0.08, 0.17, 0.22, 0.65), width + 2.0, true)
	draw_polyline(points, Color(0.92, 0.98, 1, 0.9), width, true)
