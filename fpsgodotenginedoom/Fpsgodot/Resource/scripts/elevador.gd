extends StaticBody3D

@export var move_distance: float = 5.0      # Distancia vertical de movimiento
@export var move_speed: float = 2.0        # Velocidad de movimiento
@export var wait_time_at_ends: float = 3.0 # Tiempo de espera en cada extremo
@export var start_moving_up: bool = true   # Dirección inicial de movimiento

var is_moving: bool = true
var original_position: Vector3
var target_position: Vector3
var current_wait_time: float = 0.0

func _ready():
	original_position = global_position
	target_position = original_position + Vector3(0, move_distance, 0)
	
	# Si debe empezar moviéndose hacia abajo
	if !start_moving_up:
		global_position = target_position
		var temp = original_position
		original_position = target_position
		target_position = temp

func _physics_process(delta):
	if is_moving:
		# Mover el elevador
		var direction = (target_position - global_position).normalized()
		var movement = direction * move_speed * delta
		
		# Verificar si llegará al destino en este frame
		if global_position.distance_to(target_position) <= movement.length():
			global_position = target_position
			is_moving = false
			current_wait_time = wait_time_at_ends
		else:
			global_position += movement
	else:
		# Esperar antes de cambiar de dirección
		current_wait_time -= delta
		if current_wait_time <= 0:
			# Cambiar dirección
			var temp = original_position
			original_position = target_position
			target_position = temp
			is_moving = true
