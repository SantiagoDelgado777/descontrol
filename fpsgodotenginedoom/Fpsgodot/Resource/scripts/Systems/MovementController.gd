extends Node
class_name MovementController

# =============================================================================
# SEÑALES
# =============================================================================
signal movement_state_changed(is_moving: bool)
signal sprint_state_changed(is_sprinting: bool)
signal crouch_state_changed(is_crouching: bool)
signal dash_state_changed(is_dashing: bool)
signal air_state_changed(is_in_air: bool)
signal swimming_state_changed(is_swimming: bool)
signal step_up_performed(height: float)
signal movement_direction_changed(direction: Vector2)
signal stamina_used(amount: float)

# =============================================================================
# REFERENCIAS
# =============================================================================
var headbob_manager: HeadBobManager
var player_node: CharacterBody3D
var head: Node3D
var camera: Camera3D
var collision_shape: CollisionShape3D

# =============================================================================
# CONFIGURACIÓN DE MOVIMIENTO
# =============================================================================
@export var sprint_step_up_enabled: bool = true
@export var sprint_step_up_max_height: float = 2.5
@export var sprint_step_up_boost: float = 1.5
@export var base_speed: float = 6.0
@export var current_speed_multiplier: float = 1.0
@export var sprint_speed_multiplier: float = 1.5
@export var crouch_speed_multiplier: float = 0.6
@export var air_control: float = 0.5
@export var GRAVITY: float = 30.0
@export var JUMP_VELOCITY: float = 13.0

# =============================================================================
# SISTEMA DE VUELO (MODO DIOS)
# =============================================================================
var is_flying: bool = false
var flight_speed: float = 12.0
var flight_vertical_speed: float = 8.0
var flight_acceleration: float = 10.0
var GRAVITY_SAVED: float = 30.0

# =============================================================================
# ESTADOS DE MOVIMIENTO
# =============================================================================
var is_sprinting: bool = false
var is_moving: bool = false
var is_in_air: bool = false
var was_in_air: bool = false
@export var backward_speed_multiplier: float = 0.8

# =============================================================================
# SISTEMA DE STAMINA
# =============================================================================
@export var sprint_stamina_cost_per_second: float = 15.0
@export var jump_stamina_cost: float = 15.0
@export var dash_stamina_cost: float = 25.0
@export var roll_stamina_cost: float = 30.0
@export var swim_stamina_cost_per_second: float = 10.0
@export var min_stamina_for_sprint: float = 10.0

var stamina_regen_blocked: bool = false
var stamina_block_timer: float = 0.0
@export var stamina_block_duration: float = 1.0

# =============================================================================
# SONIDOS DE PASOS
# =============================================================================
@export var footstep_delay: float = 0.5
var footstep_cooldown: float = 0.0

# =============================================================================
# SISTEMA DE AGACHARSE
# =============================================================================
var is_crouching: bool = false
var was_crouching: bool = false
@export var crouch_transition_speed: float = 8.0
@export var crouch_height_ratio: float = 0.5

var crouch_target_height: float = 1.0
var standing_height: float = 2.0
var original_camera_y: float = 0.0
var target_camera_y: float = 0.0

# =============================================================================
# SISTEMA DE DASH/ESQUIVA
# =============================================================================
var can_dash: bool = true
var is_dashing: bool = false
var dash_timer: float = 0.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 1.0
@export var dash_speed_multiplier: float = 5.0
var dash_direction: Vector3 = Vector3.ZERO

@export var dash_duration_doom: float = 0.1
@export var dash_speed_multiplier_doom: float = 8.0
@export var dash_cooldown_doom: float = 0.5

var dash_count: int = 0
@export var max_dash_charges: int = 2
var dash_recharge_timer: float = 0.0
@export var dash_recharge_delay: float = 1.0

# =============================================================================
# SISTEMA DE STEP UP (SUBIR OBSTÁCULOS)
# =============================================================================
@export var enable_quake_step_up: bool = true
@export var step_up_max_height: float = 1.2
@export var step_up_check_distance: float = 1.2
@export var step_up_speed: float = 8.0
@export var step_up_ray_count: int = 2
@export var step_debug_visualization: bool = false

var is_step_up_active: bool = false
var step_up_target_y: float = 0.0
var step_up_rays: Array[RayCast3D] = []

# =============================================================================
# SISTEMA DE NATACIÓN
# =============================================================================
@export var enable_swimming: bool = true
@export var water_gravity: float = 5.0
@export var swim_speed_multiplier: float = 0.8
@export var swim_vertical_speed: float = 8.0
@export var swim_buoyancy: float = 0.3
@export var water_drag: float = 0.95
@export var water_down_speed_multiplier: float = 1.5

var movement_paused: bool = false
var is_swimming: bool = false
var was_swimming: bool = false
var water_surface_y: float = 0.0
var current_water: Node = null
var water_groups: Array[String] = ["water", "liquid", "func_illusionary"]

# =============================================================================
# SISTEMA DE ESCALADA (BORDERLANDS)
# =============================================================================
@export var enable_borderlands_climbing: bool = true
@export var auto_climb_range: float = 1.5
@export var auto_climb_check_height: float = 1.0
@export var auto_climb_min_height: float = 0.3
@export var auto_climb_speed: float = 4.0

var is_climbing: bool = false
var climb_target: Vector3 = Vector3.ZERO
var climb_progress: float = 0.0
var climb_duration: float = 0.6

# =============================================================================
# ANIMACIONES DE MOVIMIENTO
# =============================================================================
var is_starting_to_move: bool = false
var is_stopping: bool = false
var move_start_timer: float = 0.0
var stop_timer: float = 0.0
var last_velocity: Vector3 = Vector3.ZERO
@export var move_start_duration: float = 0.3
@export var stop_duration: float = 0.4

# =============================================================================
# BONUS DE VELOCIDAD
# =============================================================================
var speed_bonus_timer: float = 0.0
var combo_speed_multiplier: float = 1.0
var _is_initialized: bool = false

# =============================================================================
# MÉTODOS AUXILIARES
# =============================================================================

func get_headbob_manager() -> HeadBobManager:
	if not headbob_manager and player_node:
		if player_node.has_node("HeadBobManager"):
			headbob_manager = player_node.get_node("HeadBobManager") as HeadBobManager
	return headbob_manager

func _input(event: InputEvent) -> void:
	if movement_paused or not _is_initialized:
		return
	
	if event.is_action_pressed("dash"):
		var dash_dir: Vector3 = get_dash_direction_from_input()
		await perform_dash_with_effects(dash_dir)
	
	if event.is_action_pressed("ui_accept"):
		await perform_jump_with_effects()

# =============================================================================
# DASH CON EFECTOS
# =============================================================================

func perform_dash_with_effects(direction: Vector3) -> bool:
	if not can_dash or is_dashing:
		return false
	
	var hb: HeadBobManager = get_headbob_manager()
	if not hb:
		return try_dash()
	
	var cost: float = dash_stamina_cost
	if PlayerState.stamina < cost:
		SubtitleManager.display("¡Sin stamina para esquivar!", 1.0)
		return false
	
	PlayerState.drain_stamina(cost)
	stamina_used.emit(cost)
	block_stamina_regen(0.5)
	
	hb.start_dash_anticipation()
	await get_tree().create_timer(0.08).timeout
	
	hb.start_dash_impulse(direction)
	
	is_dashing = true
	dash_state_changed.emit(true)
	
	var dash_power: float = get_current_speed() * dash_speed_multiplier_doom
	player_node.velocity.x = direction.x * dash_power
	player_node.velocity.z = direction.z * dash_power
	
	AudioManager.play_sound("dash")
	
	await get_tree().create_timer(dash_duration_doom).timeout
	
	hb.start_dash_brake()
	
	is_dashing = false
	dash_state_changed.emit(false)
	
	await get_tree().create_timer(dash_cooldown_doom).timeout
	can_dash = true
	
	return true

func perform_jump_with_effects() -> bool:
	if not player_node.is_on_floor() or is_crouching or is_dashing or is_swimming:
		return false
	
	var hb: HeadBobManager = get_headbob_manager()
	if not hb:
		if PlayerState.stamina < jump_stamina_cost:
			SubtitleManager.display("¡Sin stamina para saltar!", 1.0)
			return false
		
		PlayerState.drain_stamina(jump_stamina_cost)
		stamina_used.emit(jump_stamina_cost)
		block_stamina_regen(0.3)
		player_node.velocity.y = JUMP_VELOCITY
		AudioManager.play_sound("jump")
		return true
	
	if PlayerState.stamina < jump_stamina_cost:
		SubtitleManager.display("¡Sin stamina para saltar!", 1.0)
		return false
	
	PlayerState.drain_stamina(jump_stamina_cost)
	stamina_used.emit(jump_stamina_cost)
	block_stamina_regen(0.3)
	
	hb.start_jump_anticipation()
	await get_tree().create_timer(0.12).timeout
	
	player_node.velocity.y = JUMP_VELOCITY
	
	hb.start_jump_impulse()
	
	AudioManager.play_sound("jump")
	set_air_state(true)
	was_in_air = true
	
	return true

func get_dash_direction_from_input() -> Vector3:
	var input_dir: Vector2 = Input.get_vector("A", "D", "W", "S")
	var forward: Vector3 = -head.global_transform.basis.z
	var right: Vector3 = head.global_transform.basis.x
	
	if input_dir.length() > 0.1:
		return (forward * -input_dir.y + right * input_dir.x).normalized()
	else:
		return forward.normalized()

# =============================================================================
# INICIALIZACIÓN
# =============================================================================

func initialize(player: CharacterBody3D) -> void:
	player_node = player
	
	if player.has_node("Head"):
		head = player.get_node("Head")
	
	if player.has_node("Head/Camera3D"):
		camera = player.get_node("Head/Camera3D") as Camera3D
	
	if player.has_node("CollisionShape3D"):
		collision_shape = player.get_node("CollisionShape3D") as CollisionShape3D
		if collision_shape and collision_shape.shape:
			if collision_shape.shape is CapsuleShape3D:
				standing_height = collision_shape.shape.height
				crouch_target_height = standing_height * crouch_height_ratio
				
				if camera:
					original_camera_y = camera.position.y
					target_camera_y = original_camera_y
	
	initialize_step_up_rays()
	GRAVITY_SAVED = GRAVITY
	
	force_standing_state()
	
	_is_initialized = true

func force_standing_state() -> void:
	if not collision_shape or not collision_shape.shape:
		return
	
	if not collision_shape.shape is CapsuleShape3D:
		return
	
	is_crouching = false
	was_crouching = false
	crouch_target_height = standing_height
	
	var capsule: CapsuleShape3D = collision_shape.shape as CapsuleShape3D
	capsule.height = standing_height
	
	if camera:
		camera.position.y = original_camera_y
	
	PlayerState.is_crouching = false
	
	print("✅ MovementController: Estado forzado a PIE (altura: ", standing_height, ")")

func initialize_step_up_rays() -> void:
	if not enable_quake_step_up:
		return
	
	step_up_rays.clear()
	
	for i in range(step_up_ray_count):
		var ray: RayCast3D = RayCast3D.new()
		ray.name = "StepUpRay_" + str(i)
		ray.enabled = true
		ray.collision_mask = 1
		ray.exclude_parent = true
		
		var angle: float = (float(i) / max(step_up_ray_count - 1, 1) - 0.5) * 0.5
		var direction: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, angle)
		ray.target_position = direction * step_up_check_distance
		
		player_node.add_child(ray)
		step_up_rays.append(ray)

# =============================================================================
# PROCESAMIENTO PRINCIPAL DE MOVIMIENTO
# =============================================================================

func process_movement(delta: float) -> void:
	if not _is_initialized or not player_node:
		return
	
	if movement_paused:
		if not player_node.is_on_floor():
			player_node.velocity.y -= GRAVITY * delta
		else:
			player_node.velocity.y = 0
		
		player_node.velocity.x = move_toward(player_node.velocity.x, 0.0, base_speed * 2)
		player_node.velocity.z = move_toward(player_node.velocity.z, 0.0, base_speed * 2)
		
		player_node.move_and_slide()
		return
	
	# ===== VUELO =====
	if is_flying:
		_process_flying_movement(delta)
		return
	
	if stamina_block_timer > 0:
		stamina_block_timer -= delta
		if stamina_block_timer <= 0.0:
			stamina_regen_blocked = false
	
	process_crouch_transition(delta)
	
	if is_dashing:
		_process_dash_movement(delta)
		return
	
	check_water_collision()
	
	if is_swimming:
		_handle_swimming_movement(delta)
		if is_swimming and (abs(player_node.velocity.x) > 0.1 or abs(player_node.velocity.z) > 0.1 or abs(player_node.velocity.y) > 0.1):
			var swim_cost: float = swim_stamina_cost_per_second * delta
			PlayerState.drain_stamina(swim_cost)
			stamina_used.emit(swim_cost)
		return
	
	_process_gravity_and_jump(delta)
	_process_horizontal_movement(delta)
	
	if enable_quake_step_up and player_node.is_on_floor() and not is_dashing and not is_swimming:
		try_step_up()
	
	_process_cooldowns(delta)
	_process_movement_animations(delta)
	_update_movement_states()

func _process_flying_movement(delta: float) -> void:
	if not player_node:
		return
	
	var input_dir: Vector2 = Input.get_vector("A", "D", "W", "S")
	
	if head and is_instance_valid(head):
		var camera_y_rotation: float = head.global_transform.basis.get_euler().y
		var forward: Vector3 = Vector3(-sin(camera_y_rotation), 0.0, -cos(camera_y_rotation))
		var right: Vector3 = Vector3(cos(camera_y_rotation), 0.0, -sin(camera_y_rotation))
		
		var direction: Vector3 = (forward * -input_dir.y + right * input_dir.x)
		if direction.length() > 0.0:
			direction = direction.normalized()
		
		var target_velocity: Vector3 = direction * flight_speed
		player_node.velocity.x = move_toward(player_node.velocity.x, target_velocity.x, flight_acceleration * delta)
		player_node.velocity.z = move_toward(player_node.velocity.z, target_velocity.z, flight_acceleration * delta)
		
		var vertical_input: float = 0.0
		if Input.is_action_pressed("ui_accept"):
			vertical_input = 1.0
		elif Input.is_action_pressed("crouch"):
			vertical_input = -1.0
		
		player_node.velocity.y = move_toward(player_node.velocity.y, vertical_input * flight_vertical_speed, flight_acceleration * delta)
		
		set_movement_state(input_dir.length() > 0.1 or abs(vertical_input) > 0.1)
		
		player_node.move_and_slide()

func _process_gravity_and_jump(delta: float) -> void:
	if not player_node.is_on_floor():
		player_node.velocity.y -= GRAVITY * delta
		set_air_state(true)
		was_in_air = true
	else:
		if player_node.velocity.y < 0.0:
			player_node.velocity.y = 0.0
		set_air_state(false)
		
		if was_in_air:
			AudioManager.play_sound("land")
			was_in_air = false

func _process_horizontal_movement(delta: float) -> void:
	var input_dir: Vector2 = Input.get_vector("A", "D", "W", "S")
	
	if input_dir.length() > 0.1:
		movement_direction_changed.emit(input_dir)
	
	if Input.is_action_pressed("sprint") and not is_crouching:
		if can_sprint():
			start_sprint()
			if is_sprinting and player_node.is_on_floor():
				var sprint_cost: float = sprint_stamina_cost_per_second * delta
				PlayerState.drain_stamina(sprint_cost)
				stamina_used.emit(sprint_cost)
				
				if PlayerState.stamina <= 0.0:
					stop_sprint()
					SubtitleManager.display("¡Sin stamina para correr!", 1.0)
		else:
			stop_sprint()
	else:
		stop_sprint()
	
	if head and is_instance_valid(head):
		var camera_y_rotation: float = head.global_transform.basis.get_euler().y
		var forward: Vector3 = Vector3(-sin(camera_y_rotation), 0.0, -cos(camera_y_rotation))
		var right: Vector3 = Vector3(cos(camera_y_rotation), 0.0, -sin(camera_y_rotation))
		
		var direction: Vector3 = (forward * -input_dir.y + right * input_dir.x)
		if direction.length() > 0.0:
			direction = direction.normalized()
		
		var current_speed: float = get_current_speed()
		var current_y: float = player_node.velocity.y
		
		if direction.length() > 0.1:
			player_node.velocity.x = direction.x * current_speed
			player_node.velocity.z = direction.z * current_speed
		else:
			player_node.velocity.x = move_toward(player_node.velocity.x, 0.0, current_speed)
			player_node.velocity.z = move_toward(player_node.velocity.z, 0.0, current_speed)
		
		player_node.velocity.y = current_y
		
		if player_node.is_on_floor():
			if direction.length() > 0.1:
				set_movement_state(true)
				_process_footsteps(delta)
			else:
				set_movement_state(false)
				stop_sprint()

func _process_dash_movement(delta: float) -> void:
	if not is_dashing:
		return
	
	if not player_node.is_on_floor():
		player_node.velocity.y -= GRAVITY * delta * 0.3
	else:
		player_node.velocity.y = max(player_node.velocity.y, -0.1)
	
	var target_speed: float = get_current_speed() * dash_speed_multiplier_doom
	var current_horizontal: Vector2 = Vector2(player_node.velocity.x, player_node.velocity.z)
	
	if current_horizontal.length() > 0.0:
		var dir_2d: Vector2 = current_horizontal.normalized()
		player_node.velocity.x = dir_2d.x * target_speed
		player_node.velocity.z = dir_2d.y * target_speed
	
	player_node.move_and_slide()

func _process_footsteps(delta: float) -> void:
	if footstep_cooldown <= 0.0:
		if is_crouching:
			AudioManager.play_sound("crouch_step")
		elif is_sprinting:
			AudioManager.play_sound("sprint_step")
		else:
			AudioManager.play_sound("footstep")
		
		footstep_cooldown = footstep_delay
	
	if footstep_cooldown > 0.0:
		footstep_cooldown -= delta

func _process_cooldowns(delta: float) -> void:
	_process_dash_cooldown(delta)
	_process_speed_bonus_timer(delta)

func _process_dash_cooldown(delta: float) -> void:
	if not can_dash and not is_dashing:
		dash_timer += delta
		if dash_timer >= dash_cooldown:
			can_dash = true
			dash_timer = 0.0

func _process_speed_bonus_timer(delta: float) -> void:
	if speed_bonus_timer > 0.0:
		speed_bonus_timer -= delta
		if speed_bonus_timer <= 0.0:
			combo_speed_multiplier = 1.0
			speed_bonus_timer = 0.0

func _process_movement_animations(delta: float) -> void:
	var current_velocity: Vector3 = Vector3(player_node.velocity.x, 0.0, player_node.velocity.z)
	var is_moving_now: bool = current_velocity.length() > 0.5 and player_node.is_on_floor()
	
	if is_moving_now and not is_moving and not is_starting_to_move:
		start_movement_animation()
	elif not is_moving_now and is_moving and not is_stopping:
		start_stop_animation()
	
	if is_starting_to_move:
		move_start_timer += delta
		if move_start_timer >= move_start_duration:
			is_starting_to_move = false
			move_start_timer = 0.0
			set_movement_state(true)
	
	if is_stopping:
		stop_timer += delta
		if stop_timer >= stop_duration:
			is_stopping = false
			stop_timer = 0.0
			set_movement_state(false)
	
	last_velocity = current_velocity

func _update_movement_states() -> void:
	PlayerState.is_on_floor = player_node.is_on_floor()
	PlayerState.is_sprinting = is_sprinting
	PlayerState.is_crouching = is_crouching
	PlayerState.is_dashing = is_dashing
	PlayerState.is_swimming = is_swimming

# =============================================================================
# AGACHARSE
# =============================================================================

func handle_crouch_input() -> void:
	if is_swimming:
		return
	
	if Input.is_action_just_pressed("crouch"):
		if not is_crouching:
			start_crouch()
		else:
			if can_stand_up():
				stop_crouch()
	elif Input.is_action_pressed("crouch") and not is_crouching:
		start_crouch()
	elif not Input.is_action_pressed("crouch") and is_crouching:
		if can_stand_up():
			stop_crouch()

func start_crouch() -> void:
	if is_dashing or is_swimming:
		return
	
	was_crouching = is_crouching
	is_crouching = true
	crouch_target_height = standing_height * crouch_height_ratio
	
	if camera and original_camera_y > 0.0:
		var height_reduction: float = standing_height - crouch_target_height
		target_camera_y = original_camera_y - (height_reduction * 0.5)
	
	AudioManager.play_sound("crouch_down")
	crouch_state_changed.emit(true)
	PlayerState.is_crouching = true

func stop_crouch() -> void:
	was_crouching = is_crouching
	is_crouching = false
	crouch_target_height = standing_height
	
	if camera:
		target_camera_y = original_camera_y
	
	AudioManager.play_sound("crouch_up")
	crouch_state_changed.emit(false)
	PlayerState.is_crouching = false

func can_stand_up() -> bool:
	if not collision_shape or not collision_shape.shape or not player_node:
		return true
	
	if not is_crouching:
		return true
	
	var space_state: PhysicsDirectSpaceState3D = player_node.get_world_3d().direct_space_state
	var player_pos: Vector3 = player_node.global_position
	var current_height: float = collision_shape.shape.height
	var height_needed: float = standing_height - current_height
	
	if height_needed < 0.1:
		return true
	
	var start_pos: Vector3 = player_pos + Vector3(0.0, current_height - 0.2, 0.0)
	var end_pos: Vector3 = player_pos + Vector3(0.0, standing_height, 0.0)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start_pos, end_pos)
	query.exclude = [player_node]
	query.collision_mask = 1
	var result: Dictionary = space_state.intersect_ray(query)
	
	return result.is_empty()

func process_crouch_transition(delta: float) -> void:
	if not collision_shape or not collision_shape.shape:
		return
	
	if not collision_shape.shape is CapsuleShape3D:
		return
	
	var capsule: CapsuleShape3D = collision_shape.shape as CapsuleShape3D
	var current_height: float = capsule.height
	var new_height: float = lerp(current_height, crouch_target_height, delta * crouch_transition_speed)
	capsule.height = new_height
	
	if camera:
		var current_camera_y: float = camera.position.y
		var new_camera_y: float = lerp(current_camera_y, target_camera_y, delta * crouch_transition_speed)
		camera.position.y = new_camera_y
	
	if abs(new_height - crouch_target_height) < 0.01:
		capsule.height = crouch_target_height
		if camera:
			camera.position.y = target_camera_y

# =============================================================================
# SPRINT
# =============================================================================

func start_sprint() -> void:
	if can_sprint() and player_node.is_on_floor() and is_moving:
		is_sprinting = true
		sprint_state_changed.emit(true)
		PlayerState.is_sprinting = true

func stop_sprint() -> void:
	if is_sprinting:
		is_sprinting = false
		sprint_state_changed.emit(false)
		PlayerState.is_sprinting = false

func can_sprint() -> bool:
	if is_crouching or not player_node.is_on_floor() or not is_moving or is_dashing:
		return false
	return PlayerState.stamina > min_stamina_for_sprint and not PlayerState.is_stamina_depleted

# =============================================================================
# STAMINA
# =============================================================================

func block_stamina_regen(duration: float) -> void:
	stamina_regen_blocked = true
	stamina_block_timer = duration
	if PlayerState:
		PlayerState.stamina_regen_timer = duration

# =============================================================================
# DASH/ESQUIVA
# =============================================================================

func try_dash() -> bool:
	if not can_dash or is_dashing:
		return false
	
	var dash_type: String = "dash"
	var input_dir: Vector2 = Input.get_vector("A", "D", "W", "S")
	if input_dir.length() > 0.1:
		dash_type = "roll"
	
	var cost: float = dash_stamina_cost if dash_type == "dash" else roll_stamina_cost
	
	if PlayerState.stamina < cost:
		SubtitleManager.display("¡Sin stamina para esquivar!", 1.0)
		return false
	
	PlayerState.drain_stamina(cost)
	stamina_used.emit(cost)
	block_stamina_regen(0.5)
	
	if dash_type == "dash":
		start_doom_dash()
	else:
		start_doom_roll()
	
	return true

func start_doom_dash() -> void:
	is_dashing = true
	dash_timer = 0.0
	can_dash = false
	
	var input_dir: Vector2 = Input.get_vector("A", "D", "W", "S")
	var forward: Vector3 = -head.global_transform.basis.z
	var right: Vector3 = head.global_transform.basis.x
	
	if input_dir.length() > 0.1:
		dash_direction = (forward * -input_dir.y + right * input_dir.x).normalized()
	else:
		dash_direction = forward.normalized()
	
	var dash_power: float = get_current_speed() * dash_speed_multiplier_doom
	var current_y: float = player_node.velocity.y
	
	player_node.velocity.x = dash_direction.x * dash_power
	player_node.velocity.z = dash_direction.z * dash_power
	player_node.velocity.y = current_y
	
	AudioManager.play_sound("dash")
	dash_state_changed.emit(true)
	
	player_node.get_tree().create_timer(dash_duration_doom).timeout.connect(
		_end_doom_dash,
		CONNECT_ONE_SHOT
	)

func start_doom_roll() -> void:
	is_dashing = true
	dash_timer = 0.0
	can_dash = false
	
	var input_dir: Vector2 = Input.get_vector("A", "D", "W", "S")
	var forward: Vector3 = -head.global_transform.basis.z
	var right: Vector3 = head.global_transform.basis.x
	
	if input_dir.length() > 0.1:
		dash_direction = (forward * -input_dir.y + right * input_dir.x).normalized()
	else:
		dash_direction = forward.normalized()
	
	var roll_power: float = get_current_speed() * dash_speed_multiplier_doom * 0.8
	var current_y: float = player_node.velocity.y
	
	player_node.velocity.x = dash_direction.x * roll_power
	player_node.velocity.z = dash_direction.z * roll_power
	player_node.velocity.y = current_y
	
	AudioManager.play_sound("roll")
	dash_state_changed.emit(true)
	
	player_node.get_tree().create_timer(dash_duration_doom * 1.5).timeout.connect(
		_end_doom_dash,
		CONNECT_ONE_SHOT
	)

func _end_doom_dash() -> void:
	is_dashing = false
	dash_state_changed.emit(false)
	
	player_node.get_tree().create_timer(dash_cooldown_doom).timeout.connect(
		func(): can_dash = true,
		CONNECT_ONE_SHOT
	)

# =============================================================================
# NATACIÓN
# =============================================================================

func check_water_collision() -> void:
	if not enable_swimming:
		if is_swimming:
			exit_water()
		return

	var space_state: PhysicsDirectSpaceState3D = player_node.get_world_3d().direct_space_state
	var in_water: bool = false
	var water_found: Node = null
	var detected_surface_y: float = 0.0

	var foot_pos: Vector3 = player_node.global_position + Vector3(0.0, 0.2, 0.0)
	var foot_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(foot_pos, foot_pos + Vector3(0.0, 0.5, 0.0))
	foot_query.collide_with_areas = true
	foot_query.collision_mask = 2
	foot_query.exclude = [player_node]

	var foot_result: Dictionary = space_state.intersect_ray(foot_query)
	
	if not foot_result.is_empty():
		var collider: Node = foot_result.collider
		if collider and collider.is_in_group("water"):
			in_water = true
			water_found = collider
			detected_surface_y = get_water_surface(collider)

	if in_water != is_swimming:
		if in_water:
			water_surface_y = detected_surface_y
			enter_water(water_found)
		else:
			exit_water()

func get_water_surface(water_body: Node) -> float:
	if water_body and water_body.has_method("get_surface_height"):
		return water_body.get_surface_height()
	
	if water_body is Area3D:
		for child in water_body.get_children():
			if child is CollisionShape3D and child.shape is BoxShape3D:
				var box: BoxShape3D = child.shape as BoxShape3D
				return water_body.global_position.y + box.size.y / 2
	
	return water_body.global_position.y + 1.0

func enter_water(water_body: Node) -> void:
	current_water = water_body
	GRAVITY_SAVED = GRAVITY
	GRAVITY = water_gravity
	
	if abs(player_node.velocity.y) > 5.0:
		player_node.velocity.y = 0.0
	
	can_dash = false
	is_swimming = true
	
	if water_body and water_body.has_method("get_surface_height"):
		water_surface_y = water_body.get_surface_height()
	
	AudioManager.play_sound("water_enter")
	swimming_state_changed.emit(true)

func exit_water() -> void:
	current_water = null
	GRAVITY = GRAVITY_SAVED
	
	if player_node.velocity.y > 2.0:
		player_node.velocity.y += 3.0
	
	player_node.get_tree().create_timer(0.5).timeout.connect(
		func(): can_dash = true,
		CONNECT_ONE_SHOT
	)
	
	is_swimming = false
	AudioManager.play_sound("water_exit")
	swimming_state_changed.emit(false)

func _handle_swimming_movement(delta: float) -> void:
	if not player_node or not head or not is_instance_valid(head):
		return
	
	var is_moving_vertically: bool = false
	var is_moving_horizontally: bool = false
	
	var jump_pressed: bool = Input.is_action_pressed("ui_accept")
	var crouch_pressed: bool = Input.is_action_pressed("crouch")
	var kick_pressed: bool = Input.is_action_pressed("melee_kick")
	
	if jump_pressed:
		player_node.velocity.y = swim_vertical_speed
		is_moving_vertically = true
	elif crouch_pressed:
		player_node.velocity.y = -swim_vertical_speed
		is_moving_vertically = true
	elif kick_pressed:
		player_node.velocity.y = -swim_vertical_speed * 1.5
		is_moving_vertically = true
	else:
		if player_node.global_position.y < water_surface_y - 0.5:
			player_node.velocity.y = swim_buoyancy
		else:
			player_node.velocity.y = 0.0
	
	var input_dir: Vector2 = Input.get_vector("A", "D", "W", "S")
	
	if input_dir.length() > 0.1:
		var forward: Vector3 = -head.global_transform.basis.z
		var right: Vector3 = head.global_transform.basis.x
		var direction: Vector3 = (forward * -input_dir.y + right * input_dir.x).normalized()
		var swim_speed: float = base_speed * swim_speed_multiplier
		player_node.velocity.x = direction.x * swim_speed
		player_node.velocity.z = direction.z * swim_speed
		is_moving_horizontally = true
	else:
		player_node.velocity.x *= water_drag
		player_node.velocity.z *= water_drag
	
	if player_node.global_position.y > water_surface_y - 0.3:
		player_node.velocity.y = min(player_node.velocity.y, 2.0)
		if player_node.global_position.y > water_surface_y:
			player_node.global_position.y = water_surface_y
			player_node.velocity.y = 0.0
	
	var ground_y: float = get_ground_height()
	if player_node.global_position.y < ground_y + 0.8:
		player_node.global_position.y = ground_y + 0.8
		player_node.velocity.y = 0.0
	
	if is_swimming and (is_moving_horizontally or is_moving_vertically):
		var swim_cost: float = swim_stamina_cost_per_second * delta
		PlayerState.drain_stamina(swim_cost)
		stamina_used.emit(swim_cost)

func get_ground_height() -> float:
	if not player_node:
		return -1000.0
	
	var space_state: PhysicsDirectSpaceState3D = player_node.get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		player_node.global_position,
		player_node.global_position + Vector3(0.0, -10.0, 0.0)
	)
	query.exclude = [player_node]
	query.collision_mask = 1
	var result: Dictionary = space_state.intersect_ray(query)
	
	if not result.is_empty():
		return result.position.y
	else:
		return -1000.0

# =============================================================================
# STEP UP (SUBIR OBSTÁCULOS)
# =============================================================================

func try_step_up() -> bool:
	if not enable_quake_step_up or is_dashing or is_swimming:
		return false
	
	if not player_node.is_on_floor():
		return false
	
	var input_dir: Vector2 = Input.get_vector("A", "D", "W", "S")
	if input_dir.y == 0 and input_dir.x == 0:
		return false
	
	var forward: Vector3 = -head.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	
	var move_dir: Vector3 = forward
	if input_dir.x != 0 or input_dir.y != 0:
		var camera_y_rotation: float = head.global_transform.basis.get_euler().y
		var move_forward: Vector3 = Vector3(-sin(camera_y_rotation), 0.0, -cos(camera_y_rotation))
		var move_right: Vector3 = Vector3(cos(camera_y_rotation), 0.0, -sin(camera_y_rotation))
		move_dir = (move_forward * -input_dir.y + move_right * input_dir.x).normalized()
	
	var space_state: PhysicsDirectSpaceState3D = player_node.get_world_3d().direct_space_state
	
	var front_check_pos: Vector3 = player_node.global_position + move_dir * 0.6
	front_check_pos.y = player_node.global_position.y + 0.5
	
	var front_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		player_node.global_position + Vector3(0.0, 0.5, 0.0),
		front_check_pos
	)
	front_query.exclude = [player_node]
	front_query.collision_mask = 1
	var front_hit: Dictionary = space_state.intersect_ray(front_query)
	
	if front_hit.is_empty():
		return false
	
	var down_check_pos: Vector3 = front_hit.position
	down_check_pos.y = front_hit.position.y + 0.1
	
	var down_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		down_check_pos,
		down_check_pos + Vector3(0.0, -1.5, 0.0)
	)
	down_query.exclude = [player_node]
	down_query.collision_mask = 1
	var down_hit: Dictionary = space_state.intersect_ray(down_query)
	
	if down_hit.is_empty():
		return false
	
	var step_height: float = down_hit.position.y - player_node.global_position.y
	
	var max_allowed_height: float = step_up_max_height
	if sprint_step_up_enabled and is_sprinting:
		max_allowed_height = sprint_step_up_max_height
	
	if step_height < 0.15 or step_height > max_allowed_height:
		return false
	
	var ceiling_check_start: Vector3 = down_hit.position + Vector3(0.0, 0.2, 0.0)
	var ceiling_check_end: Vector3 = down_hit.position + Vector3(0.0, standing_height + 0.1, 0.0)
	
	var ceiling_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ceiling_check_start, ceiling_check_end)
	ceiling_query.exclude = [player_node]
	ceiling_query.collision_mask = 1
	var ceiling_hit: Dictionary = space_state.intersect_ray(ceiling_query)
	
	if not ceiling_hit.is_empty():
		return false
	
	var safe_y: float = down_hit.position.y + 0.05
	
	player_node.global_position.y = safe_y
	
	var push_forward: Vector3 = move_dir * 0.3
	player_node.global_position += push_forward
	
	var step_speed: float = step_up_speed
	if sprint_step_up_enabled and is_sprinting:
		step_speed = step_up_speed * sprint_step_up_boost
	
	player_node.velocity.x = move_dir.x * step_speed
	player_node.velocity.z = move_dir.z * step_speed
	
	if sprint_step_up_enabled and is_sprinting and step_height > step_up_max_height:
		player_node.velocity.y = 3.0
	
	step_up_performed.emit(step_height)
	
	return true

# =============================================================================
# ANIMACIONES DE MOVIMIENTO
# =============================================================================

func start_movement_animation() -> void:
	is_starting_to_move = true
	move_start_timer = 0.0

func start_stop_animation() -> void:
	is_stopping = true
	stop_timer = 0.0

# =============================================================================
# GETTERS Y SETTERS
# =============================================================================

func get_current_speed() -> float:
	var final_speed: float = base_speed * current_speed_multiplier
	
	if is_swimming:
		final_speed *= swim_speed_multiplier
	else:
		if is_sprinting and not is_crouching:
			final_speed *= sprint_speed_multiplier
		elif is_crouching:
			final_speed *= crouch_speed_multiplier
	
	if speed_bonus_timer > 0.0:
		final_speed *= combo_speed_multiplier
	
	var input_dir: Vector2 = Input.get_vector("A", "D", "W", "S")
	if input_dir.y > 0.1:
		final_speed *= backward_speed_multiplier
	
	return final_speed

func set_speed_bonus(multiplier: float, duration: float) -> void:
	combo_speed_multiplier = multiplier
	speed_bonus_timer = duration

func set_air_state(in_air: bool) -> void:
	if is_in_air != in_air:
		is_in_air = in_air
		air_state_changed.emit(in_air)

func set_movement_state(moving: bool) -> void:
	if is_moving != moving:
		is_moving = moving
		movement_state_changed.emit(moving)

func is_on_floor() -> bool:
	return player_node.is_on_floor()

func get_velocity() -> Vector3:
	return player_node.velocity

func is_movement_blocked() -> bool:
	return is_dashing or is_swimming

func set_flying(enabled: bool) -> void:
	is_flying = enabled
	if is_flying:
		GRAVITY = 0.0
		player_node.velocity.y = 0.0
	else:
		GRAVITY = GRAVITY_SAVED

# =============================================================================
# RESTAURACIÓN Y DEBUG
# =============================================================================

func restore_after_load() -> void:
	if not _is_initialized:
		var player: Node = get_tree().get_first_node_in_group("Player")
		if player and player is CharacterBody3D:
			initialize(player as CharacterBody3D)
	
	if not player_node:
		return
	
	is_sprinting = false
	is_moving = false
	is_dashing = false
	
	base_speed = 6.0
	GRAVITY = GRAVITY_SAVED
	can_dash = true
	stamina_regen_blocked = false
	stamina_block_timer = 0.0
	
	if PlayerState.is_crouching:
		is_crouching = true
		crouch_target_height = standing_height * crouch_height_ratio
		target_camera_y = original_camera_y - (standing_height - crouch_target_height) * 0.5
		
		if collision_shape and collision_shape.shape:
			collision_shape.shape.height = crouch_target_height
		if camera:
			camera.position.y = target_camera_y

func verify_integrity() -> bool:
	if not _is_initialized:
		return false
	
	if not player_node:
		return false
	
	return true

func debug_status() -> void:
	print("=== 🏃 DEBUG MOVEMENT ===")
	print("Inicializado: ", _is_initialized)
	print("Velocidad: ", get_current_speed())
	print("Velocidad base: ", base_speed)
	print("Moviendo: ", is_moving)
	print("Sprint: ", is_sprinting)
	print("Dash: ", is_dashing)
	print("Agachado: ", is_crouching)
	print("Natación: ", is_swimming)
	print("Vuelo: ", is_flying)
	print("En suelo: ", player_node.is_on_floor() if player_node else "N/A")
	print("Stamina: ", PlayerState.stamina, "/", PlayerState.max_stamina)
	print("Stamina bloqueada: ", stamina_regen_blocked)
	print("==========================")

# =============================================================================
# PAUSA DE MOVIMIENTO
# =============================================================================

func pause_movement() -> void:
	movement_paused = true
	is_sprinting = false
	is_moving = false
	is_dashing = false

func resume_movement() -> void:
	movement_paused = false

func is_movement_paused() -> bool:
	return movement_paused

# =============================================================================
# GETTERS DE ESTADOS
# =============================================================================

func get_dashing_state() -> bool:
	return is_dashing

func get_air_state() -> bool:
	return is_in_air

func get_sprinting_state() -> bool:
	return is_sprinting

func get_moving_state() -> bool:
	return is_moving

func get_crouching_state() -> bool:
	return is_crouching

func get_swimming_state() -> bool:
	return is_swimming
