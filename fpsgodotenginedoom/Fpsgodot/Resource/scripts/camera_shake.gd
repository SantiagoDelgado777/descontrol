extends Node

class_name CameraShake

# Referencias
var camera: Camera3D
var original_position: Vector3
var original_rotation: Vector3

# Configuración
var shake_trauma: float = 0.0
var shake_decay: float = 2.0
var shake_max_offset: float = 10.0
var shake_max_roll: float = 5.0

func initialize(camera_ref: Camera3D):
	self.camera = camera_ref
	self.original_position = camera.position
	self.original_rotation = camera.rotation_degrees

func process(delta: float):
	if shake_trauma > 0:
		apply_shake()
		shake_trauma = max(shake_trauma - shake_decay * delta, 0.0)
	else:
		reset_camera()

func add_trauma(amount: float):
	shake_trauma = min(shake_trauma + amount, 1.0)

func apply_shake():
	var shake = shake_trauma * shake_trauma
	
	var offset = Vector3(
		randf_range(-1.0, 1.0) * shake_max_offset * shake,
		randf_range(-1.0, 1.0) * shake_max_offset * shake,
		randf_range(-1.0, 1.0) * shake_max_offset * shake * 0.5
	)
	
	var roll = randf_range(-1.0, 1.0) * shake_max_roll * shake
	
	camera.position = original_position + offset
	camera.rotation_degrees = original_rotation + Vector3(0, 0, roll)

func reset_camera():
	camera.position = camera.position.lerp(original_position, 0.1)
	camera.rotation_degrees = camera.rotation_degrees.lerp(original_rotation, 0.1)
