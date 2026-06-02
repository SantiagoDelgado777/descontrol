class_name DeadBehavior
extends EnemyBehavior

var death_timer: float = 0.0
var death_duration: float = 3.0

func initialize(enemy_node):
	enemy = enemy_node

func enter() -> void:
	death_timer = 0.0
	
	if enemy and enemy.movement_component:
		enemy.movement_component.stop()
	
	# Animación de muerte
	if enemy.animation_component:
		enemy.animation_component.play_death()

func update(delta: float) -> void:
	if not enemy:
		return
	
	death_timer += delta
	
	# Aplicar gravedad
	if enemy.movement_component:
		enemy.movement_component.apply_gravity(delta)
		enemy.movement_component.apply_movement()
	
	enemy.move_and_slide()

func get_state_name() -> String:
	return "dead"
