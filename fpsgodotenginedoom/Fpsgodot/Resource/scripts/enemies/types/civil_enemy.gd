extends BaseEnemy
class_name CivilEnemy

func _ready():
	add_to_group("Civil")
	
	if not stats_resource:
		stats_resource = EnemyStats.new()
	
	stats_resource.is_passive = true
	stats_resource.fight_or_flight_enabled = false
	stats_resource.damage = 0
	stats_resource.attack_range = 0.0
	stats_resource.speed = 2.5
	stats_resource.vision_range = 0.0
	stats_resource.vision_angle = 0.0
	stats_resource.max_health = 50
	stats_resource.experience_value = 10
	
	enemy_type = "civil"
	
	super._ready()
	
	if animation_component:
		animation_component.enemy_type = "civil"
		animation_component.set_facing_mode(AnimationComponent.FacingMode.MOVEMENT)
		animation_component.set_combat_mode(false)
		animation_component.target_node = null
		
		if animation_component.has_method("set_civilian_mode"):
			animation_component.set_civilian_mode(true)
	
	if vision_component:
		vision_component.range = 0.0
		vision_component.angle = 0.0
		vision_component.target = null
	
	await get_tree().process_frame
	change_behavior("civil")
	
	print("🚶 [Civil] Civil inicializado correctamente")

func take_damage(amount: int, hit_type: String = "default"):
	if not _is_dead:
		speak_on_damage()
		
		if current_behavior and current_behavior.has_method("start_fleeing"):
			current_behavior.start_fleeing(global_position)
		
		var hc = get_node_or_null("HighlightComponent")
		if hc and hc.has_method("flash_damage"):
			hc.flash_damage()
		
		if particle_pool:
			particle_pool.spawn("blood", global_position + Vector3(randf_range(-0.3, 0.3), 0.5, randf_range(-0.3, 0.3)))
		
		if health_component:
			health_component.take_damage(amount, hit_type)
		
		if animation_component:
			animation_component.play_hit()

func _on_died(hit_type: String = "default"):
	_is_dead = true
	_spawn_death_effect()
	_spawn_gore_effects()
	speak_on_death()
	change_behavior("dead")
	await get_tree().create_timer(3.0).timeout
	queue_free()

func is_civilian() -> bool:
	return true

func get_enemy_name() -> String:
	return "Civil"
