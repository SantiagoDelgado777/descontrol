class_name HitBehavior
extends EnemyBehavior

var hit_timer: float = 0.0
var hit_duration: float = 0.5

func enter() -> void:
	hit_timer = 0.0
	enemy.movement_component.stop()

func update(delta: float) -> void:
	hit_timer += delta
	
	if hit_timer >= hit_duration:
		if enemy.vision_component.can_see_target():
			enemy.change_behavior("chase")
		else:
			enemy.change_behavior("patrol")

func get_state_name() -> String:
	return "hit"
