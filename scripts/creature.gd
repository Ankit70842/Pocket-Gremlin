extends Node2D
## Original procedural character. Smooth pose blending, bounded interactive toys.

const INK := Color("243b40")
const MINT := Color("a5e6ca")
var state: RefCounted
var director: RefCounted
var elapsed := 0.0
var walking := false
var look := Vector2.ZERO
var gaze := Vector2.ZERO
var body_scale := Vector2.ONE
var body_offset := Vector2.ZERO
var facing := 0.0
var ball := Vector2(-80, 20)
var ball_velocity := Vector2(90, -120)
var pointer := Vector2.ZERO
var previous_activity := ""
var redraw_in := 0.0
var unit_oval := PackedVector2Array()

func _init() -> void:
	for index in range(33):
		var angle := TAU * index / 32.0
		unit_oval.append(Vector2(cos(angle), sin(angle)))

func _process(delta: float) -> void:
	if state == null or state.paused:
		return
	if state.animations:
		elapsed += delta
	var pose := _pose()
	var motion: float = 0.18 if state.reduced_motion else 1.0
	if not state.animations:
		motion = 0.0
	var target_scale := Vector2(1.0, 0.72) if state.sleeping else Vector2.ONE
	var target_offset := Vector2(0, 16) if state.sleeping else Vector2.ZERO
	var time: float = director.pose_time if director != null else elapsed
	match pose:
		"stretch": target_scale = Vector2(0.9, 1.12)
		"sit": target_scale = Vector2(1.05, 0.92)
		"hop": target_offset.y -= absf(sin(time * 4)) * 22 * motion
		"land": target_scale = Vector2(1.16, 0.78)
		"drag":
			target_scale = Vector2(0.92, 1.09)
			target_offset.x = sin(elapsed * 6) * 4 * motion
		"fidget": target_offset.x = sin(time * 10) * 2 * motion
	if state.activity == "play" and state.toy == "box":
		target_offset.y += (20 + sin(elapsed * 1.7) * 12) * motion
	if state.reduced_motion and not state.sleeping and pose != "drag":
		target_scale = Vector2.ONE.lerp(target_scale,0.18)
	body_scale = body_scale.lerp(target_scale, 1.0 - exp(-delta * 10))
	body_offset = body_offset.lerp(target_offset, 1.0 - exp(-delta * 12))
	gaze = gaze.lerp(look.limit_length(4), 1.0 - exp(-delta * 7)) if state.animations else Vector2.ZERO
	facing = lerpf(facing, director.direction * 3.0 if walking and director != null else 0.0, 1.0 - exp(-delta * 8))
	if state.activity == "play" and previous_activity != "play":
		ball = Vector2(-85, 10)
		ball_velocity = Vector2(95, -130)
	previous_activity = state.activity
	if state.activity == "play" and state.toy == "ball" and motion > 0:
		ball_velocity.y += 370 * delta * motion
		ball += ball_velocity * delta * motion
		if ball.y > 52:
			ball.y = 52
			ball_velocity.y = -maxf(55, absf(ball_velocity.y) * 0.75)
		if absf(ball.x) > 102:
			ball.x = clampf(ball.x, -102, 102)
			ball_velocity.x *= -1
	redraw_in -= delta
	if redraw_in <= 0:
		redraw_in = 0.16 if state.sleeping or not state.animations else (0.1 if state.focus_left > 0 else 1.0 / 30.0)
		queue_redraw()

func _pose() -> String:
	if director != null:
		return director.pose
	return "sleep" if state.sleeping else state.activity

func hit_toy(point: Vector2) -> bool:
	if state.activity != "play":
		return false
	var hit: bool = point.distance_to(ball) < 26 if state.toy == "ball" else (point.distance_to(pointer) < 44 if state.toy == "feather" else Rect2(-65, 0, 130, 65).has_point(point))
	if hit and state.bat_toy():
		ball_velocity = Vector2(130 if point.x < ball.x else -130, -190)
		queue_redraw()
		return true
	return false

func oval(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for point in unit_oval:
		points.append(center + point * radius)
	draw_colored_polygon(points, color)
	draw_polyline(points, color, 1.0, true)

func heart(center: Vector2, size: float, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(33):
		var angle := TAU * index / 32.0
		points.append(center + Vector2(16 * pow(sin(angle), 3), -(13*cos(angle)-5*cos(2*angle)-2*cos(3*angle)-cos(4*angle))) * size / 32.0)
	draw_colored_polygon(points, color)

func _draw() -> void:
	if state == null:
		return
	var pose := _pose()
	var emotion: String = director.emotion if director != null else "happy"
	var motion: float = 0.18 if state.reduced_motion else 1.0
	if not state.animations:
		motion = 0.0
	var t := elapsed * motion
	var breath := sin(t * (1.6 if state.sleeping else 2.6))
	oval(Vector2(0, 61), Vector2(62, 9), Color(0.05, 0.1, 0.08, 0.14))
	oval(Vector2(0, 61), Vector2(43, 5), Color(0.05, 0.1, 0.08, 0.12))
	draw_set_transform(body_offset + Vector2(0, breath * 1.5), sin(t * 2) * 0.025 if pose == "drag" else 0.0, body_scale + Vector2(breath*0.007, breath*0.009))
	if state.accessory == "cape":
		draw_colored_polygon(PackedVector2Array([Vector2(-38,-12),Vector2(-73,52),Vector2(68,53),Vector2(37,-12)]),Color("8f8ec1"))
	# A curved tail and ears add secondary motion without moving the native window.
	draw_arc(Vector2(48,27), 24, -0.8, 2.1, 24, INK, 10, true)
	draw_arc(Vector2(48,27), 24, -0.8, 2.1, 24, Color("7fcaaf"), 6, true)
	for side in [-1, 1]:
		var wiggle: float = sin(t*3.1 + side) * 3.0
		var tip := Vector2(side * (76 + wiggle), -73 + wiggle)
		draw_colored_polygon(PackedVector2Array([Vector2(side*38,-32),tip,Vector2(side*58,4)]),INK)
		draw_colored_polygon(PackedVector2Array([Vector2(side*41,-29),tip+Vector2(-side*7,9),Vector2(side*54,-1)]),MINT)
		draw_colored_polygon(PackedVector2Array([Vector2(side*49,-26),tip+Vector2(-side*10,17),Vector2(side*53,-9)]),Color("efb8b4"))
	oval(Vector2(0,2), Vector2(58,57), INK)
	oval(Vector2(0,0), Vector2(55,54), MINT)
	oval(Vector2(-13,-16),Vector2(35,30),Color("baf0d6"))
	oval(Vector2(0,28),Vector2(31,22),Color("daf4df"))
	var step: float = sin(t * 12) * 5 if walking else 0.0
	for side in [-1,1]:
		var foot := Vector2(side*29, 49+step*side+(13 if pose == "drag" else 0))
		oval(foot,Vector2(19,9),INK)
		oval(foot+Vector2(0,-2),Vector2(16,7),MINT)
		var hand := Vector2(side*53, 18+sin(t*3+side)*2)
		if pose in ["stretch", "drag", "celebrate"]:
			hand.y -= 35
		elif pose == "play":
			hand += pointer.limit_length(12) * 0.5
		oval(hand,Vector2(9,16),INK)
		oval(hand+Vector2(0,-1),Vector2(6,13),Color("b6efd6"))
	oval(Vector2(-34,9),Vector2(10,5),Color("efaeb0"))
	oval(Vector2(34,9),Vector2(10,5),Color("efaeb0"))
	var blink: bool = fmod(elapsed, 4.3) < 0.13 and state.animations
	var closed: bool = state.sleeping or blink or emotion == "affectionate"
	var gaze_offset: Vector2 = gaze + Vector2(facing,0)
	for side in [-1,1]:
		var eye := Vector2(side*23, -10)
		if closed:
			draw_arc(eye+Vector2(0,2), 7, PI+0.2 if emotion == "affectionate" else 0.2, TAU-0.2 if emotion == "affectionate" else PI-0.2, 16,INK,3,true)
		else:
			oval(eye,Vector2(10,12 if emotion in ["surprised","curious","excited"] else (6 if emotion == "bored" else 10)),Color("edf9ed"))
			oval(eye+gaze_offset,Vector2(5.5,7.5 if emotion != "sleepy" else 4),INK)
			draw_circle(eye+gaze_offset+Vector2(-1.5,-2.5),2,Color.WHITE,true,-1,true)
		if emotion == "annoyed":
			draw_line(eye+Vector2(-8,-14-side*3),eye+Vector2(8,-14+side*3),INK,3,true)
	if pose == "yawn" or emotion == "surprised":
		oval(Vector2(0,15),Vector2(5,9 if pose == "yawn" else 5),INK)
	elif emotion == "annoyed":
		draw_line(Vector2(-6,16),Vector2(6,14),INK,3,true)
	else:
		draw_arc(Vector2(0,10),8,0.15,PI-0.15,16,INK,3,true)
	_draw_outfit()
	if pose == "eat" or state.activity == "eat":
		var color: Color = {"cookie":Color("cb905a"),"berries":Color("b8779d"),"soup":Color("e6ad73"),"broccoli":Color("71aa72")}[state.food]
		draw_circle(Vector2(5,23),10+sin(t*10)*1.2,color,true,-1,true)
		for index in range(3):
			draw_circle(Vector2(-11+index*11,27+fmod(t*24+index*9,20)),1.8,color,true,-1,true)
	draw_set_transform(Vector2.ZERO)
	if pose in ["love","celebrate"]:
		for index in range(3):
			heart(Vector2(-48+index*46,-62-fmod(t*18+index*11,27)),12,Color("e995b1"))
	if pose in ["magic", "celebrate"]:
		for index in range(5):
			var center := Vector2(cos(index*1.4+t)*88,sin(index*1.4+t)*38-15)
			draw_line(center-Vector2(3,0),center+Vector2(3,0),Color("f3d78b"),2,true)
			draw_line(center-Vector2(0,3),center+Vector2(0,3),Color("f3d78b"),2,true)
	if state.sleeping:
		draw_string(ThemeDB.fallback_font,Vector2(43,-44-sin(t)*5),"z z",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("a2b6dc"))
	_draw_toy(t)

func _draw_outfit() -> void:
	match state.accessory:
		"sprout":
			draw_line(Vector2(0,-53),Vector2(0,-75),INK,3,true)
			oval(Vector2(-11,-77),Vector2(13,6),Color("79bd81"))
			oval(Vector2(10,-83),Vector2(12,7),Color("91d997"))
		"party":
			draw_colored_polygon(PackedVector2Array([Vector2(-24,-48),Vector2(1,-97),Vector2(26,-48)]),Color("eeb47f"))
			draw_circle(Vector2(1,-98),6,Color("f4d1d8"),true,-1,true)
			for index in range(3):
				draw_circle(Vector2(-9+index*8,-56-index*8),2.5,Color("fff1d6"))
		"bow":
			draw_colored_polygon(PackedVector2Array([Vector2(-20,25),Vector2(0,33),Vector2(-20,43)]),Color("c58aba"))
			draw_colored_polygon(PackedVector2Array([Vector2(20,25),Vector2(0,33),Vector2(20,43)]),Color("c58aba"))
			draw_circle(Vector2(0,33),5,INK,true,-1,true)
		"scarf":
			draw_line(Vector2(-43,30),Vector2(43,30),Color("d99b7d"),12,true)
			draw_line(Vector2(27,31),Vector2(31,50),Color("d99b7d"),10,true)
		"crown":
			draw_colored_polygon(PackedVector2Array([Vector2(-26,-48),Vector2(-31,-77),Vector2(-11,-64),Vector2(0,-86),Vector2(12,-64),Vector2(30,-77),Vector2(25,-48)]),Color("edcd7f"))
			draw_circle(Vector2(0,-60),4,Color("bc879f"),true,-1,true)

func _draw_toy(t: float) -> void:
	if state.activity != "play":
		return
	match state.toy:
		"ball":
			draw_circle(ball,12,Color("e9a575"),true,-1,true)
			draw_arc(ball,8,0,PI,16,Color("fff0d7"),2,true)
		"feather":
			var tip := pointer.clamp(Vector2(-98,-65),Vector2(98,42))
			draw_line(Vector2(50,20),tip,Color("dcc4a4"),2,true)
			oval(tip+Vector2(0,sin(t*8)*3),Vector2(7,19),Color("c8a7cd"))
			draw_line(tip-Vector2(0,16),tip+Vector2(0,18),Color("f7deeb"),1.5,true)
		"box":
			draw_rect(Rect2(-64,20,128,43),Color("b98c62"))
			draw_colored_polygon(PackedVector2Array([Vector2(-64,20),Vector2(-82,4),Vector2(-23,0),Vector2(0,20)]),Color("d8ac7f"))
			draw_colored_polygon(PackedVector2Array([Vector2(0,20),Vector2(20,0),Vector2(79,6),Vector2(64,20)]),Color("e4ba8c"))
			draw_line(Vector2(0,21),Vector2(0,63),Color("8f694d"),2,true)
			heart(Vector2(32,41),13,Color("8f694d"))
