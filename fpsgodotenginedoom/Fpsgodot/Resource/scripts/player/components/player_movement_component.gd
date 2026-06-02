# player_movement_component.gd
extends Node
class_name PlayerMovementComponent

# ========== SEÑALES ==========
signal dash_started
signal dash_ended
signal jump_performed
signal landed
signal crouch_state_changed(is_crouching)
signal sprint_state_changed(is_sprinting)

# ========== EXPORTS - CONFIGURACIÓN DESDE EDITOR ==========
@export_category("Movimiento Base")
@export var base_speed: float = 12.0
@export var sprint_speed_multiplier: float = 1.5
@export var crouch_speed_multiplier: float = 0.6
@export var air_control: float = 0.5
@export var gravity: float = 30.0
@export var jump_velocity: float = 13.0

@export_category("Sistema Step-Up (Quake Style)")
@export var enable_quake_step_up: bool = true
@export var step_up_max_height: float = 0.3
@export var step_up_check_distance: float = 0.5
@export var step_up_speed: float = 8.0
@export var step_up_ray_count: int = 3

@export_category("Sistema de Dash")
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 0.5
@export var dash_speed_multiplier: float = 8.0
@export var dash_stamina_cost: float = 25.0
@export var max_dash_charges: int = 2
@export var dash_recharge_delay: float = 1.0

@export_category("Sistema de Agacharse")
@export var crouch_height: float = 1.0
@export var standing_height: float = 2.0
@export var crouch_transition_speed: float = 10.0

@export_category("Sistema de Escalada (Borderlands Style)")
@export var enable_borderlands_climbing: bool = true
@export var auto_climb_range: float = 1.5
@export var auto_climb_check_height: float = 1.0
@export var auto_climb_min_height: float = 0.3
@export var auto_climb_speed: float = 4.0
@export var auto_climb_duration: float = 0.6

# ========== REFERENCIAS ==========
var player: CharacterBody3D
var head: Node3D
var collision_shape: CollisionShape3D
var camera: Camera3D

# ========== ESTADOS DE MOVIMIENTO ==========
var is_sprinting: bool = false
var is_crouching: bool = false
var was_crouching: bool = false
var is_on_floor_last_frame: bool = true
var was_in_air: bool = false
var can_sprint: bool = true
var current_speed_multiplier: float = 1.0
var speed_bonus_timer: float = 0.0

# ========== SISTEMA DE DASH ==========
var is_dashing: bool = false
var can_dash: bool = true
var dash_timer: float = 0.0
var dash_direction: Vector3 = Vector3.ZERO
var dash_charges: int
var dash_recharge_timer: float = 0.0
var is_dash_recharging: bool = false

# ========== SISTEMA DE STAMINA ==========
var stamina: float = 100.0
var max_stamina: float = 100.0
var stamina_drain_rate: float = 25.0
var stamina_regen_rate: float = 20.0
var is_stamina_depleted: bool = false

# ========== SISTEMA DE ESCALADA ==========
var is_auto_climbing: bool = false
var auto_climb_progress: float = 0.0
var auto_climb_target: Vector3 = Vector3.ZERO
var auto_climb_start: Vector3 = Vector3.ZERO
var wall_front_ray: RayCast3D
var wall_down_ray: RayCast3D

# ========== SISTEMA DE STEP-UP ==========
var step_up_rays: Array = []
var is_step_up_active: bool = false
var step_up_target_y: float = 0.0

# ========== SISTEMA DE SONIDOS ==========
var footstep_cooldown: float = 0.0
var footstep_delay: float = 0.5

# ========== VELOCIDAD Y MOVIMIENTO ==========
var last_velocity: Vector3 = Vector3.ZERO
var input_dir: Vector2 = Vector2.ZERO

# ========== ANIMACIONES DE TRANSICIÓN ==========
var is_starting_to_move: bool = false
var is_stopping: bool = false
var move_start_timer: float = 0.0
var stop_timer: float = 0.0
var move_start_duration: float = 0.3
var stop_duration: float = 0.4

# ========== POSICIÓN ORIGINAL ==========
var head_original_position: Vector3
var camera_original_position: Vector3

# ========== MÉTODOS DE CONFIGURACIÓN ==========
func setup(player_node: CharacterBody3D, head_node: Node3D, camera_node: Camera3D, collision_node: CollisionShape3D):
	player = player_node
	head = head_node
	camera = camera_node
	collision_shape = collision_node
	
	if head:
		head_original_position = head.position
	if camera:
		camera_original_position = camera.position
	
	initialize_step_up_system()
	initialize_climbing_system()
	initialize_dash_system()
	
	if collision_shape and collision_shape.shape is CapsuleShape3D:
		standing_height = collision_shape.shape.height
		crouch_height = standing_height * 0.5
	
	print("✅ PlayerMovementComponent inicializado")

func initialize_step_up_system():
	if not enable_quake_step_up:
		return
	
	print("🔄 Inicializando sistema step-up Quake-style...")
	
	for i in range(step_up_ray_count):
		var ray = RayCast3D.new()
		ray.name = "StepUpRay_%d" % i
		ray.enabled = true
		ray.collision_mask = 1
		ray.exclude_parent = true
		
		var angle = (i * 2.0 * PI) / step_up_ray_count
		var offset = Vector3(cos(angle), 0, sin(angle)) * 0.3
		ray.position = offset
		
		player.add_child(ray)
		step_up_rays.append(ray)
	
	print("✅ Sistema step-up inicializado con %d raycasts" % step_up_rays.size())

func initialize_climbing_system():
	if not enable_borderlands_climbing:
		return
	
	wall_front_ray = RayCast3D.new()
	wall_front_ray.name = "WallFrontRay"
	wall_front_ray.enabled = true
	wall_front_ray.collision_mask = 1
	wall_front_ray.target_position = Vector3(0, 0, -auto_climb_range)
	wall_front_ray.exclude_parent = true
	player.add_child(wall_front_ray)
	
	wall_down_ray = RayCast3D.new()
	wall_down_ray.name = "WallDownRay"
	wall_down_ray.enabled = true
	wall_down_ray.collision_mask = 1
	wall_down_ray.target_position = Vector3(0, -auto_climb_check_height, 0)
	wall_down_ray.exclude_parent = true
	player.add_child(wall_down_ray)
	
	print("✅ Sistema de escalada inicializado")

func initialize_dash_system():
	dash_charges = max_dash_charges
	print("✅ Sistema de dash inicializado con %d cargas" % dash_charges)

# ========== MANEJO DE INPUTS ==========
func handle_input(event: InputEvent) -> bool:
	if is_dashing or is_auto_climbing:
		return false
	
	if event.is_action_pressed("dash") and can_dash:
		start_dash()
		return true
	
	if event.is_action_pressed("crouch"):
		if is_crouching:
			stop_crouch()
		else:
			start_crouch()
		return true
	
	if event.is_action_pressed("sprint"):
		var current_input = Input.get_vector("A", "D", "W", "S")
		if current_input.length() > 0.1 and not is_stamina_depleted:
			start_sprint()
	
	return false

# ========== PROCESAMIENTO PRINCIPAL ==========
func process_movement(delta: float):
	update_timers(delta)
	
	if is_dashing:
		process_dash_movement(delta)
		return
	
	if is_auto_climbing:
		process_auto_climb(delta)
		return
	
	if enable_quake_step_up and player.is_on_floor():
		check_and_apply_step_up()
	
	process_standard_movement(delta)
	
	if enable_borderlands_climbing and not player.is_on_floor():
		check_auto_climb()

func update_timers(delta: float):
	if speed_bonus_timer > 0:
		speed_bonus_timer -= delta
		if speed_bonus_timer <= 0:
			current_speed_multiplier = 1.0
	
	if is_dash_recharging:
		dash_recharge_timer += delta
	
	update_stamina(delta)

func process_standard_movement(delta: float):
	if not player.is_on_floor():
		player.velocity.y -= gravity * delta
		set_air_state(true)
		was_in_air = true
	else:
		player.velocity.y = 0
		set_air_state(false)
		if was_in_air:
			landed.emit()
			play_footstep_sound()
			was_in_air = false
	
	if Input.is_action_just_pressed("ui_accept") and player.is_on_floor() and not is_crouching:
		player.velocity.y = jump_velocity
		set_air_state(true)
		was_in_air = true
		jump_performed.emit()
		play_jump_sound()
	
	input_dir = Input.get_vector("A", "D", "W", "S")
	
	var forward = -head.global_transform.basis.z
	var right = head.global_transform.basis.x
	var direction = (forward * -input_dir.y + right * input_dir.x).normalized()
	
	update_sprint_state(input_dir)
	
	var current_speed = calculate_current_speed()
	
	if direction.length() > 0.1:
		if player.is_on_floor():
			player.velocity.x = direction.x * current_speed
			player.velocity.z = direction.z * current_speed
		else:
			var air_velocity = Vector3(player.velocity.x, 0, player.velocity.z)
			var target_velocity = direction * current_speed
			air_velocity = air_velocity.lerp(target_velocity, air_control * delta * 10.0)
			player.velocity.x = air_velocity.x
			player.velocity.z = air_velocity.z
		
		update_movement_animations(delta, true)
		
		if player.is_on_floor() and footstep_cooldown <= 0:
			play_footstep_sound_by_state()
			footstep_cooldown = footstep_delay
	else:
		player.velocity.x = move_toward(player.velocity.x, 0, current_speed)
		player.velocity.z = move_toward(player.velocity.z, 0, current_speed)
		update_movement_animations(delta, false)
		stop_sprint()
	
	if footstep_cooldown > 0:
		footstep_cooldown -= delta

# ========== SISTEMA DE DASH ==========
func start_dash():
	if not can_dash or is_dashing or dash_charges <= 0:
		return
	
	if stamina < dash_stamina_cost:
		return
	
	stamina = max(stamina - dash_stamina_cost, 0.0)
	dash_charges -= 1
	is_dashing = true
	can_dash = false
	dash_timer = 0.0
	
	if dash_charges < max_dash_charges and not is_dash_recharging:
		start_dash_recharge()
	
	input_dir = Input.get_vector("A", "D", "W", "S")
	var forward = -head.global_transform.basis.z
	var right = head.global_transform.basis.x
	
	if input_dir.length() > 0.1:
		dash_direction = (forward * -input_dir.y + right * input_dir.x).normalized()
	else:
		dash_direction = forward.normalized()
	
	var dash_power = base_speed * dash_speed_multiplier
	player.velocity.x = dash_direction.x * dash_power
	player.velocity.z = dash_direction.z * dash_power
	player.velocity.y = max(player.velocity.y, 0)
	
	dash_started.emit()

func process_dash_movement(delta: float):
	dash_timer += delta
	
	if not player.is_on_floor():
		player.velocity.y -= gravity * delta * 0.3
	else:
		player.velocity.y = max(player.velocity.y, 0)
	
	var dash_speed = base_speed * dash_speed_multiplier
	var horizontal_vel = Vector2(player.velocity.x, player.velocity.z)
	
	if horizontal_vel.length() > 0:
		var dir_2d = horizontal_vel.normalized()
		player.velocity.x = dir_2d.x * dash_speed
		player.velocity.z = dir_2d.y * dash_speed
	
	player.move_and_slide()
	
	if dash_timer >= dash_duration:
		end_dash()

func end_dash():
	is_dashing = false
	dash_timer = 0.0
	
	var momentum = 0.7
	player.velocity.x *= momentum
	player.velocity.z *= momentum
	
	dash_ended.emit()

func start_dash_recharge():
	is_dash_recharging = true
	dash_recharge_timer = 0.0

# ========== SISTEMA DE AGACHARSE ==========
func start_crouch():
	if is_dashing or is_auto_climbing:
		return
	
	is_crouching = true
	crouch_state_changed.emit(true)
	stop_sprint()
	
	if collision_shape and collision_shape.shape is CapsuleShape3D:
		var tween = player.create_tween()
		tween.tween_property(collision_shape.shape, "height", crouch_height, 0.2)
	
	if camera:
		var target_cam_pos = Vector3(0, crouch_height * 0.8, 0)
		var tween = player.create_tween()
		tween.tween_property(camera, "position", target_cam_pos, 0.2)

func stop_crouch():
	if not can_stand_up():
		return
	
	is_crouching = false
	crouch_state_changed.emit(false)
	
	if collision_shape and collision_shape.shape is CapsuleShape3D:
		var tween = player.create_tween()
		tween.tween_property(collision_shape.shape, "height", standing_height, 0.2)
	
	if camera:
		var tween = player.create_tween()
		tween.tween_property(camera, "position", camera_original_position, 0.2)

func can_stand_up() -> bool:
	if not collision_shape:
		return true
	
	var space_state = player.get_world_3d().direct_space_state
	var player_pos = player.global_position
	
	var query = PhysicsRayQueryParameters3D.create(
		player_pos,
		player_pos + Vector3(0, standing_height, 0)
	)
	query.exclude = [player]
	
	var result = space_state.intersect_ray(query)
	return result.is_empty()

# ========== SISTEMA DE SPRINT ==========
func start_sprint():
	if is_crouching or is_stamina_depleted or not player.is_on_floor():
		return
	
	is_sprinting = true
	sprint_state_changed.emit(true)
	footstep_delay = 0.3

func stop_sprint():
	if is_sprinting:
		is_sprinting = false
		sprint_state_changed.emit(false)
		footstep_delay = 0.5

func update_sprint_state(input_dir: Vector2):
	if Input.is_action_pressed("sprint") and player.is_on_floor() and input_dir.y < -0.1:
		if not is_stamina_depleted and not is_crouching:
			start_sprint()
		else:
			stop_sprint()
	else:
		stop_sprint()

# ========== SISTEMA STEP-UP (QUAKE STYLE) ==========
func check_and_apply_step_up():
	if not enable_quake_step_up or is_dashing or is_auto_climbing:
		return
	
	if input_dir.y >= -0.1:
		return
	
	var forward = -head.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()
	
	for ray in step_up_rays:
		if not ray or not ray.is_colliding():
			continue
		
		var collision_point = ray.get_collision_point()
		var step_height = collision_point.y - player.global_position.y
		
		if step_height > 0.05 and step_height <= step_up_max_height:
			if check_space_above_step(collision_point, step_height):
				apply_step_up(collision_point.y, forward)
				break

func check_space_above_step(step_pos: Vector3, step_height: float) -> bool:
	var space_state = player.get_world_3d().direct_space_state
	
	var head_check = PhysicsRayQueryParameters3D.create(
		step_pos + Vector3(0, 0.1, 0),
		step_pos + Vector3(0, standing_height - 0.2, 0)
	)
	head_check.exclude = [player]
	
	var result = space_state.intersect_ray(head_check)
	return result.is_empty()

func apply_step_up(target_y: float, forward: Vector3):
	player.global_position.y = target_y + 0.05
	
	player.velocity.x += forward.x * 2.0
	player.velocity.z += forward.z * 2.0
	
	play_footstep_sound()

# ========== SISTEMA DE ESCALADA (BORDERLANDS) ==========
func check_auto_climb():
	if not enable_borderlands_climbing or is_auto_climbing or is_dashing:
		return
	
	if not wall_front_ray or not wall_down_ray:
		return
	
	wall_front_ray.force_raycast_update()
	wall_down_ray.force_raycast_update()
	
	if (wall_front_ray.is_colliding() and 
		not wall_down_ray.is_colliding() and 
		input_dir.y < -0.3):
		
		var wall_point = wall_front_ray.get_collision_point()
		var climb_height = wall_point.y + auto_climb_min_height
		
		if climb_height - player.global_position.y <= auto_climb_check_height:
			start_auto_climb(climb_height)

func start_auto_climb(target_height: float):
	is_auto_climbing = true
	auto_climb_progress = 0.0
	auto_climb_start = player.global_position
	auto_climb_target = Vector3(
		player.global_position.x,
		target_height,
		player.global_position.z
	)

func process_auto_climb(delta: float):
	auto_climb_progress += delta / auto_climb_duration
	
	if auto_climb_progress >= 1.0:
		player.global_position = auto_climb_target
		is_auto_climbing = false
		player.velocity = Vector3.ZERO
		return
	
	var t = auto_climb_progress
	t = 1.0 - pow(1.0 - t, 3.0)
	
	player.global_position = auto_climb_start.lerp(auto_climb_target, t)
	player.move_and_slide()

# ========== SISTEMA DE STAMINA ==========
func update_stamina(delta: float):
	if is_sprinting and player.is_on_floor() and (abs(player.velocity.x) > 0.1 or abs(player.velocity.z) > 0.1):
		var drain = stamina_drain_rate * delta
		if is_stamina_depleted:
			drain *= 1.5
		stamina = max(stamina - drain, 0.0)
		
		if stamina <= 0.0:
			is_stamina_depleted = true
			stop_sprint()
	else:
		stamina = min(stamina + stamina_regen_rate * delta, max_stamina)
		
		if stamina >= 30.0:
			is_stamina_depleted = false

# ========== SISTEMA DE VELOCIDAD ==========
func calculate_current_speed() -> float:
	var speed = base_speed
	
	if is_dashing:
		return base_speed * dash_speed_multiplier
	
	if is_sprinting and player.is_on_floor():
		speed *= sprint_speed_multiplier
	
	if is_crouching:
		speed *= crouch_speed_multiplier
	
	if speed_bonus_timer > 0:
		speed *= current_speed_multiplier
	
	return speed

func set_temporary_speed_bonus(multiplier: float, duration: float):
	current_speed_multiplier = multiplier
	speed_bonus_timer = duration

# ========== SISTEMA DE ANIMACIONES DE TRANSICIÓN ==========
func update_movement_animations(delta: float, is_moving_now: bool):
	if is_moving_now and player.is_on_floor() and not is_starting_to_move and not is_stopping:
		start_movement_animation()
	
	elif not is_moving_now and player.is_on_floor() and not is_stopping and is_starting_to_move:
		start_stop_animation()
	
	if is_starting_to_move:
		move_start_timer += delta
		if move_start_timer >= move_start_duration:
			is_starting_to_move = false
			move_start_timer = 0.0
	
	if is_stopping:
		stop_timer += delta
		if stop_timer >= stop_duration:
			is_stopping = false
			stop_timer = 0.0

func start_movement_animation():
	is_starting_to_move = true
	move_start_timer = 0.0

func start_stop_animation():
	is_stopping = true
	stop_timer = 0.0

# ========== SISTEMA DE SONIDOS ==========
func play_footstep_sound():
	if AudioManager and AudioManager.has_method("play_sound"):
		AudioManager.play_sound("footstep")

func play_footstep_sound_by_state():
	if not AudioManager or not AudioManager.has_method("play_sound"):
		return
	
	if is_crouching:
		AudioManager.play_sound("crouch_step")
	elif is_sprinting:
		AudioManager.play_sound("sprint_step")
	else:
		AudioManager.play_sound("footstep")

func play_jump_sound():
	if AudioManager and AudioManager.has_method("play_sound"):
		AudioManager.play_sound("jump")

# ========== UTILIDADES ==========
func set_air_state(in_air: bool):
	pass

func is_moving() -> bool:
	return abs(player.velocity.x) > 0.1 or abs(player.velocity.z) > 0.1

func get_movement_state() -> Dictionary:
	return {
		"is_moving": is_moving(),
		"is_sprinting": is_sprinting,
		"is_crouching": is_crouching,
		"is_dashing": is_dashing,
		"is_climbing": is_auto_climbing,
		"is_on_floor": player.is_on_floor(),
		"speed": calculate_current_speed(),
		"input_direction": input_dir,
		"dash_charges": dash_charges,
		"stamina": stamina,
		"stamina_percentage": stamina / max_stamina
	}

# ========== MÉTODOS DE CONFIGURACIÓN EXTERNA ==========
func set_max_stamina(value: float):
	max_stamina = value
	stamina = min(stamina, max_stamina)

func set_stamina(value: float):
	stamina = clamp(value, 0.0, max_stamina)

func add_stamina(amount: float):
	stamina = min(stamina + amount, max_stamina)

func set_speed_multiplier(multiplier: float, duration: float):
	set_temporary_speed_bonus(multiplier, duration)

func reset_speed_multiplier():
	current_speed_multiplier = 1.0
	speed_bonus_timer = 0.0

func add_dash_charge(amount: int = 1):
	dash_charges = min(dash_charges + amount, max_dash_charges)
	if dash_charges > 0:
		can_dash = true
