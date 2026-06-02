extends Node
class_name HeadBobManager

signal headbob_finished
signal portal_effect_finished

@export_category("Head Bob Settings")
@export_category("Weapon Specific Head Bob")
@export var enable_weapon_specific_headbob: bool = true
@export var enable_walk_headbob: bool = true
@export var walk_headbob_intensity: float = 0.3
@export var walk_headbob_speed: float = 15.0
@export var run_headbob_intensity: float = 0.5
@export var run_headbob_speed: float = 30.0
@export var crouch_headbob_intensity: float = 0.03
@export var crouch_headbob_speed: float = 8.0

@export var enable_fire_headbob: bool = true
@export var fire_headbob_duration: float = 0.2

@export_category("Kick Settings")
@export var enable_kick_headbob: bool = true
@export var kick_headbob_duration: float = 0.3
@export var kick_headbob_intensity: float = 0.25
@export var kick_headbob_kickback: Vector3 = Vector3(-0.4, 0.5, -0.8)

@export var weapon_fire_headbob_settings: Dictionary = {
	3: [0.15, 0.15, Vector3(0, -0.5, 0)],
	4: [0.25, 0.25, Vector3(0, -2, 0)],
	5: [0.12, 0.1, Vector3(-0.2, 2, 2)],
	6: [0.3, 0.3, Vector3(-0.06, 0, 0.03)],
	11: [0.55, 0.35, Vector3(randf_range(-0.6, 0.6), 1.2, -1.8)],
	-1: [0.3, 0.22, Vector3(randf_range(-0.3, 0.3), -0.7, -1.0)]
}
var is_dashing: bool = false
var dash_phase: float = 0.0
@export var jump_anticipation_intensity: float = 0.10
@export var jump_anticipation_duration: float = 0.12
@export var jump_impulse_intensity: float = 0.06
@export var jump_impulse_duration: float = 0.15
@export var jump_ascent_intensity: float = 0.04
@export var jump_fall_intensity: float = 0.15
@export var dash_anticipation_intensity: float = 0.08
@export var dash_anticipation_duration: float = 0.08
@export var dash_impulse_intensity: float = 0.35
@export var dash_impulse_duration: float = 0.15
@export var dash_brake_intensity: float = 0.10
@export var dash_brake_duration: float = 0.12
var head: Node3D
var head_original_position: Vector3
var head_original_rotation: Vector3 = Vector3.ZERO
var head_bobbing_time: float = 0.0
var is_moving_on_ground: bool = false
var current_direction: Vector2 = Vector2.ZERO

var block_headbob: bool = false
var block_headbob_timer: float = 0.0

var walk_headbob_active: bool = false
var current_walk_intensity: float = 0.05
var current_walk_speed: float = 10.0
var is_crouching: bool = false
var is_running: bool = false

var is_fire_headbob_active: bool = false
var fire_headbob_time: float = 0.0
var fire_headbob_duration_current: float = 0.2
var fire_headbob_intensity: float = 0.15
var fire_headbob_kickback: Vector3 = Vector3.ZERO
var fire_headbob_type: int = -1

var is_kick_headbob_active: bool = false
var kick_headbob_time: float = 0.0
var current_kick_intensity: float = 0.25
var current_kick_kickback: Vector3 = Vector3.ZERO

var is_portal_effect_active: bool = false
var mouse_rotation: float = 0.0
var visual_rotation_offset: float = 0.0
var target_visual_offset: float = 0.0
var visual_offset_timer: float = 0.0
var visual_offset_duration: float = 0.0

var movement_controller: MovementController
"""var weapon_headbob_configs: Dictionary = {
	3:   {"walk_intensity": 0.3, "walk_speed": 15.0, "run_intensity": 0.5, "run_speed": 30.0, "crouch_intensity": 0.03, "crouch_speed": 8.0},  # Pistola - normal
	4:   {"walk_intensity": 0.35, "walk_speed": 18.0, "run_intensity": 0.55, "run_speed": 32.0, "crouch_intensity": 0.04, "crouch_speed": 9.0}, # Escopeta - más pesada
	5:   {"walk_intensity": 0.25, "walk_speed": 20.0, "run_intensity": 0.45, "run_speed": 35.0, "crouch_intensity": 0.03, "crouch_speed": 10.0}, # Subfusil - más rápida
	6:   {"walk_intensity": 0.4, "walk_speed": 12.0, "run_intensity": 0.6, "run_speed": 25.0, "crouch_intensity": 0.05, "crouch_speed": 7.0},   # Francotirador - más lenta
	7:   {"walk_intensity": 0.3, "walk_speed": 15.0, "run_intensity": 0.5, "run_speed": 30.0, "crouch_intensity": 0.03, "crouch_speed": 8.0},
	11:  {"walk_intensity": 0.3, "walk_speed": 15.0, "run_intensity": 0.5, "run_speed": 30.0, "crouch_intensity": 0.03, "crouch_speed": 8.0},  # Puños
}"""

var weapon_headbob_configs: Dictionary = {
	3:   {"walk_intensity": 0.3, "walk_speed": 15.0, "run_intensity": 0.5, "run_speed": 30.0, "crouch_intensity": 0.03, "crouch_speed": 8.0},
	4:   {"walk_intensity": 0.3, "walk_speed": 15.0, "run_intensity": 0.5, "run_speed": 30.0, "crouch_intensity": 0.03, "crouch_speed": 8.0},
	5:   {"walk_intensity": 0.3, "walk_speed": 15.0, "run_intensity": 0.5, "run_speed": 30.0, "crouch_intensity": 0.03, "crouch_speed": 8.0},
	6:   {"walk_intensity": 0.3, "walk_speed": 15.0, "run_intensity": 0.5, "run_speed": 30.0, "crouch_intensity": 0.03, "crouch_speed": 8.0},
	7:   {"walk_intensity": 0.3, "walk_speed": 15.0, "run_intensity": 0.5, "run_speed": 30.0, "crouch_intensity": 0.03, "crouch_speed": 8.0},
	11:  {"walk_intensity": 0.3, "walk_speed": 15.0, "run_intensity": 0.5, "run_speed": 30.0, "crouch_intensity": 0.03, "crouch_speed": 8.0},
}

var state_headbob_multipliers: Dictionary = {
	"normal":    {"intensity": 1.0,  "speed": 1.0},
	"injured":   {"intensity": 1.3,  "speed": 0.9},
	"adrenaline":{"intensity": 1.5,  "speed": 1.2},
	"stealth":   {"intensity": 0.5,  "speed": 0.8},
	"berserk":   {"intensity": 1.8,  "speed": 1.4},
}

var current_weapon_type: int = -1
var player_health_percentage: float = 1.0
var is_in_combat: bool = false
var current_state: String = "normal"

var action_headbob_configs: Dictionary = {
	"land":     {"intensity": 0.12, "duration": 0.20, "kickback": Vector3(0, -0.8, 0)},
	"dash":     {"intensity": 0.25, "duration": 0.18, "kickback": Vector3(0.4, -0.6, -1.0)},
	"melee":    {"intensity": 0.65, "duration": 0.35, "kickback": Vector3(-1.0, 1.5, -2.0)},
	"jump":     {"intensity": 0.10, "duration": 0.25, "kickback": Vector3(0, -0.6, 0)},
	"damage":   {"intensity": 0.35, "duration": 0.25, "kickback": Vector3(randf_range(-0.5, 0.5), -1.5, -0.8)},
	"explosion":{"intensity": 0.55, "duration": 0.40, "kickback": Vector3(randf_range(-0.5, 0.5), -1.2, -1.8)}
}

var is_jumping: bool = false
var jump_phase: float = 0.0
var is_falling: bool = false



func _ready():
	call_deferred("initialize_head_reference")

func initialize_head_reference():
	var player = get_parent()
	if player and player.has_node("Head"):
		head = player.get_node("Head")
		head_original_position = head.position
		head_original_rotation = head.rotation_degrees

func update_weapon_headbob_config(weapon_type: int) -> void:
	if not enable_weapon_specific_headbob:
		return
	
	current_weapon_type = weapon_type
	
	if weapon_headbob_configs.has(weapon_type):
		var config = weapon_headbob_configs[weapon_type]
		walk_headbob_intensity = config["walk_intensity"]
		walk_headbob_speed = config["walk_speed"]
		run_headbob_intensity = config["run_intensity"]
		run_headbob_speed = config["run_speed"]
		crouch_headbob_intensity = config["crouch_intensity"]
		crouch_headbob_speed = config["crouch_speed"]
		
		print("🔫 Headbob configurado para arma tipo ", weapon_type, 
			  " - Walk: ", walk_headbob_intensity, " | Run: ", run_headbob_intensity)
	else:
		print("⚠️ Usando headbob por defecto para arma tipo ", weapon_type)

func set_weapon_headbob_config(weapon_type: int, config: Dictionary) -> void:
	weapon_headbob_configs[weapon_type] = config
	
	if current_weapon_type == weapon_type:
		update_weapon_headbob_config(weapon_type)

func get_weapon_headbob_config(weapon_type: int) -> Dictionary:
	if weapon_headbob_configs.has(weapon_type):
		return weapon_headbob_configs[weapon_type].duplicate()
	return {
		"walk_intensity": 0.3,
		"walk_speed": 75.0,
		"run_intensity": 0.5,
		"run_speed": 30.0,
		"crouch_intensity": 0.03,
		"crouch_speed": 8.0
	}

func update_player_state_headbob(health_percentage: float, in_combat: bool, special_state: String = "") -> void:
	player_health_percentage = health_percentage
	is_in_combat = in_combat
	
	if special_state != "":
		current_state = special_state
	elif health_percentage < 0.2:
		current_state = "injured"
	elif health_percentage < 0.5:
		current_state = "adrenaline"
	else:
		current_state = "normal"

func _apply_state_multipliers() -> void:
	if not state_headbob_multipliers.has(current_state):
		return
	
	if current_state == "normal":
		current_walk_intensity = _get_base_intensity_for_current_movement()
		current_walk_speed = _get_base_speed_for_current_movement()
	else:
		var multipliers = state_headbob_multipliers[current_state]
		current_walk_intensity = _get_base_intensity_for_current_movement() * 1.0
		current_walk_speed = _get_base_speed_for_current_movement() * 1.0

func _get_base_intensity_for_current_movement() -> float:
	if is_crouching:
		return crouch_headbob_intensity
	elif is_running:
		return run_headbob_intensity
	else:
		return walk_headbob_intensity

func _get_base_speed_for_current_movement() -> float:
	if is_crouching:
		return crouch_headbob_speed
	elif is_running:
		return run_headbob_speed
	else:
		return walk_headbob_speed

func trigger_action_headbob(action: String) -> bool:
	if block_headbob or is_portal_effect_active:
		return false
	
	if not action_headbob_configs.has(action):
		return false
	
	var config = action_headbob_configs[action]
	return trigger_kick_headbob(
		config["intensity"], 
		config["duration"], 
		config["kickback"]
	)

func trigger_fall_impact_headbob(fall_distance: float) -> bool:
	var intensity = clamp(fall_distance / 500.0, 0.05, 0.4)
	var duration = clamp(fall_distance / 300.0, 0.15, 0.5)
	var kickback = Vector3(0, -intensity * 3, -intensity * 2)
	
	return trigger_kick_headbob(intensity, duration, kickback)

func trigger_damage_headbob(damage_amount: int, damage_type: String = "normal") -> bool:
	var intensity = clamp(damage_amount / 50.0, 0.05, 0.5)
	var duration = 0.2
	
	var kickback = Vector3.ZERO
	match damage_type:
		"explosion":
			kickback = Vector3(randf_range(-0.5, 0.5), -1.5, -1.0)
		"melee":
			kickback = Vector3(randf_range(-0.3, 0.3), -0.8, -0.5)
		_:
			kickback = Vector3(randf_range(-0.2, 0.2), -1.0, -0.3)
	
	return trigger_kick_headbob(intensity, duration, kickback)

func start_jump_anticipation() -> bool:
	if block_headbob or is_portal_effect_active:
		return false
	
	walk_headbob_active = false
	
	current_kick_intensity = jump_anticipation_intensity
	kick_headbob_duration = jump_anticipation_duration
	current_kick_kickback = Vector3(0, 0.4, 0)
	
	head.rotation.z = 0.0
	kick_headbob_time = 0.0
	is_kick_headbob_active = true
	is_jumping = true
	jump_phase = 0.0
	
	return true

func start_jump_ascent() -> bool:
	if block_headbob or is_portal_effect_active:
		return false
	
	current_kick_intensity = jump_ascent_intensity
	kick_headbob_duration = 0.2
	current_kick_kickback = Vector3(0, -0.15, 0.05)
	
	head.rotation.z = 0.0
	kick_headbob_time = 0.0
	is_kick_headbob_active = true
	jump_phase = 0.5
	
	return true

func update_jump_state(is_in_air: bool, vertical_velocity: float, fall_distance: float = 0) -> void:
	if not is_in_air:
		if is_jumping or is_falling:
			is_jumping = false
			is_falling = false
			jump_phase = 0.0
		return
	
	if vertical_velocity > 5.0:
		if not is_jumping:
			start_jump_impulse()
			is_jumping = true
			is_falling = false
		else:
			if jump_phase < 0.5:
				jump_phase = clamp(jump_phase + 0.02, 0.3, 0.5)
				if jump_phase >= 0.45 and not is_kick_headbob_active:
					start_jump_ascent()
	
	elif vertical_velocity < -1.0:
		if not is_falling:
			is_falling = true
			is_jumping = false
			jump_phase = 0.5
			var intensity = clamp(abs(vertical_velocity) / 20.0, 0.1, 0.35)
			start_fall_effect(intensity)
		else:
			jump_phase = clamp(jump_phase + 0.03, 0.5, 1.0)
			
			if not is_kick_headbob_active and jump_phase > 0.6:
				var fall_intensity = (jump_phase - 0.5) * 0.5
				var target_pos = head_original_position + Vector3(0, sin(jump_phase * PI) * 0.03, fall_intensity * 0.15)
				head.position = head.position.lerp(target_pos, 0.3)

func start_fall_effect(fall_distance: float = 0) -> bool:
	if block_headbob or is_portal_effect_active:
		return false
	
	var intensity = clamp(jump_phase * 0.3, 0.05, 0.25)
	var kickback = Vector3(0, -intensity * 2, -intensity)
	
	current_kick_intensity = intensity
	kick_headbob_duration = 0.25
	current_kick_kickback = kickback
	
	head.rotation.z = 0.0
	kick_headbob_time = 0.0
	is_kick_headbob_active = true
	
	return true



func _process(delta):
	if not head:
		return
	
	if visual_offset_timer > 0:
		visual_offset_timer -= delta
		var progress = 1.0 - (visual_offset_timer / visual_offset_duration)
		
		if progress < 0.5:
			var p = progress * 2.0
			visual_rotation_offset = target_visual_offset * ease(p, 0.5)
		else:
			var p = (progress - 0.5) * 2.0
			visual_rotation_offset = target_visual_offset * (1.0 - ease(p, 0.5))
		
		if visual_offset_timer <= 0:
			visual_rotation_offset = 0.0
			portal_effect_finished.emit()
	
	head.rotation.y = mouse_rotation + visual_rotation_offset
	
	if block_headbob:
		block_headbob_timer -= delta
		if block_headbob_timer <= 0:
			block_headbob = false
		head.position = head.position.lerp(head_original_position, delta * 8.0)
	elif is_kick_headbob_active:
		_process_kick_headbob(delta)
	elif is_fire_headbob_active:
		_process_fire_headbob(delta)
	elif walk_headbob_active and enable_walk_headbob:
		_process_walk_headbob(delta)
	else:
		head.position = head.position.lerp(head_original_position, delta * 8.0)
		head_bobbing_time = 0.0

func _process_walk_headbob(delta):
	var player_node = get_parent()
	var horizontal_vel = 0.0
	
	if player_node and player_node.has_method("get_velocity"):
		var velocity = player_node.velocity
		horizontal_vel = Vector2(velocity.x, velocity.z).length()
	
	head_bobbing_time += delta * current_walk_speed
	
	var is_moving_forward = current_direction.y < -0.1
	var is_moving_backward = current_direction.y > 0.1
	
	var vertical_bob: float
	var horizontal_bob: float
	
	if is_moving_forward:
		vertical_bob = sin(head_bobbing_time * 0.7) * current_walk_intensity * 0.6
		horizontal_bob = cos(head_bobbing_time * 0.5 * 0.7) * current_walk_intensity * 0.2
	elif is_moving_backward:
		vertical_bob = sin(head_bobbing_time) * current_walk_intensity
		horizontal_bob = cos(head_bobbing_time * 0.5) * current_walk_intensity * 0.3
	else:
		vertical_bob = sin(head_bobbing_time) * current_walk_intensity * 0.8
		horizontal_bob = cos(head_bobbing_time * 0.5) * current_walk_intensity * 0.4
	
	if is_crouching:
		vertical_bob *= 0.6
		horizontal_bob *= 0.5
	
	if is_running and is_moving_forward:
		vertical_bob *= 1.2
		horizontal_bob *= 1.1
	
	if head:
		var target_position = head_original_position + Vector3(horizontal_bob, vertical_bob, 0)
		head.position = head.position.lerp(target_position, delta * 12.0)

func _process_fire_headbob(delta):
	fire_headbob_time += delta
	
	if fire_headbob_time >= fire_headbob_duration_current:
		is_fire_headbob_active = false
		headbob_finished.emit()
		return
	
	var progress = fire_headbob_time / fire_headbob_duration_current
	var kickback_amount = 0.0
	
	if progress < 0.3:
		kickback_amount = ease(progress / 0.3, 2.0) * fire_headbob_intensity
	else:
		var return_progress = (progress - 0.3) / 0.7
		kickback_amount = ease(1.0 - return_progress, 0.5) * fire_headbob_intensity
	
	var fire_effect = fire_headbob_kickback * kickback_amount
	
	match fire_headbob_type:
		4:
			fire_effect.y += sin(progress * PI) * fire_headbob_intensity * 0.3
		3:
			fire_effect.x += sin(progress * PI * 2) * fire_headbob_intensity * 0.1
	
	head.position = head_original_position + fire_effect

func _process_kick_headbob(delta):
	kick_headbob_time += delta
	
	if kick_headbob_time >= kick_headbob_duration:
		is_kick_headbob_active = false
		headbob_finished.emit()
		_reset_camera_completely()
		return
	
	var progress = kick_headbob_time / kick_headbob_duration
	var kickback_amount = 0.0
	
	if progress < 0.4:
		kickback_amount = ease(progress / 0.4, 3.0) * current_kick_intensity
	elif progress < 0.7:
		kickback_amount = current_kick_intensity
	else:
		var return_progress = (progress - 0.7) / 0.3
		kickback_amount = ease(1.0 - return_progress, 0.3) * current_kick_intensity
	
	var kick_effect = current_kick_kickback * kickback_amount
	var side_movement = sin(progress * PI * 3) * current_kick_intensity * 0.25
	kick_effect.x += side_movement
	
	if current_kick_intensity > 0.4 and randf() > 0.6:
		var rotation_effect = sin(progress * PI * 6) * current_kick_intensity * 8.0
		head.rotation.z = rotation_effect * 0.01
	else:
		head.rotation.z = lerp(head.rotation.z, 0.0, delta * 15.0)
	
	head.position = head_original_position + kick_effect

func _reset_camera_completely():
	if not head:
		return
	
	head.position = head_original_position
	head.rotation.z = 0.0
	
	visual_rotation_offset = 0.0
	target_visual_offset = 0.0
	visual_offset_timer = 0.0

func connect_to_movement_controller(controller: MovementController) -> void:
	movement_controller = controller
	
	if movement_controller:
		movement_controller.movement_state_changed.connect(_on_movement_state_changed)
		movement_controller.sprint_state_changed.connect(_on_sprint_state_changed)
		movement_controller.crouch_state_changed.connect(_on_crouch_state_changed)
		movement_controller.movement_direction_changed.connect(_on_movement_direction_changed)

func _on_movement_direction_changed(direction: Vector2) -> void:
	current_direction = direction

func _on_movement_state_changed(is_moving: bool):
	_update_headbob_state(is_moving, is_running, is_crouching)

func _on_sprint_state_changed(is_sprinting: bool):
	is_running = is_sprinting
	_update_headbob_state(is_moving_on_ground, is_running, is_crouching)

func _on_crouch_state_changed(is_crouching_state: bool):
	is_crouching = is_crouching_state
	_update_headbob_state(is_moving_on_ground, is_running, is_crouching)

func _update_headbob_state(moving: bool, sprinting: bool, crouching: bool) -> void:
	if block_headbob or is_portal_effect_active:
		return
		
	if not enable_walk_headbob or is_kick_headbob_active or is_fire_headbob_active:
		return
	
	is_moving_on_ground = moving
	is_running = sprinting
	is_crouching = crouching
	
	if moving:
		walk_headbob_active = true
		
		var old_intensity = current_walk_intensity
		var old_speed = current_walk_speed
		
		if crouching:
			current_walk_intensity = crouch_headbob_intensity
			current_walk_speed = crouch_headbob_speed
		elif sprinting:
			current_walk_intensity = run_headbob_intensity
			current_walk_speed = run_headbob_speed
		else:
			current_walk_intensity = walk_headbob_intensity
			current_walk_speed = walk_headbob_speed
		
		if old_intensity != current_walk_intensity or old_speed != current_walk_speed:
			head_bobbing_time = 0.0
	else:
		walk_headbob_active = false
		head_bobbing_time = 0.0

func update_mouse_rotation(rotation_y: float):
	mouse_rotation = rotation_y

func trigger_fire_headbob(weapon_type: int = -1) -> bool:
	if block_headbob or is_portal_effect_active:
		return false
		
	if not enable_fire_headbob or not head or is_kick_headbob_active:
		return false
	
	walk_headbob_active = false
	
	var settings = weapon_fire_headbob_settings.get(weapon_type, weapon_fire_headbob_settings[-1])
	
	fire_headbob_intensity = settings[0]
	fire_headbob_duration_current = settings[1]
	fire_headbob_kickback = settings[2]
	fire_headbob_type = weapon_type
	
	fire_headbob_time = 0.0
	is_fire_headbob_active = true
	
	return true

func trigger_kick_headbob(intensity: float = -1, duration: float = -1, kickback: Vector3 = Vector3.ZERO) -> bool:
	if block_headbob or is_portal_effect_active:
		return false
		
	if not enable_kick_headbob or not head:
		return false
	
	walk_headbob_active = false
	
	current_kick_intensity = intensity if intensity > 0 else kick_headbob_intensity
	kick_headbob_duration = duration if duration > 0 else kick_headbob_duration
	current_kick_kickback = kickback if kickback != Vector3.ZERO else kick_headbob_kickback
	
	head.rotation.z = 0.0
	
	kick_headbob_time = 0.0
	is_kick_headbob_active = true
	is_moving_on_ground = false
	
	return true

func block_headbob_for_duration(duration: float):
	block_headbob = true
	block_headbob_timer = duration
	walk_headbob_active = false
	is_fire_headbob_active = false
	is_kick_headbob_active = false
	is_portal_effect_active = false

func set_head_reference(head_node: Node3D):
	head = head_node
	if head:
		head_original_position = head.position
		head_original_rotation = head.rotation_degrees

func is_fire_headbob_running() -> bool:
	return is_fire_headbob_active

func is_kick_headbob_running() -> bool:
	return is_kick_headbob_active

func is_walk_headbob_running() -> bool:
	return walk_headbob_active

func set_walk_headbob_intensity(intensity: float, speed: float = -1.0):
	walk_headbob_intensity = intensity
	if speed > 0:
		walk_headbob_speed = speed

func set_run_headbob_intensity(intensity: float, speed: float = -1.0):
	run_headbob_intensity = intensity
	if speed > 0:
		run_headbob_speed = speed

func set_walk_headbob_enabled(enabled: bool):
	enable_walk_headbob = enabled
	if not enabled:
		walk_headbob_active = false

func trigger_portal_rotation(duration: float = 1.0, rotations: float = 1.0, effect_type: String = "simple") -> bool:
	if not head or block_headbob:
		return false
	
	is_portal_effect_active = true
	walk_headbob_active = false
	is_fire_headbob_active = false
	is_kick_headbob_active = false
	
	var start_y = head.rotation_degrees.y
	var target = start_y + (360.0 * rotations)
	var tween = create_tween()
	
	match effect_type:
		"bounce":
			var overshoot = target + 45.0
			tween.set_ease(Tween.EASE_IN_OUT)
			tween.set_trans(Tween.TRANS_BACK)
			tween.tween_property(head, "rotation_degrees:y", overshoot, duration * 0.6)
			tween.tween_property(head, "rotation_degrees:y", start_y, duration * 0.4)
			
		"directional":
			tween.set_ease(Tween.EASE_IN_OUT)
			tween.set_trans(Tween.TRANS_CUBIC)
			tween.tween_property(head, "rotation_degrees:y", target, duration * 0.6)
			tween.tween_property(head, "rotation_degrees:y", start_y, duration * 0.4)
			
		"tornado":
			target = start_y + (360.0 * 3)
			tween.set_ease(Tween.EASE_IN_OUT)
			tween.set_trans(Tween.TRANS_QUINT)
			tween.tween_property(head, "rotation_degrees:y", target, duration * 0.7)
			tween.tween_property(head, "rotation_degrees:y", start_y, duration * 0.3)
			
		_:
			tween.set_ease(Tween.EASE_IN_OUT)
			tween.set_trans(Tween.TRANS_SINE)
			tween.tween_property(head, "rotation_degrees:y", target, duration * 0.5)
			tween.tween_property(head, "rotation_degrees:y", start_y, duration * 0.5)
	
	tween.tween_callback(func():
		head.rotation_degrees.y = start_y
		is_portal_effect_active = false
		block_headbob = false
		block_headbob_timer = 0.0
		portal_effect_finished.emit()
	)
	
	block_headbob = true
	block_headbob_timer = duration + 0.2
	
	return true

func save_original_head_rotation():
	if head:
		head_original_rotation = Vector3(0, head.rotation_degrees.y, 0)

func trigger_portal_rotation_bounce(duration: float = 1.2, rotations: int = 1) -> bool:
	if not head or block_headbob:
		return false
	
	is_portal_effect_active = true
	walk_headbob_active = false
	is_fire_headbob_active = false
	is_kick_headbob_active = false
	
	if head_original_rotation == Vector3.ZERO:
		head_original_rotation = head.rotation_degrees
	
	var target = head_original_rotation.y + (360.0 * rotations)
	var overshoot = target + 45.0
	
	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	
	tween.tween_property(head, "rotation_degrees:y", overshoot, duration * 0.6)
	tween.tween_property(head, "rotation_degrees:y", head_original_rotation.y, duration * 0.4)
	
	tween.tween_callback(func():
		is_portal_effect_active = false
	)
	
	block_headbob = true
	block_headbob_timer = duration + 0.2
	
	return true

func trigger_portal_bounce(duration: float = 1.0, rotations: float = 1.0) -> bool:
	if not head or block_headbob:
		return false
	
	is_portal_effect_active = true
	walk_headbob_active = false
	is_fire_headbob_active = false
	is_kick_headbob_active = false
	
	var start_y = head.rotation_degrees.y
	var target = start_y + (360.0 * rotations)
	var overshoot = target + 30.0
	
	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	
	tween.tween_property(head, "rotation_degrees:y", overshoot, duration * 0.6)
	tween.tween_property(head, "rotation_degrees:y", start_y, duration * 0.4)
	
	tween.tween_callback(func():
		head.rotation_degrees.y = start_y
		is_portal_effect_active = false
		block_headbob = false
		block_headbob_timer = 0.0
	)
	
	block_headbob = true
	block_headbob_timer = duration + 0.1
	
	return true

func trigger_portal_tornado_effect(duration: float = 1.5) -> bool:
	if not head or block_headbob:
		return false
	
	is_portal_effect_active = true
	walk_headbob_active = false
	is_fire_headbob_active = false
	is_kick_headbob_active = false
	
	if head_original_rotation == Vector3.ZERO:
		head_original_rotation = head.rotation_degrees
	
	var total_rotation = head_original_rotation.y + 1080.0
	
	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_QUINT)
	
	tween.tween_property(head, "rotation_degrees:y", total_rotation, duration * 0.7)
	tween.tween_property(head, "rotation_degrees:y", head_original_rotation.y, duration * 0.3)
	
	tween.tween_callback(func():
		is_portal_effect_active = false
	)
	
	block_headbob = true
	block_headbob_timer = duration + 0.2
	
	return true

func trigger_portal_simple_rotation(duration: float = 1.0, degrees: float = 360.0) -> bool:
	if not head or block_headbob:
		return false
	
	is_portal_effect_active = true
	walk_headbob_active = false
	is_fire_headbob_active = false
	is_kick_headbob_active = false
	
	if head_original_rotation == Vector3.ZERO:
		head_original_rotation = head.rotation_degrees
	
	var target = head_original_rotation.y + degrees
	
	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_SINE)
	
	tween.tween_property(head, "rotation_degrees:y", target, duration * 0.5)
	tween.tween_property(head, "rotation_degrees:y", head_original_rotation.y, duration * 0.5)
	
	tween.tween_callback(func():
		is_portal_effect_active = false
	)
	
	block_headbob = true
	block_headbob_timer = duration + 0.2
	
	return true

func start_dash_anticipation() -> bool:
	if block_headbob or is_portal_effect_active:
		return false
	
	walk_headbob_active = false
	
	current_kick_intensity = dash_anticipation_intensity
	kick_headbob_duration = dash_anticipation_duration
	current_kick_kickback = Vector3(0, 0.2, 0.5)  # Hacia atrás
	
	head.rotation.z = 0.0
	kick_headbob_time = 0.0
	is_kick_headbob_active = true
	is_dashing = true
	dash_phase = 0.0
	
	return true

func start_dash_impulse(direction: Vector3 = Vector3.ZERO) -> bool:
	if block_headbob or is_portal_effect_active:
		return false
	
	var kickback = Vector3(0.5, -0.3, -1.2)
	if direction != Vector3.ZERO:
		kickback = Vector3(direction.x * 0.5, -0.3, -1.2)
	
	current_kick_intensity = dash_impulse_intensity
	kick_headbob_duration = dash_impulse_duration
	current_kick_kickback = kickback
	
	head.rotation.z = 0.0
	kick_headbob_time = 0.0
	is_kick_headbob_active = true
	dash_phase = 1.0
	
	return true

func start_dash_brake() -> bool:
	if block_headbob or is_portal_effect_active:
		return false
	
	current_kick_intensity = dash_brake_intensity
	kick_headbob_duration = dash_brake_duration
	current_kick_kickback = Vector3(0, -0.2, 0.3)
	
	head.rotation.z = 0.0
	kick_headbob_time = 0.0
	is_kick_headbob_active = true
	dash_phase = 2.0
	
	return true

func update_dash_state(is_dashing_active: bool, dash_progress: float = 0.0) -> void:
	if not is_dashing_active:
		if is_dashing:
			is_dashing = false
			dash_phase = 0.0
		return
	
	if not is_dashing:
		is_dashing = true
	
	dash_phase = dash_progress



func start_jump_impulse() -> bool:
	if block_headbob or is_portal_effect_active:
		return false
	
	current_kick_intensity = jump_impulse_intensity
	kick_headbob_duration = jump_impulse_duration
	current_kick_kickback = Vector3(0, -0.3, 0.1)
	
	head.rotation.z = 0.0
	kick_headbob_time = 0.0
	is_kick_headbob_active = true
	jump_phase = 0.3
	
	return true
