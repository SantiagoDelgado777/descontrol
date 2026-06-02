extends Node3D

@export var rotation_speed: float = 30.0
@export var axis: Vector3 = Vector3.UP

func _ready():
	set_process(true)

func _process(delta):
	rotate(axis.normalized(), deg_to_rad(rotation_speed * delta))
