extends Node2D
## Illustrated atlas renderer with layered cosmetics, effects and responsive toys.
const Atlas = preload("res://scripts/atlas_animation.gd")
const INK := Color("554660")
var state: RefCounted
var director: RefCounted
var animator = Atlas.new()
var game: RefCounted
var elapsed := 0.0
var walking := false
var running := false
var movement_direction := 1.0
var look := Vector2.ZERO
var gaze := Vector2.ZERO
var pointer := Vector2.ZERO
var facing := 1.0
var body_offset := Vector2.ZERO
var ball := Vector2(-75,-20)
var ball_velocity := Vector2(90,-120)
var previous_activity := ""
var frame_index := 0
var rendered_stage := -1
var previous_frame := 0
var previous_stage := 0
var blend := 0.0
var redraw_in := 0.0
var current_outline := PackedVector2Array()
var last_mask_offset := Vector2.ZERO
var toy_reaction := 0.0
signal silhouette_changed

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_update_outline()

func _pose() -> String:
	if state.sleeping: return "sleep"
	if toy_reaction > 0 and state.activity == "play":
		if state.toy == "box": return "surprised"
		if state.toy == "feather": return "celebrate"
	if running: return "run"
	if walking: return "walk"
	return director.pose if director != null else state.activity

func model_scale() -> float:
	return [0.72,0.79,0.86][state.stage]

func _process(delta: float) -> void:
	if state == null or state.paused: return
	toy_reaction = maxf(0,toy_reaction-delta)
	var motion: float = 0.18 if state.reduced_motion else 1.0
	if not state.animations: motion = 0
	elapsed += delta if state.animations else 0
	gaze = look.limit_length(4) if state.animations else Vector2.ZERO
	var pose := _pose()
	var emotion: String = director.emotion if director != null else "happy"
	if pose == "idle" and state.antics and absf(gaze.x) > 2 and fmod(elapsed,9) > 6:
		pose = "look"
	var changed: bool = animator.select(pose,emotion)
	var next_frame: int = animator.tick(delta,state.animations)
	if rendered_stage != state.stage or changed:
		previous_frame = frame_index
		previous_stage = maxi(0,rendered_stage)
		blend = 0.12 if state.animations and not state.reduced_motion else 0
	if next_frame != frame_index or rendered_stage != state.stage:
		frame_index = next_frame
		rendered_stage = state.stage
		_update_outline()
	blend = maxf(0,blend-delta)
	var target := Vector2.ZERO
	if pose == "hop": target.y = -absf(sin(animator.time*4))*18*motion
	elif pose == "drag": target.x = sin(elapsed*5)*2*motion
	elif pose in ["idle","sit","sleep"]: target.y = sin(elapsed*2)*0.9*motion
	body_offset = body_offset.lerp(target,1-exp(-delta*15))
	if body_offset.distance_squared_to(last_mask_offset) > 0.5:
		last_mask_offset = body_offset
		silhouette_changed.emit()
	if walking or running:
		var next_facing: float = movement_direction
		if next_facing != facing:
			facing = next_facing
			_update_outline()
	if state.activity == "play" and previous_activity != "play":
		ball = Vector2(-74,-35)
		ball_velocity = Vector2(90,-135)
	previous_activity = state.activity
	if state.activity == "play" and state.toy == "ball" and motion > 0:
		ball_velocity.y += 360*delta*motion
		ball += ball_velocity*delta*motion
		if ball.y > -10:
			ball.y = -10
			ball_velocity.y = -maxf(55,absf(ball_velocity.y)*0.76)
		if absf(ball.x) > 106:
			ball.x = clampf(ball.x,-106,106)
			ball_velocity.x *= -1
	redraw_in -= delta
	if redraw_in <= 0 or changed:
		redraw_in = 0.15 if state.sleeping or not state.animations else 1.0/30.0
		queue_redraw()

func _update_outline() -> void:
	if state == null: return
	current_outline = Atlas.outline(state.stage,frame_index,model_scale(),facing < 0)
	silhouette_changed.emit()

func hit_body(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point-body_offset,current_outline)

func hit_toy(point: Vector2) -> bool:
	if game != null and game.active:
		return game.hit(point)
	if state.activity != "play": return false
	var hit: bool = point.distance_to(ball) < 26 if state.toy == "ball" else (point.distance_to(pointer.clamp(Vector2(-95,-130),Vector2(95,-10))) < 30 if state.toy == "feather" else Rect2(-64,-65,128,65).has_point(point))
	if hit and state.bat_toy():
		ball_velocity = Vector2(130 if point.x < ball.x else -130,-195)
		toy_reaction = 1.2
		return true
	return false

func _draw_frame(form: int, index: int, alpha: float) -> void:
	var scale_value: float = [0.72,0.79,0.86][form]
	var data: Dictionary = Atlas.frame_data(form,index)
	var rect := Rect2(Vector2(-128,-data.baseline)*scale_value+body_offset,Vector2(256,256)*scale_value)
	var tint: Color = {"original":Color.WHITE,"sunrise":Color(1,0.94,0.9),"moonlight":Color(0.91,0.95,1)}[state.color_variant]
	tint.a = alpha
	if facing < 0:
		draw_set_transform(Vector2.ZERO,0,Vector2(-1,1))
	var tile: AtlasTexture = Atlas.texture(form,index)
	# A three-pixel atlas gutter prevents neighboring-cell edge slivers and bleed.
	draw_texture_rect_region(tile.atlas,rect.grow(-3*scale_value),tile.region.grow(-3),tint,false,true)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if state == null: return
	var shadow := Color(0.13,0.09,0.17,0.12)
	draw_set_transform(Vector2(0,2),0,Vector2(1,0.17))
	draw_circle(Vector2.ZERO,58,shadow,true,-1,true)
	draw_set_transform(Vector2.ZERO)
	if state.accessory == "cape":
		draw_colored_polygon(PackedVector2Array([Vector2(-32,-76),Vector2(-66,-6),Vector2(63,-6),Vector2(31,-76)]),Color("9283bc"))
	if blend > 0:
		_draw_frame(previous_stage,previous_frame,blend/0.12)
	_draw_frame(state.stage,frame_index,1-blend/0.12)
	_draw_accessory()
	var pose := _pose()
	if pose in ["love","celebrate"]:
		for index in range(3):
			heart(Vector2(-44+index*44,-145-fmod(elapsed*15+index*7,18)),10,Color("d68fad"))
	if state.activity == "eat":
		var color: Color = {"cookie":Color("c99364"),"berries":Color("b57caa"),"soup":Color("dcad78"),"broccoli":Color("83ac82")}[state.food]
		draw_circle(Vector2(0,-62),7,color,true,-1,true)
		for index in range(3):
			draw_circle(Vector2(-10+index*10,-53+fmod(elapsed*20+index*8,20)),1.6,color)
	_draw_toy()

func heart(center: Vector2, size: float, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(33):
		var angle := TAU*index/32.0
		points.append(center+Vector2(16*pow(sin(angle),3),-(13*cos(angle)-5*cos(2*angle)-2*cos(3*angle)-cos(4*angle)))*size/32.0)
	draw_colored_polygon(points,color)

func _draw_accessory() -> void:
	var data: Dictionary = Atlas.frame_data(state.stage,frame_index)
	var head := Vector2(data.head[0]-128,data.head[1]-data.baseline)*model_scale()+body_offset
	if facing < 0: head.x *= -1
	var angle := 0.3 if frame_index == 11 else 0.0
	draw_set_transform(head,angle,Vector2.ONE*(0.9+state.stage*0.08))
	match state.accessory:
		"sprout":
			draw_line(Vector2(0,1),Vector2(0,-15),INK,2,true)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-9),Vector2(-17,-23),Vector2(-20,-12)]),Color("91bfa0"))
			draw_colored_polygon(PackedVector2Array([Vector2(0,-9),Vector2(16,-28),Vector2(21,-14)]),Color("b5d8ac"))
		"party":
			draw_colored_polygon(PackedVector2Array([Vector2(-18,0),Vector2(0,-34),Vector2(18,0)]),Color("e6bb91"))
			draw_circle(Vector2(0,-34),4,Color("d1a6cc"),true,-1,true)
			draw_line(Vector2(-17,0),Vector2(17,0),INK,1.5,true)
		"crown":
			draw_colored_polygon(PackedVector2Array([Vector2(-21,0),Vector2(-24,-22),Vector2(-10,-13),Vector2(0,-29),Vector2(10,-13),Vector2(24,-22),Vector2(20,0)]),Color("e8cd94"))
			draw_circle(Vector2(0,-10),3,Color("b58bb7"),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	var neck := head+Vector2(0,(65 if frame_index == 11 else 100)*model_scale())
	if state.accessory == "scarf":
		draw_line(neck+Vector2(-23,0),neck+Vector2(23,0),Color("dca29f"),8,true)
		draw_line(neck+Vector2(16,1),neck+Vector2(19,18),Color("dca29f"),7,true)
	elif state.accessory == "bow":
		draw_colored_polygon(PackedVector2Array([neck+Vector2(-15,-7),neck,neck+Vector2(-15,7)]),Color("b992bf"))
		draw_colored_polygon(PackedVector2Array([neck+Vector2(15,-7),neck,neck+Vector2(15,7)]),Color("b992bf"))
		draw_circle(neck,3,INK,true,-1,true)

func _draw_toy() -> void:
	if game != null and game.active:
		var points := PackedVector2Array()
		for index in range(10):
			var angle := -PI/2+index*PI/5
			points.append(game.target+Vector2(cos(angle),sin(angle))*(14 if index%2 == 0 else 7))
		draw_colored_polygon(points,Color("e9ca8d"))
		return
	if state.activity != "play": return
	match state.toy:
		"ball":
			draw_circle(ball,12,Color("c2a0cd"),true,-1,true)
			draw_arc(ball,8,0,PI,16,Color("fff0d9"),2,true)
		"feather":
			var tip := pointer.clamp(Vector2(-95,-130),Vector2(95,-10))
			draw_line(Vector2(35,-55),tip,Color("c9ac8f"),2,true)
			draw_set_transform(tip,0.35,Vector2(0.45,1))
			draw_circle(Vector2.ZERO,17,Color("c7acd1"),true,-1,true)
			draw_set_transform(Vector2.ZERO)
		"box":
			draw_rect(Rect2(-62,-39,124,42),Color("ba946f"))
			draw_colored_polygon(PackedVector2Array([Vector2(-62,-39),Vector2(-76,-57),Vector2(-18,-61),Vector2(0,-39)]),Color("dbb995"))
			draw_colored_polygon(PackedVector2Array([Vector2(0,-39),Vector2(20,-61),Vector2(76,-55),Vector2(62,-39)]),Color("e8c7a4"))
			heart(Vector2(30,-18),12,Color("8f705c"))
