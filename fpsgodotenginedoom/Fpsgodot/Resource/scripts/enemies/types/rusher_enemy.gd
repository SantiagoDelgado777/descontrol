extends BaseEnemy
class_name RusherEnemy

func _ready():
	enemy_type = "rusher"
	super._ready()

func setup_components() -> void:
	super.setup_components()
	
	if movement_component:
		movement_component.speed = enemy_stats.speed * 1.2

func setup_behaviors() -> void:
	super.setup_behaviors()

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	
	super._physics_process(delta)
	
	if current_behavior and current_behavior.get_state_name() == "chase":
		var player = target
		if not player or not is_instance_valid(player):
			change_behavior("patrol")
			return
		
		var direction = (player.global_position - global_position).normalized()
		direction.y = 0
		
		if direction.length() > 0:
			var target_rotation = atan2(direction.x, direction.z)
			rotation.y = target_rotation
		
		var distance = global_position.distance_to(player.global_position)
		if distance <= enemy_stats.attack_range:
			change_behavior("attack")
		
		if health_component.get_percentage() <= 0.2:
			change_behavior("flee")

func get_enemy_type() -> String:
	return "rusher"
