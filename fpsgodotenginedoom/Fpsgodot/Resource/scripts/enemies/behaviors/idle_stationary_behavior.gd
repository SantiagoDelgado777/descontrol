class_name IdleStationaryBehavior
extends EnemyBehavior

func initialize(enemy_node):
	enemy = enemy_node

func enter() -> void:
	if enemy and enemy.movement_component:
		enemy.movement_component.stop()
	
	# Opcional: animación idle
	if enemy.animation_component:
		enemy.animation_component.update_animation("idle")
	
	print("🚶 [IdleStationary] ", enemy.name, " se queda quieto")

func update(delta: float) -> void:
	# No hace nada
	pass

func get_state_name() -> String:
	return "idle_stationary"
