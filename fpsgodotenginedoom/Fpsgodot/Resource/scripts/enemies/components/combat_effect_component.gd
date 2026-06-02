extends Node
class_name CombatEffectComponent

enum EffectType {
	STUN,
	LAUNCH,
	KNOCKBACK,
	STAGGER,
	FLOATING,
	GROUND_SLAM,
	WALL_SPLAT,
	DISORIENT,
	WEAK,
	CRIPPLED
}

var active_effects: Dictionary = {}
var is_stunned: bool = false
var is_launched: bool = false
var is_floating: bool = false
var is_disoriented: bool = false
var is_weak: bool = false
var is_crippled: bool = false

var parent_enemy: Node
var original_gravity: float = 0.0
var original_speed: float = 0.0
var original_damage_reduction: float = 0.0
var original_ai_enabled: bool = true

signal effect_started(effect_type: int, duration: float)
signal effect_ended(effect_type: int)
signal enemy_impacted(position: Vector3, normal: Vector3, force: float)

func _ready() -> void:
	parent_enemy = get_parent()
	await get_tree().process_frame
	_capture_original_values()

func _capture_original_values() -> void:
	if parent_enemy and parent_enemy.has_method("get_movement_component"):
		var movement = parent_enemy.get_movement_component()
		if movement:
			original_speed = movement.speed
			original_gravity = movement.gravity if "gravity" in movement else 50.0
			# Asegurar gravedad real
			if original_gravity < 40.0:
				original_gravity = 50.0

func apply_effect(effect_type: int, params: Dictionary) -> void:
	if parent_enemy and parent_enemy.has_method("is_dead") and parent_enemy.is_dead():
		return
	
	var duration = params.get("duration", 0.5)
	var force = params.get("force", 10.0)
	var source = params.get("source", null)
	
	print("🎯 [EFECTO] ", parent_enemy.name, " recibe: ", EffectType.keys()[effect_type], " por ", duration, "s")
	
	match effect_type:
		EffectType.STUN:
			_apply_stun(duration)
		EffectType.LAUNCH:
			var height = params.get("launch_height", 5.0)
			_apply_launch(force, height, duration)
		EffectType.KNOCKBACK:
			var direction = _get_knockback_direction(source, force)
			_apply_knockback(direction * force, duration, source)
		EffectType.STAGGER:
			_apply_stagger(duration)
		EffectType.FLOATING:
			var float_duration = params.get("float_duration", duration)
			_apply_floating(float_duration, force)
		EffectType.GROUND_SLAM:
			var slam_damage = params.get("slam_damage", 5)
			_apply_ground_slam(force, slam_damage, duration)
		EffectType.WALL_SPLAT:
			var wall_damage = params.get("wall_damage", 10)
			_apply_wall_splat(force, wall_damage, duration)
		EffectType.DISORIENT:
			_apply_disorient(duration)
		EffectType.WEAK:
			var multiplier = params.get("damage_multiplier", 0.5)
			_apply_weak(duration, multiplier)
		EffectType.CRIPPLED:
			var multiplier = params.get("speed_multiplier", 0.4)
			_apply_crippled(duration, multiplier)
	
	active_effects[effect_type] = duration
	effect_started.emit(effect_type, duration)

func _get_knockback_direction(source: Node, force: float) -> Vector3:
	if source and parent_enemy:
		var direction = (parent_enemy.global_position - source.global_position).normalized()
		direction.y = 0
		return direction
	return -parent_enemy.global_transform.basis.z

func _apply_stun(duration: float) -> void:
	if is_stunned:
		return
	
	is_stunned = true
	_set_enemy_speed(0)
	
	if parent_enemy and parent_enemy.has_method("change_behavior"):
		parent_enemy.change_behavior("hit")
	
	_spawn_visual_effect("stun")
	await _create_timer(duration)
	
	if is_stunned and parent_enemy and not parent_enemy.is_dead():
		is_stunned = false
		_restore_enemy_speed()
		_restore_previous_behavior()
		effect_ended.emit(EffectType.STUN)

func _apply_launch(force: float, height: float, duration: float) -> void:
	if is_launched:
		return
	
	is_launched = true
	_set_enemy_gravity(original_gravity)  # ← Esto es 50.0
	_apply_impulse(Vector3(0, height * 5.0, 0))  # ← height=5 → impulso=25
	
	await _create_timer(duration)  # ← espera 2 segundos
	
	if is_launched:
		is_launched = false
		_restore_enemy_gravity()
		var fall_damage = int(height * 2.0)
		parent_enemy.take_damage(fall_damage)

func _apply_knockback(force: Vector3, duration: float, source: Node = null) -> void:
	_apply_impulse(force)
	_set_enemy_speed(original_speed * 0.3)
	
	if parent_enemy and parent_enemy.has_method("apply_knockback"):
		parent_enemy.apply_knockback(force, force.length(), source)
	
	await get_tree().process_frame
	var wall_impact = _check_wall_collision()
	if wall_impact.has_collided:
		enemy_impacted.emit(wall_impact.point, wall_impact.normal, force.length())
		effect_ended.emit(EffectType.WALL_SPLAT)
	
	await _create_timer(duration)
	
	if parent_enemy and not parent_enemy.is_dead():
		_restore_enemy_speed()
		effect_ended.emit(EffectType.KNOCKBACK)

func _apply_stagger(duration: float) -> void:
	_set_enemy_speed(original_speed * 0.2)
	
	if parent_enemy and parent_enemy.has_method("change_behavior"):
		parent_enemy.change_behavior("hit")
	
	await _create_timer(duration)
	
	if parent_enemy and not parent_enemy.is_dead():
		_restore_enemy_speed()
		_restore_previous_behavior()
		effect_ended.emit(EffectType.STAGGER)

func _apply_floating(duration: float, force: float) -> void:
	is_floating = true
	_set_enemy_gravity(original_gravity * 0.2)
	_apply_impulse(Vector3(0, force, 0))
	
	await _create_timer(duration)
	
	if is_floating and parent_enemy and not parent_enemy.is_dead():
		is_floating = false
		_restore_enemy_gravity()
		effect_ended.emit(EffectType.FLOATING)

func _apply_ground_slam(force: float, slam_damage: int, duration: float) -> void:
	_apply_impulse(Vector3(0, -force * 2, 0))
	
	if parent_enemy.has_method("take_damage"):
		parent_enemy.take_damage(slam_damage)
	
	_spawn_visual_effect("explosion")
	_apply_stun(duration)

func _apply_wall_splat(force: float, wall_damage: int, duration: float) -> void:
	var wall = _check_wall_collision()
	if wall.has_collided:
		if parent_enemy.has_method("take_damage"):
			parent_enemy.take_damage(wall_damage)
		_spawn_visual_effect("spark", wall.point, wall.normal)
		_apply_stun(duration * 0.5)

func _apply_disorient(duration: float) -> void:
	is_disoriented = true
	_set_enemy_speed(original_speed * 1.5)
	
	await _create_timer(duration)
	
	if is_disoriented and parent_enemy and not parent_enemy.is_dead():
		is_disoriented = false
		_restore_enemy_speed()
		effect_ended.emit(EffectType.DISORIENT)

func _apply_weak(duration: float, multiplier: float) -> void:
	is_weak = true
	if parent_enemy and parent_enemy.has_method("get_health_component"):
		var health = parent_enemy.get_health_component()
		if health and "damage_reduction" in health:
			health.damage_reduction = health.damage_reduction * multiplier
	
	await _create_timer(duration)
	
	if is_weak and parent_enemy and not parent_enemy.is_dead():
		is_weak = false
		if parent_enemy.has_method("get_health_component"):
			var health = parent_enemy.get_health_component()
			if health and "damage_reduction" in health:
				health.damage_reduction = original_damage_reduction
		effect_ended.emit(EffectType.WEAK)

func _apply_crippled(duration: float, multiplier: float) -> void:
	is_crippled = true
	_set_enemy_speed(original_speed * multiplier)
	
	await _create_timer(duration)
	
	if is_crippled and parent_enemy and not parent_enemy.is_dead():
		is_crippled = false
		_restore_enemy_speed()
		effect_ended.emit(EffectType.CRIPPLED)

func _set_enemy_speed(speed: float) -> void:
	if parent_enemy and parent_enemy.has_method("get_movement_component"):
		var movement = parent_enemy.get_movement_component()
		if movement and "speed" in movement:
			movement.speed = speed

func _restore_enemy_speed() -> void:
	if parent_enemy and parent_enemy.has_method("get_movement_component"):
		var movement = parent_enemy.get_movement_component()
		if movement and "speed" in movement:
			movement.speed = original_speed

func _set_enemy_gravity(gravity: float) -> void:
	if parent_enemy and parent_enemy.has_method("get_movement_component"):
		var movement = parent_enemy.get_movement_component()
		if movement and "gravity" in movement:
			movement.gravity = gravity

func _restore_enemy_gravity() -> void:
	if parent_enemy and parent_enemy.has_method("get_movement_component"):
		var movement = parent_enemy.get_movement_component()
		if movement and "gravity" in movement:
			movement.gravity = original_gravity

func _apply_impulse(force: Vector3) -> void:
	if parent_enemy and parent_enemy.has_method("get_movement_component"):
		var movement = parent_enemy.get_movement_component()
		if movement and "velocity" in movement:
			movement.velocity += force

func _check_wall_collision() -> Dictionary:
	if not parent_enemy or not parent_enemy.has_method("get_movement_component"):
		return {"has_collided": false}
	
	var movement = parent_enemy.get_movement_component()
	if not movement or not "velocity" in movement:
		return {"has_collided": false}
	
	var space_state = parent_enemy.get_world_3d().direct_space_state
	if not space_state:
		return {"has_collided": false}
	
	var query = PhysicsRayQueryParameters3D.create(
		parent_enemy.global_position,
		parent_enemy.global_position + movement.velocity.normalized() * 2.0
	)
	var result = space_state.intersect_ray(query)
	
	return {
		"has_collided": not result.is_empty(),
		"point": result.get("position", Vector3.ZERO),
		"normal": result.get("normal", Vector3.ZERO)
	}

func _spawn_visual_effect(effect_type: String, position: Vector3 = Vector3.ZERO, normal: Vector3 = Vector3.UP) -> void:
	var spawn_pos = position if position != Vector3.ZERO else parent_enemy.global_position
	var particle_pool = get_node("/root/ParticlePool")
	if particle_pool:
		match effect_type:
			"stun":
				for i in range(3):
					particle_pool.spawn("spark", spawn_pos + Vector3(randf_range(-0.3, 0.3), 1.5, randf_range(-0.3, 0.3)))
			"launch":
				particle_pool.spawn("explosion", spawn_pos)
			"explosion":
				particle_pool.spawn("explosion", spawn_pos)
			"spark":
				particle_pool.spawn("spark", spawn_pos, normal)

func _restore_previous_behavior() -> void:
	if not parent_enemy or not parent_enemy.has_method("get_vision_component"):
		return
	
	var vision = parent_enemy.get_vision_component()
	if vision and vision.has_method("can_see_target") and vision.can_see_target():
		if parent_enemy.has_method("change_behavior"):
			parent_enemy.change_behavior("chase")
	else:
		if parent_enemy.has_method("change_behavior"):
			parent_enemy.change_behavior("idle")

func _create_timer(seconds: float):
	var timer = get_tree().create_timer(seconds)
	await timer.timeout

func is_affected() -> bool:
	return is_stunned or is_launched or is_floating or is_disoriented

func get_active_effects() -> Dictionary:
	return active_effects.duplicate()

func clear_all_effects() -> void:
	is_stunned = false
	is_launched = false
	is_floating = false
	is_disoriented = false
	is_weak = false
	is_crippled = false
	active_effects.clear()
	_restore_enemy_speed()
	_restore_enemy_gravity()
