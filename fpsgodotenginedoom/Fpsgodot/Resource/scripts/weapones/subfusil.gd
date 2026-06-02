extends Node3D

var mouse_mov: Vector2 = Vector2.ZERO
var current_sway: Vector3 = Vector3.ZERO
var current_position_sway: Vector3 = Vector3.ZERO

@export var rotation_sway_intensity: Vector3 = Vector3(0.1, 0.05, 0.02)
@export var position_sway_intensity: Vector3 = Vector3(0.1, 0.05, 0.1)
@export var sway_lerp_speed: float = 8.0
@export var return_speed: float = 4.0

func _input(event):
	if event is InputEventMouseMotion:
		mouse_mov = event.relative

func _process(delta):
	# Calcular sway basado en movimiento del mouse
	var target_rotation_sway = Vector3(
		mouse_mov.y * rotation_sway_intensity.x * delta,
		mouse_mov.x * rotation_sway_intensity.y * delta,
		mouse_mov.x * rotation_sway_intensity.z * delta
	)
	
	var target_position_sway = Vector3(
		mouse_mov.x * position_sway_intensity.x * delta,
		mouse_mov.y * position_sway_intensity.y * delta,
		abs(mouse_mov.x) * position_sway_intensity.z * delta
	)
	
	# Interpolar suavemente
	current_sway = current_sway.lerp(target_rotation_sway, sway_lerp_speed * delta)
	current_position_sway = current_position_sway.lerp(target_position_sway, sway_lerp_speed * delta)
	
	# Aplicar el sway
	rotation = current_sway
	position = current_position_sway
	
	# Reducir gradualmente el movimiento del mouse
	mouse_mov = mouse_mov.lerp(Vector2.ZERO, return_speed * delta)
