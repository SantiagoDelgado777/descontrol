class_name InvestigateBehavior
extends EnemyBehavior

var investigation_timer: float = 0.0
var max_investigation_time: float = 5.0
var last_known_position: Vector3 = Vector3.ZERO
var arrived: bool = false
var stuck_timer: float = 0.0
var last_position: Vector3
var no_movement_frames: int = 0

func initialize(enemy_node):
	enemy = enemy_node

func enter() -> void:
	investigation_timer = 0.0
	arrived = false
	stuck_timer = 0.0
	no_movement_frames = 0
	last_position = enemy.global_position
	
	# 🔥 Obtener última posición conocida
	if enemy.has_method("get_last_known_position"):
		last_known_position = enemy.get_last_known_position()
	elif enemy.has_meta("last_known_player_position"):
		last_known_position = enemy.get_meta("last_known_player_position")
	else:
		last_known_position = enemy.global_position
	
	# Si la posición es muy cercana, ir a patrulla directamente
	if last_known_position == Vector3.ZERO or last_known_position.distance_to(enemy.global_position) < 1.5:
		print("🔍 [Investigate] Posición demasiado cercana, pasando a patrol")
		enemy.change_behavior("patrol")
		return
	
	if enemy.movement_component:
		enemy.movement_component.move_towards(last_known_position)
	
	if enemy.animation_component:
		enemy.animation_component.update_animation("investigate")
		
		# 🔥 CRÍTICO: Configurar orientación para investigación
		enemy.animation_component.set_facing_mode(enemy.animation_component.FacingMode.MOVEMENT)
		enemy.animation_component.set_combat_mode(false)

func update(delta: float) -> void:
	if not enemy or not enemy.movement_component:
		return
	
	# 🔥 PRIORIDAD 1: Si vuelve a ver al jugador, volver a chase
	if enemy.vision_component and enemy.vision_component.can_see_target():
		print("👁️ [Investigate] ", enemy.name, " volvió a ver al jugador! Volviendo a chase")
		enemy.change_behavior("chase")
		return
	
	investigation_timer += delta
	
	# 🔥 Detección de stuck
	var current_pos = enemy.global_position
	if current_pos.distance_to(last_position) < 0.1:
		stuck_timer += delta
		no_movement_frames += 1
	else:
		stuck_timer = 0.0
		no_movement_frames = 0
		last_position = current_pos
	
	# Si está atascado por más de 2 segundos o 30 frames, pasar a patrol
	if stuck_timer > 2.0 or no_movement_frames > 30:
		print("🚶 [Investigate] ", enemy.name, " atascado, pasando a patrol")
		enemy.change_behavior("patrol")
		return
	
	var distance = enemy.global_position.distance_to(last_known_position)
	
	if not arrived and distance < 1.5:
		arrived = true
		enemy.movement_component.stop()
		print("📍 [Investigate] ", enemy.name, " llegó al punto de investigación")
	
	if arrived:
		if investigation_timer >= max_investigation_time:
			print("🔍 [Investigate] Tiempo de investigación agotado, pasando a patrol")
			enemy.change_behavior("patrol")
	else:
		if investigation_timer >= max_investigation_time:
			print("🔍 [Investigate] Tiempo límite excedido sin llegar, pasando a patrol")
			enemy.change_behavior("patrol")
		else:
			# Seguir moviéndose hacia el punto
			enemy.movement_component.move_towards(last_known_position)
			
			# 🔥 Actualizar dirección de movimiento para la animación
			var move_direction = (last_known_position - enemy.global_position).normalized()
			if move_direction.length() > 0.1 and enemy.animation_component:
				enemy.animation_component.update_direction_from_movement(move_direction)

func get_state_name() -> String:
	return "investigate"
