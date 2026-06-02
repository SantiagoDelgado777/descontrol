class_name AttackBehavior
extends EnemyBehavior

var attack_timer: float = 0.0
var stuck_timer: float = 0.0
var fight_to_death: bool = true
var _attack_start_time: float = 0.0
var MIN_ATTACK_DURATION: float = 0.3
var _has_performed_first_attack: bool = false
var FIRST_ATTACK_DELAY: float = 0.1

func enter() -> void:
	attack_timer = 0.0
	stuck_timer = 0.0
	_attack_start_time = Time.get_ticks_msec() / 1000.0
	_has_performed_first_attack = false
	
	if enemy and enemy.movement_component:
		enemy.movement_component.stop()
	
	if enemy and enemy.enemy_stats:
		fight_to_death = enemy.enemy_stats.get_stat("fight_to_death", true)
	
	var target = enemy.vision_component.get_target()
	print("⚔️⚔️⚔️ [Attack] ", enemy.name, " ENTRÓ EN MODO ATAQUE contra: ", target.name if target else "null")

func update(delta: float) -> void:
	if not enemy:
		return
	
	if enemy.has_method("is_affected_by_combat") and enemy.is_affected_by_combat():
		return
	
	var current_time = Time.get_ticks_msec() / 1000.0
	var time_in_attack = current_time - _attack_start_time
	
	attack_timer += delta
	
	var target = enemy.vision_component.get_target()
	
	if not target or not is_instance_valid(target):
		stuck_timer += delta
		if stuck_timer > 2.0:
			print("⚠️ [Attack] ", enemy.name, " perdió target, volviendo a chase")
			enemy.change_behavior("chase")
		return
	
	stuck_timer = 0.0
	
	if target.is_in_group("Civil") and target.has_method("is_dead") and target.is_dead():
		print("💀 [Attack] ", enemy.name, " el civil murió, volviendo a chase")
		enemy.change_behavior("chase")
		return
	
	var distance = enemy.global_position.distance_to(target.global_position)
	var can_see = enemy.vision_component.can_see_target()
	
	var actual_cooldown = enemy.enemy_stats.attack_cooldown if enemy.enemy_stats else 2.0
	
	if not can_see and time_in_attack > MIN_ATTACK_DURATION:
		print("🧱 [Attack] ", enemy.name, " perdió visión, volviendo a chase")
		enemy.change_behavior("chase")
		return
	
	if distance > enemy.enemy_stats.attack_range and can_see:
		if enemy.movement_component:
			enemy.movement_component.move_towards(target.global_position)
		return
	
	if distance > enemy.enemy_stats.attack_range and not can_see and time_in_attack > MIN_ATTACK_DURATION:
		print("🧱 [Attack] ", enemy.name, " fuera de rango sin visión, volviendo a chase")
		enemy.change_behavior("chase")
		return
	
	if can_see or distance <= enemy.enemy_stats.attack_range:
		var direction = (target.global_position - enemy.global_position).normalized()
		if direction.length() > 0:
			var target_rotation = atan2(direction.x, direction.z)
			enemy.rotation.y = target_rotation
	
	if not _has_performed_first_attack:
		if attack_timer >= FIRST_ATTACK_DELAY:
			if distance <= enemy.enemy_stats.attack_range:
				print("🔨🔨🔨 [Attack] ", enemy.name, " ¡PRIMER ATAQUE! Daño: ", enemy.enemy_stats.damage, " contra: ", target.name)
				perform_attack(target)
				_has_performed_first_attack = true
				attack_timer = 0.0
		return
	
	if attack_timer >= actual_cooldown:
		if distance <= enemy.enemy_stats.attack_range:
			print("🔨🔨🔨 [Attack] ", enemy.name, " ¡ATAQUE SIGUIENTE! Daño: ", enemy.enemy_stats.damage, " (CD: ", actual_cooldown, "s)")
			perform_attack(target)
			attack_timer = 0.0

func perform_attack(target: Node3D) -> void:
	if target.has_method("take_damage"):
		var damage = enemy.enemy_stats.damage
		target.take_damage(damage)
		
		if target.has_method("apply_knockback"):
			var knockback_direction = (target.global_position - enemy.global_position).normalized()
			knockback_direction.y = 0
			var knockback_force = knockback_direction * 12.0
			target.apply_knockback(knockback_force, 15.0)
		
		if enemy.audio_component:
			enemy.audio_component.play_attack()
		print("   ✅ Ataque ejecutado contra: ", target.name)
		
		if target.has_method("add_camera_shake"):
			target.add_camera_shake(0.3)
	else:
		print("   ❌ EL TARGET NO TIENE MÉTODO take_damage!")

func get_state_name() -> String:
	return "attack"
