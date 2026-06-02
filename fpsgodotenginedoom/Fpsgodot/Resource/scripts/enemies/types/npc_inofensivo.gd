extends BaseEnemy
class_name NPCInofensivo

func _ready():
	super._ready()
	enemy_type = "npc"
	if enemy_stats:
		enemy_stats.damage = 0
		enemy_stats.speed = 0.0
		enemy_stats.attack_range = 0.0
		enemy_stats.attack_cooldown = 0.0
		enemy_stats.vision_range = 0.0
		enemy_stats.vision_angle = 0.0
		enemy_stats.experience_value = 0
		enemy_stats.fight_or_flight_enabled = false
		
		if movement_component:
			movement_component.speed = 0.0
			movement_component.stop()
	
	if animation_component:
		animation_component.enemy_type = "npc"
		animation_component.update_animation("idle")

func _physics_process(delta):
	if _is_dead:
		return
	
	var new_target = get_tree().get_first_node_in_group("Player")
	if new_target and is_instance_valid(new_target):
		target = new_target
		if vision_component:
			vision_component.target = target
	
	if lod_system and target:
		var distance = global_position.distance_to(target.global_position)
		lod_system.update_lod(delta, distance)
	
	if movement_component:
		movement_component.apply_gravity(delta)
		movement_component.apply_movement()
	
	move_and_slide()
	
	if animation_component and target:
		animation_component.look_at_target(target.global_position)
		animation_component.update_animation("idle")

func _on_damaged(amount: int, is_fatal: bool = false):
	pass

func take_damage(amount: int, hit_type: String = "default"):
	pass

func get_enemy_type() -> String:
	return "npc"
