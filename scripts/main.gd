extends Node2D


func _ready() -> void:
	get_viewport().transparent_bg = true
	var greeting := Label.new()
	greeting.text = "Pocket Gremlin\nYour little roommate is moving in."
	greeting.position = Vector2(50, 180)
	add_child(greeting)
