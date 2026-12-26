extends Control

var state
var font = preload("res://assets/fonts/NotoSansJP.ttf")

func _draw() -> void:
	if state == null: return
	var zoom = minf(size.x / 800.0, size.y / 460.0)
	var origin = (size - Vector2(800, 460) * zoom) / 2
	draw_rect(Rect2(Vector2.ZERO, size), Color("152c46") if state.underground else Color("d9f2ed"))
	draw_set_transform(origin, 0, Vector2.ONE * zoom)
	var camera = state.x - 120
	var sky = Color("152c46") if state.underground else Color("d9f2ed")
	draw_rect(Rect2(0, 0, 800, 460), sky)
	if state.underground:
		for i in 15:
			var px = fposmod(i * 83.0 - camera * 0.25, 850) - 25
			draw_colored_polygon(PackedVector2Array([Vector2(px, 0), Vector2(px + 24, 48 + i % 3 * 22), Vector2(px + 48, 0)]), Color("29465e"))
			if i % 3 == 0: draw_circle(Vector2(px, 200), 4, Color("72d6c0"))
	else:
		draw_circle(Vector2(690, 70), 34, Color("ffdb83"))
		for i in 6:
			var px = fposmod(i * 190.0 - camera * 0.18, 1100) - 150
			draw_circle(Vector2(px, 355), 110, Color("b6dfcb"))
			draw_circle(Vector2(px + 55, 110 + i % 2 * 40), 23, Color("f7fcf5"))
			draw_circle(Vector2(px + 80, 115 + i % 2 * 40), 30, Color("f7fcf5"))
	draw_rect(Rect2(0, 360, 800, 100), Color("31475c") if state.underground else Color("b38760"))
	draw_rect(Rect2(0, 360, 800, 10), Color("62bfa0"))
	for i in 25:
		var px = fposmod(i * 40.0 - camera, 840) - 20
		draw_line(Vector2(px, 391), Vector2(px + 12, 391), Color("8b705c"), 3)
	for object in state.objects:
		var r: Rect2 = object.rect
		r.position.x -= camera
		if r.end.x < 0 or r.position.x > 800: continue
		match object.kind:
			"hole":
				draw_rect(r, Color("102738"))
				draw_line(r.position + Vector2(-8, 0), r.position + Vector2(-8, 18), Color("ffcf75"), 5)
			"rock":
				draw_style_box(_box(Color("e67c68"), 9), r)
				draw_line(r.position + Vector2(10, 9), r.position + Vector2(25, 27), Color("a7474d"), 4)
			"pipe":
				draw_style_box(_box(Color("277d70"), 4), r)
				draw_rect(Rect2(r.position + Vector2(10, 0), Vector2(10, r.size.y)), Color("50b59a"))
				draw_style_box(_box(Color("59c3a0"), 5), Rect2(r.position + Vector2(-4, 0), Vector2(r.size.x + 8, 15)))
				draw_string(font, r.position + Vector2(22, -13), "↓", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("efb853"))
			"block":
				draw_style_box(_box(Color("7e817c") if object.used else Color("f6c25c"), 7), r)
				draw_string(font, r.position + Vector2(10, 33), "・" if object.used else "？", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("704c35"))
	for item in state.items:
		var pos: Vector2 = item.position - Vector2(camera, 0)
		pos.y -= sin(item.age / 0.7 * PI) * 65
		draw_circle(pos, 13, Color("ffe08a"))
		draw_arc(pos, 9, 0, TAU, 24, Color("c99136"), 2)
	var p = Vector2(120, state.y)
	var color = Color("e78070") if state.dead else Color("297b70")
	draw_style_box(_box(color, 9), Rect2(p + Vector2(0, 13), Vector2(28, 26)))
	draw_style_box(_box(color, 6), Rect2(p + Vector2(9, 0), Vector2(29, 23)))
	draw_circle(p + Vector2(29, 7), 3.5, Color("ffffff"))
	draw_circle(p + Vector2(30, 7), 1.8, Color("173d40"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(4, 23), p + Vector2(-13, 15), p + Vector2(-7, 34), p + Vector2(10, 34)]), color)
	var stride = sin(state.distance * 0.12) * 4 if state.grounded and state.running and not state.dead else 0.0
	draw_rect(Rect2(p + Vector2(3, 35), Vector2(8, 7 + stride)), color)
	draw_rect(Rect2(p + Vector2(20, 35), Vector2(8, 7 - stride)), color)
	if not state.running or state.dead:
		var message = "タップして ぼうけんへ！" if not state.dead else "ゲームオーバー"
		draw_string(font, Vector2(215, 185), message, HORIZONTAL_ALIGNMENT_CENTER, 440, 32, Color("fff4dc") if state.underground else Color("28574f"))
	draw_set_transform(Vector2.ZERO)

func _box(color: Color, radius: int) -> StyleBoxFlat:
	var box = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box
