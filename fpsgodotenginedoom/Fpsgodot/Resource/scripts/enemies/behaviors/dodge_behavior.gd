class_name DodgeBehavior
extends EnemyBehavior

var dodge_timer: float = 0.0
var dodge_duration: float = 0.5
var dodge_direction: Vector3 = Vector3.ZERO
var dodge_speed: float = 8.0

func enter() -> void:
	dodge_timer = 0.0
	
	# 🔥 CALCULAR DIRECCIÓN DE ESQUIVE (aleatoria perpendicular al jugador)
	var player = get_tree().get_first_node_in_group("Player")
	if player:
		var to_player = (player.global_position - enemy.global_position).normalized()
		# Dirección perpendicular (derecha o izquierda)
		var perpendicular = Vector3(to_player.z, 0, -to_player.x)
		if randf() < 0.5:
			perpendicular = -perpendicular
		dodge_direction = perpendicular.normalized()
	else:
		dodge_direction = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	
	# 🔥 MOVIMIENTO DE ESQUIVE
	if enemy.movement_component:
		enemy.movement_component.stop()  # Detener movimiento actual
		var dodge_position = enemy.global_position + dodge_direction * 3.0
		enemy.movement_component.move_towards(dodge_position)
		enemy.movement_component.set_speed(dodge_speed)
	
	# Animación de esquive
	if enemy.animation_component:
		enemy.animation_component.play_dodge()

func update(delta: float) -> void:
	if not enemy or not enemy.movement_component:
		return
	
	dodge_timer += delta
	
	# 🔥 VERIFICAR SI TERMINÓ EL ESQUIVE
	if dodge_timer >= dodge_duration:
		# Restaurar velocidad normal
		enemy.movement_component.set_speed(enemy.enemy_stats.speed)
		
		# Volver a chase si ve al jugador
		if enemy.vision_component and enemy.vision_component.can_see_target():
			enemy.change_behavior("chase")
		else:
			enemy.change_behavior("patrol")

func exit() -> void:
	if enemy and enemy.movement_component:
		enemy.movement_component.set_speed(enemy.enemy_stats.speed)

func get_state_name() -> String:
	return "dodge"
