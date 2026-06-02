extends Node
class_name MovementComponent

signal movement_direction_changed(direction: Vector3)

var speed: float = 5.0
var velocity: Vector3 = Vector3.ZERO
var target_direction: Vector3 = Vector3.ZERO
var gravity: float = 30.0  # ← CAMBIADO de 50 a 30 (igual que el player)
var parent: CharacterBody3D
var last_direction: Vector3 = Vector3.ZERO

func _ready():
	parent = get_parent() as CharacterBody3D
	if gravity < 25.0:
		gravity = 30.0

func move_towards(target: Vector3) -> void:
	if not parent:
		return
	
	var parent_enemy = parent
	if parent_enemy:
		if parent_enemy.has_method("is_affected_by_combat") and parent_enemy.is_affected_by_combat():
			return
		if parent_enemy.has_method("get_combat_effect_component"):
			var effect_comp = parent_enemy.get_combat_effect_component()
			if effect_comp and effect_comp.is_launched:
				# ✅ DURANTE LAUNCH: NO RESETEAR velocity.y
				var direction = (target - parent.global_position).normalized()
				direction.y = 0
				if direction.length() > 0:
					velocity.x = direction.x * speed
					velocity.z = direction.z * speed
					_rotate_toward(direction)
				return
	
	# Comportamiento normal
	var direction = (target - parent.global_position).normalized()
	direction.y = 0
	
	if direction.length() > 0:
		target_direction = direction
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		velocity.y = 0  # ← Solo resetear en modo normal
		_rotate_toward(direction)
		
		if direction != last_direction:
			last_direction = direction
			movement_direction_changed.emit(direction)

func move_away(target: Vector3) -> void:
	if not parent:
		return
	
	var parent_enemy = parent
	if parent_enemy:
		if parent_enemy.has_method("is_affected_by_combat") and parent_enemy.is_affected_by_combat():
			return
		if parent_enemy.has_method("get_combat_effect_component"):
			var effect_comp = parent_enemy.get_combat_effect_component()
			if effect_comp and effect_comp.is_launched:
				return
	
	var direction = (parent.global_position - target).normalized()
	direction.y = 0
	
	if direction.length() > 0:
		var away_position = parent.global_position + direction * 10
		move_towards(away_position)

func stop() -> void:
	velocity = Vector3.ZERO
	target_direction = Vector3.ZERO
	last_direction = Vector3.ZERO

func apply_gravity(delta: float) -> void:
	if not parent:
		return
	
	if not parent.is_on_floor():
		velocity.y -= gravity * delta
	else:
		if velocity.y < 0:
			velocity.y = 0

func apply_movement() -> void:
	if parent:
		parent.velocity = velocity

func _rotate_toward(direction: Vector3) -> void:
	if not parent or direction.length() == 0:
		return
	
	var target_rotation = atan2(direction.x, direction.z)
	parent.rotation.y = target_rotation

func get_distance_to(target: Vector3) -> float:
	if not parent:
		return 9999.0
	return parent.global_position.distance_to(target)

func get_distance_to_player() -> float:
	var player = get_tree().get_first_node_in_group("Player")
	if player:
		return get_distance_to(player.global_position)
	return 9999.0

func get_velocity() -> Vector3:
	return velocity

func set_speed(new_speed: float) -> void:
	speed = new_speed

func get_speed() -> float:
	return speed

func is_in_launch_state() -> bool:
	if not parent or not parent.has_method("get_combat_effect_component"):
		return false
	
	var effect_comp = parent.get_combat_effect_component()
	return effect_comp and effect_comp.is_launched

func can_move_normally() -> bool:
	return not is_in_launch_state()

func apply_launch_movement(delta: float) -> void:
	if not parent:
		return
	
	if not parent.is_on_floor():
		velocity.y -= gravity * delta
	else:
		if velocity.y < 0:
			velocity.y = 0

func reset_horizontal_velocity() -> void:
	velocity.x = 0
	velocity.z = 0

func apply_impulse(impulse: Vector3) -> void:
	velocity += impulse
