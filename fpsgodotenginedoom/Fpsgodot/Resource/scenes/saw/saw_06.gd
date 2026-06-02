extends Node3D

@export var path_points: Array[Vector3] = [Vector3(0,0,0), Vector3(5,0,0), Vector3(5,3,0), Vector3(0,3,0)]
@export var speed: float = 2.0
@export var loop: bool = true

var current_point: int = 0
var moving_to_next: bool = true

func _ready():
	set_process(true)

func _process(delta):
	if path_points.size() < 2:
		return
		
	var target = path_points[current_point]
	global_transform.origin = global_transform.origin.move_toward(target, speed * delta)
	
	if global_transform.origin.distance_to(target) < 0.1:
		if moving_to_next:
			current_point += 1
			if current_point >= path_points.size():
				if loop:
					current_point = 0
				else:
					current_point = path_points.size() - 2
					moving_to_next = false
		else:
			current_point -= 1
			if current_point < 0:
				current_point = 1
				moving_to_next = true
