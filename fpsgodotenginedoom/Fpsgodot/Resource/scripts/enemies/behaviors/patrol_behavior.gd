class_name PatrolBehavior
extends EnemyBehavior

var patrol_center: Vector3
var patrol_radius: float = 8.0
var wait_time: float = 2.0
var is_waiting: bool = false
var wait_timer: float = 0.0
var stuck_timer: float = 0.0
var stuck_threshold: float = 2.0
var last_position: Vector3
var current_target: Vector3

func initialize(enemy_node):
	enemy = enemy_node

func enter() -> void:
	patrol_center = enemy.global_position
	is_waiting = false
	wait_timer = 0.0
	stuck_timer = 0.0
	last_position = enemy.global_position
	generate_new_target()

func update(delta: float) -> void:
	if not enemy or not enemy.movement_component:
		return
	
	# 🔥 PRIORIDAD 1: Si ve al jugador, cambiar a chase
	if enemy.vision_component and enemy.vision_component.can_see_target():
		print("👁️ [Patrol] ", enemy.name, " vio al jugador! Cambiando a chase")
		enemy.change_behavior("chase")
		return
	
	# 🔥 DETECCIÓN DE STUCK
	var current_pos = enemy.global_position
	var moved_distance = current_pos.distance_to(last_position)
	
	if moved_distance < 0.05:
		stuck_timer += delta
	else:
		stuck_timer = 0.0
		last_position = current_pos
	
	if stuck_timer > stuck_threshold:
		generate_new_target()
		stuck_timer = 0.0
		return
	
	# 🔥 ESPERA EN PUNTO
	if is_waiting:
		wait_timer += delta
		enemy.movement_component.stop()
		
		if wait_timer >= wait_time:
			is_waiting = false
			wait_timer = 0.0
			generate_new_target()
		return
	
	# 🔥 MOVIMIENTO HACIA EL PUNTO
	var distance_to_target = enemy.global_position.distance_to(current_target)
	
	if distance_to_target < 1.0:
		is_waiting = true
		wait_timer = 0.0
	else:
		enemy.movement_component.move_towards(current_target)
		
		# 🔥 Actualizar dirección de movimiento para la animación
		if enemy.animation_component:
			var move_direction = (current_target - enemy.global_position).normalized()
			if move_direction.length() > 0.1:
				enemy.animation_component.update_direction_from_movement(move_direction)

func generate_new_target():
	# Generar punto aleatorio dentro del radio
	var random_angle = randf() * TAU
	var random_distance = patrol_radius * (0.3 + randf() * 0.7)  # Entre 30% y 100% del radio
	var random_offset = Vector3(cos(random_angle), 0, sin(random_angle)) * random_distance
	
	current_target = patrol_center + random_offset
	current_target.y = enemy.global_position.y  # Mantener altura

func get_state_name() -> String:
	return "patrol"
