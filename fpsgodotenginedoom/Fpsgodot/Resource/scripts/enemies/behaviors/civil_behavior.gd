class_name CivilBehavior
extends EnemyBehavior

var walk_speed: float = 2.5
var patrol_points: Array = []
var current_patrol_index: int = 0
var wait_time: float = 0.0
var wait_duration: float = 2.0
var wander_radius: float = 6.0
var wander_timer: float = 0.0
var wander_interval: float = 3.0
var is_fleeing: bool = false
var flee_target: Vector3 = Vector3.ZERO
var flee_start_time: float = 0.0
var flee_duration: float = 5.0

func initialize(enemy_node):
	enemy = enemy_node

func enter() -> void:
	print("🚶 [Civil] ", enemy.name, " ENTRÓ EN MODO CIVIL")
	
	if enemy.movement_component:
		enemy.movement_component.speed = walk_speed
	
	_setup_patrol_points()
	
	if enemy.animation_component:
		enemy.animation_component.update_animation("patrol")

func update(delta: float) -> void:
	if not enemy:
		return
	
	if is_fleeing:
		_update_flee(delta)
		return
	
	if wait_time > 0:
		wait_time -= delta
		if enemy.movement_component:
			enemy.movement_component.stop()
		return
	
	if patrol_points.is_empty():
		_update_wandering(delta)
	else:
		_update_patrol(delta)
	
	_update_animation_direction()

func _update_patrol(delta: float) -> void:
	if patrol_points.is_empty():
		return
	
	var target_pos = patrol_points[current_patrol_index]
	var distance = enemy.global_position.distance_to(target_pos)
	
	if distance < 1.5:
		wait_time = wait_duration
		current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
		if enemy.movement_component:
			enemy.movement_component.stop()
		return
	
	if enemy.movement_component:
		enemy.movement_component.move_towards(target_pos)

func _update_wandering(delta: float) -> void:
	wander_timer += delta
	
	if wander_timer >= wander_interval:
		wander_timer = 0
		
		var random_angle = randf() * PI * 2
		var random_distance = randf_range(3.0, wander_radius)
		var random_pos = enemy.global_position + Vector3(cos(random_angle), 0, sin(random_angle)) * random_distance
		
		random_pos.x = clamp(random_pos.x, -50, 50)
		random_pos.z = clamp(random_pos.z, -50, 50)
		
		if enemy.movement_component:
			enemy.movement_component.move_towards(random_pos)

func _setup_patrol_points() -> void:
	var start_pos = enemy.global_position
	patrol_points = []
	
	for i in range(4):
		var angle = (i * PI * 2 / 4) + randf_range(-0.5, 0.5)
		var radius = randf_range(5.0, 10.0)
		var point = start_pos + Vector3(cos(angle), 0, sin(angle)) * radius
		point.x = clamp(point.x, -50, 50)
		point.z = clamp(point.z, -50, 50)
		patrol_points.append(point)

func start_fleeing(from_position: Vector3) -> void:
	is_fleeing = true
	flee_start_time = Time.get_ticks_msec() / 1000.0
	
	var flee_direction = (enemy.global_position - from_position).normalized()
	flee_target = enemy.global_position + flee_direction * 12.0
	
	flee_target.x = clamp(flee_target.x, -50, 50)
	flee_target.z = clamp(flee_target.z, -50, 50)
	
	if enemy.movement_component:
		enemy.movement_component.speed = walk_speed * 1.5
		enemy.movement_component.move_towards(flee_target)
	
	if enemy.animation_component:
		enemy.animation_component.update_animation("flee")
	
	print("💨 [Civil] ", enemy.name, " ENTRÓ EN MODO HUÍDA!")

func _update_flee(delta: float) -> void:
	var current_time = Time.get_ticks_msec() / 1000.0
	
	if current_time - flee_start_time > flee_duration:
		is_fleeing = false
		if enemy.movement_component:
			enemy.movement_component.speed = walk_speed
		if enemy.animation_component:
			enemy.animation_component.update_animation("patrol")
		print("🚶 [Civil] ", enemy.name, " VOLVIÓ A MODO NORMAL")
		return
	
	if not enemy.movement_component:
		return
	
	var distance = enemy.global_position.distance_to(flee_target)
	
	if distance < 2.0:
		var random_angle = randf() * PI * 2
		flee_target = enemy.global_position + Vector3(cos(random_angle), 0, sin(random_angle)) * 10.0
		flee_target.x = clamp(flee_target.x, -50, 50)
		flee_target.z = clamp(flee_target.z, -50, 50)
	
	enemy.movement_component.move_towards(flee_target)

func _update_animation_direction():
	if not enemy or not enemy.animation_component:
		return
	
	var move_velocity = enemy.movement_component.get_velocity() if enemy.movement_component else Vector3.ZERO
	
	if move_velocity.length() < 0.1:
		return
	
	var angle = atan2(move_velocity.x, move_velocity.z)
	var new_direction = enemy.animation_component.calculate_direction_from_angle(angle)
	
	if new_direction != enemy.animation_component.current_direction:
		enemy.animation_component.current_direction = new_direction
		enemy.animation_component.update_animation(get_state_name())

func get_state_name() -> String:
	if is_fleeing:
		return "flee"
	return "patrol"
