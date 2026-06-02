class_name CommandBehavior
extends EnemyBehavior

var buff_range: float = 20.0
var ally_buff_damage: float = 1.15
var ally_buff_speed: float = 1.10

func enter() -> void:
	enemy.movement_component.stop()
	
	# Obtener stats
	buff_range = enemy.enemy_stats.get_stat("buff_range", 20.0)
	ally_buff_damage = enemy.enemy_stats.get_stat("ally_buff_damage", 1.15)
	ally_buff_speed = enemy.enemy_stats.get_stat("ally_buff_speed", 1.10)
	
	_give_command()
	
	if enemy.animation_component:
		enemy.animation_component.update_animation("command")
	
	await get_tree().create_timer(1.0).timeout
	if not enemy.is_dead:
		enemy.change_behavior("chase")

func update(delta: float) -> void:
	pass

func _give_command() -> void:
	var allies = get_tree().get_nodes_in_group("Enemy")
	var buffed_count = 0
	
	for ally in allies:
		if ally == enemy or not is_instance_valid(ally):
			continue
		
		var distance = enemy.global_position.distance_to(ally.global_position)
		if distance <= buff_range:
			if ally.has_method("apply_buff"):
				var enemy_type = ally.get_enemy_type() if ally.has_method("get_enemy_type") else "basic"
				
				match enemy_type:
					"basic", "rusher", "fast":
						ally.apply_buff("speed_boost", ally_buff_speed, 8.0)
					"sniper", "tank", "berserker":
						ally.apply_buff("damage_boost", ally_buff_damage, 8.0)
					"medic", "technician":
						ally.apply_buff("cooldown_reduction", 0.7, 8.0)
				
				buffed_count += 1
	
	# Auto-buff
	if enemy.has_method("apply_buff"):
		enemy.apply_buff("damage_boost", 1.2, 12.0)
	
	if buffed_count > 0 and enemy.audio_component:
		enemy.audio_component.play_attack()
	
	_spawn_buff_effect()

func _spawn_buff_effect() -> void:
	var effect = OmniLight3D.new()
	effect.light_color = Color(1.0, 0.8, 0.3)
	effect.omni_range = 10.0
	effect.light_energy = 3.0
	effect.global_position = enemy.global_position + Vector3(0, 1.5, 0)
	
	enemy.get_parent().add_child(effect)
	
	var tween = enemy.create_tween()
	tween.tween_property(effect, "light_energy", 0.0, 0.5)
	tween.tween_callback(effect.queue_free)

func get_state_name() -> String:
	return "command"
