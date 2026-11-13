extends Node2D
## Original vector character; all animation is procedural and asset-free.

var state: RefCounted
var elapsed: float = 0.0
var walking: bool = false
var look := Vector2.ZERO
const INK := Color("243b40")
const MINT := Color("a5e6ca")


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func oval(center: Vector2, radius: Vector2, color: Color) -> void:
	# Draw at final size: scaling a one-pixel antialiased circle blurs its edge.
	var points := PackedVector2Array()
	for index in range(49):
		var angle := TAU * index / 48.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	draw_colored_polygon(points, color)
	draw_polyline(points, color, 1.0, true)


func _draw() -> void:
	if state == null:
		return
	var motion: float = 0.0 if state.reduced_motion else 1.0
	var sleeping: bool = state.sleeping
	var bounce: float = sin(elapsed * (12.0 if walking else 2.8)) * (3.0 if walking else 1.8) * motion
	var squash: float = 0.85 if sleeping else 1.0
	oval(Vector2(0, 57), Vector2(66, 10), Color(0.06, 0.12, 0.13, 0.15))
	draw_set_transform(Vector2(0, bounce + 5), 0.0, Vector2(1, squash))
	# Ears are deliberately enormous. The rest of the creature is mostly stomach.
	draw_colored_polygon(PackedVector2Array([Vector2(-42,-28), Vector2(-77,-70), Vector2(-65,2)]), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(42,-28), Vector2(77,-70), Vector2(65,2)]), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-44,-24), Vector2(-70,-60), Vector2(-59,0)]), MINT)
	draw_colored_polygon(PackedVector2Array([Vector2(44,-24), Vector2(70,-60), Vector2(59,0)]), MINT)
	draw_colored_polygon(PackedVector2Array([Vector2(-51,-26), Vector2(-65,-48), Vector2(-58,-8)]), Color("efb8b4"))
	draw_colored_polygon(PackedVector2Array([Vector2(51,-26), Vector2(65,-48), Vector2(58,-8)]), Color("efb8b4"))
	draw_circle(Vector2(0, 0), 61, INK, true, -1, true)
	draw_circle(Vector2(0, -1), 57, MINT, true, -1, true)
	draw_circle(Vector2(-13, -16), 36, Color("b8efd5"), true, -1, true)
	oval(Vector2(0, 28), Vector2(31, 23), Color("d6f3de"))
	var step: float = sin(elapsed * 12.0) * 5.0 * motion if walking else 0.0
	oval(Vector2(-30, 49 + step), Vector2(20, 10), INK)
	oval(Vector2(30, 49 - step), Vector2(20, 10), INK)
	oval(Vector2(-30, 46 + step), Vector2(16, 7), MINT)
	oval(Vector2(30, 46 - step), Vector2(16, 7), MINT)
	oval(Vector2(-55, 19), Vector2(9, 17), INK)
	oval(Vector2(-55, 16), Vector2(6, 14), MINT)
	oval(Vector2(55, 19), Vector2(9, 17), INK)
	oval(Vector2(55, 16), Vector2(6, 14), MINT)
	oval(Vector2(-35, 7), Vector2(11, 6), Color("efaeb0"))
	oval(Vector2(35, 7), Vector2(11, 6), Color("efaeb0"))
	var blink: bool = fmod(elapsed, 4.7) < 0.16
	if sleeping or blink:
		draw_line(Vector2(-31,-7), Vector2(-17,-5), INK, 4, true)
		draw_line(Vector2(17,-5), Vector2(31,-7), INK, 4, true)
	else:
		var pupil := look.limit_length(3.0)
		oval(Vector2(-24, -9) + pupil, Vector2(5, 8), INK)
		oval(Vector2(24, -9) + pupil, Vector2(5, 8), INK)
		draw_circle(Vector2(-25,-12) + pupil, 1.6, Color.WHITE, true, -1, true)
		draw_circle(Vector2(23,-12) + pupil, 1.6, Color.WHITE, true, -1, true)
	draw_arc(Vector2(0, 9), 8, 0.15, PI - 0.15, 16, INK, 3, true)
	if state.activity == "eat":
		draw_circle(Vector2(5, 18), 9, Color("ce8c54"), true, -1, true)
		draw_circle(Vector2(2, 15), 2, INK)
		draw_circle(Vector2(8, 20), 2, INK)
	if state.accessory == "sprout":
		draw_line(Vector2(0,-57), Vector2(0,-78), INK, 3, true)
		draw_colored_polygon(PackedVector2Array([Vector2(0,-72),Vector2(-19,-86),Vector2(-22,-72),Vector2(0,-65)]), Color("66b581"))
		draw_colored_polygon(PackedVector2Array([Vector2(0,-73),Vector2(20,-91),Vector2(24,-76),Vector2(0,-66)]), Color("82cd8c"))
	elif state.accessory == "party":
		draw_colored_polygon(PackedVector2Array([Vector2(-23,-50),Vector2(2,-103),Vector2(26,-50)]), Color("efb16f"))
		draw_line(Vector2(-22,-51),Vector2(25,-51),INK,3,true)
		draw_circle(Vector2(2,-102),6,Color("f7ded5"),true,-1,true)
	elif state.accessory == "bow":
		draw_colored_polygon(PackedVector2Array([Vector2(-20,26),Vector2(0,33),Vector2(-20,43)]),Color("c58aba"))
		draw_colored_polygon(PackedVector2Array([Vector2(20,26),Vector2(0,33),Vector2(20,43)]),Color("c58aba"))
		draw_circle(Vector2(0,33),5,INK,true,-1,true)
	draw_set_transform(Vector2.ZERO)
	if state.activity == "love":
		var rise: float = fmod(elapsed * 20.0, 28.0) * motion
		draw_string(ThemeDB.fallback_font, Vector2(53,-68-rise), "♥", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("dd86a0"))
	if sleeping:
		draw_string(ThemeDB.fallback_font, Vector2(45,-65-bounce), "z z", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("a2b6dc"))
	if state.activity == "play":
		var ball_x: float = sin(elapsed * 2.0) * 100.0 * motion
		var ball_y: float = 38.0 - absf(sin(elapsed * 4.0)) * 30.0 * motion
		draw_circle(Vector2(ball_x,ball_y),12,Color("e9a575"),true,-1,true)
		draw_arc(Vector2(ball_x,ball_y),8,0,PI,16,Color("fff0d7"),2,true)
