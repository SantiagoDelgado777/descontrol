class_name PassiveBehavior
extends EnemyBehavior

func initialize(enemy_node):
	enemy = enemy_node

func enter() -> void:
	# Detener movimiento
	if enemy and enemy.movement_component:
		enemy.movement_component.stop()
	
	print("🦌 [Passive] ", enemy.name, " ENTRÓ EN MODO PASIVO - Quieto, no ataca")

func update(delta: float) -> void:
	# No hace nada - solo se queda quieto
	pass

func get_state_name() -> String:
	return "passive"
