class_name IdleBehavior
extends EnemyBehavior

var idle_timer: float = 0.0

func enter() -> void:
	idle_timer = 0.0
	if enemy and enemy.movement_component:
		enemy.movement_component.stop()

func update(delta: float) -> void:
	idle_timer += delta
	
	if not enemy or not enemy.vision_component:
		return
	
	if enemy.vision_component.can_see_target():
		enemy.change_behavior("chase")
	elif idle_timer > 3.0 and randf() < 0.01:
		enemy.change_behavior("patrol")

func get_state_name() -> String:
	return "idle"
