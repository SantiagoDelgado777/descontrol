extends BaseEnemy
class_name FastEnemy

func _ready():
	enemy_type = "fast"
	super._ready()

func setup_components() -> void:
	super.setup_components()
	
	if movement_component:
		movement_component.speed = enemy_stats.speed * 2.3

func get_enemy_type() -> String:
	return "fast"
