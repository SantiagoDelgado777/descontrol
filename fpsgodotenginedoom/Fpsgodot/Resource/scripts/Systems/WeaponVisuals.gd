extends Node
class_name WeaponVisuals

@export var weapon_positions_config: Dictionary = {}
@export var draw_animation: String = "draw"
@export var put_away_animation: String = "put_away"
@export var select_animation: String = "select"

signal weapon_animation_changed(animation_name)
signal sight_changed(sight_name)
signal logo_shown(logo_name)

var _is_recovering: bool = false
var _last_gun_check: float = 0.0
var player_node: Node
var weapon_manager: WeaponManager
var gun2d: AnimatedSprite2D
var kick2d: AnimatedSprite2D
var weaponitem: AnimatedSprite2D
var mira: AnimatedSprite2D
var movement_controller: MovementController
var player_state: Node

var is_transitioning_weapon: bool = false
var weapon_original_position: Vector2 = Vector2(-50, 60)
var weapon_original_scale: Vector2 = Vector2(1.5, 1.5)
var weapon_target_position: Vector2
var weapon_current_position: Vector2

@export var enable_weapon_movements: bool = true
@export var enable_state_animations: bool = true

var current_animation: String = ""
var current_priority: int = 0
var is_transitioning: bool = false
var animation_transition_timer: float = 0.0

var animation_priorities: Dictionary = {
	"death": 100,
	"dash": 95,
	"melee": 92,
	"kick": 91,
	"reload": 85,
	"shoot": 80,
	"swimming": 75,
	"falling": 70,
	"landing": 65,
	"manual_action": 64,
	"weapon_switch": 63,
	"sprinting": 60,
	"running": 55,
	"walking": 50,
	"crouching": 45,
	"crouch_walk": 44,
	"idle": 40,
	"air_idle": 39
}

var weapon_positions: Dictionary = {
	"pistol": Vector2(-50, 60),
	"rifle": Vector2(-45, 55),
	"shotgun": Vector2(-55, 65),
	"grenade_launcher": Vector2(-10, 70),
	"fists": Vector2(-40, 50),
	"rocket_launcher": Vector2(-65, 75),
	"flamethrower": Vector2(-50, 55),
	"crossbow": Vector2(-48, 58),
}

@export var death_animation: String = "death"
@export var dash_animation: String = "dash"
@export var melee_animation: String = "melee"
@export var kick_animation: String = "kick"
@export var reload_animation: String = "reload"
@export var shoot_animation: String = "shoot"
@export var swimming_animation: String = "swim"
@export var falling_animation: String = "fall"
@export var landing_animation: String = "land"
@export var sprinting_animation: String = "sprint"
@export var running_animation: String = "run"
@export var walking_animation: String = "walk"
@export var crouching_animation: String = "crouch"
@export var crouch_walk_animation: String = "crouch_walk"
@export var idle_animation: String = "idle"
@export var air_idle_animation: String = "air_idle"
@export var manual_action_animation: String = "manual_action"
@export var weapon_switch_animation: String = "weapon_switch"

@export var enable_walk_headbob: bool = true
@export var walk_headbob_intensity: float = 0.05
@export var walk_headbob_speed: float = 10.0
@export var run_headbob_intensity: float = 0.06
@export var run_headbob_speed: float = 14.0
@export var crouch_headbob_intensity: float = 0.03
@export var crouch_headbob_speed: float = 8.0
@export var head_bobbing_sprint_multiplier: float = 1.5

@export var weapon_bob_intensity: float = 0.05
@export var weapon_bob_speed: float = 10.0
var weapon_bob_time: float = 0.0
var weapon_bob_time_forward: float = 0.0

@export var weapon_sway_intensity: float = 0.03
@export var weapon_sway_speed: float = 8.0
var weapon_sway_angle: float = 0.0
var weapon_tilt_amount: float = 0.0

@export var weapon_lower_amount: float = 50.0
@export var weapon_raise_speed: float = 5.0
var is_weapon_lowered: bool = false
var weapon_lower_timer: float = 0.0

@export var enable_idle_movement: bool = true
@export var idle_circular_intensity: float = 0.5
@export var idle_circular_speed: float = 1.0
@export var idle_breathing_intensity: float = 0.3
@export var idle_breathing_speed: float = 0.8
var idle_time: float = 0.0
var idle_circular_offset: Vector2 = Vector2.ZERO
var idle_breathing_offset: float = 0.0
var idle_original_position: Vector2

var is_moving: bool = false
var is_sprinting: bool = false
var is_crouching: bool = false
var is_dashing: bool = false
var is_in_air: bool = false
var is_swimming: bool = false

var is_firing: bool = false
var is_reloading: bool = false
var is_melee_attacking: bool = false
var is_kicking: bool = false
var is_weapon_switching: bool = false
var is_manual_action: bool = false

var is_dead: bool = false
var is_falling: bool = false
var just_landed: bool = false
var landing_timer: float = 0.0

var active_temporary_animations: Dictionary = {}
var animation_auto_return: Dictionary = {
	"shoot": {"duration": 0.15, "returns_to": "idle"},
	"melee": {"duration": 0.45, "returns_to": "idle"},
	"kick": {"duration": 0.55, "returns_to": "idle"},
	"reload": {"duration": 0.8, "returns_to": "idle"},
	"dash": {"duration": 0.3, "returns_to": "idle"},
	"landing": {"duration": 0.4, "returns_to": "idle"},
	"weapon_switch": {"duration": 0.25, "returns_to": "idle"},
	"manual_action": {"duration": 0.5, "returns_to": "idle"}
}

var weapon_sight_map: Dictionary = {
	"pistol": "pistol_sight",
	"shotgun": "shotgun_sight",
	"smg": "smg_sight",
	"fists": "melee_sight",
	"rocket_launcher": "rocket_sight",
	"sniper": "sniper_sight",
	"grenade_launcher": "grenade_sight",
	"rifle": "rifle_sight",
	"portal": "portal_sight",
	"spawner": "spawner_sight",
	"turret_launcher": "turret_sight"
}

var weapon_logo_map: Dictionary = {
	"pistol": "pistol_logo",
	"shotgun": "shotgun_logo",
	"smg": "smg_logo",
	"fists": "fists_logo",
	"rocket_launcher": "rocket_logo",
	"sniper": "sniper_logo",
	"grenade_launcher": "grenade_logo",
	"rifle": "rifle_logo",
	"portal": "portal_logo",
	"spawner": "spawner_logo",
	"turret_launcher": "turret_logo"
}

var current_weapon_is_melee: bool = false
var logo_timer: float = 0.0
var logo_duration: float = 0.5
var showing_logo: bool = false

func _ready():
	load_weapon_positions_from_config()

func load_weapon_positions_from_config():
	var config_path = "res://config/weapon_positions.json"
	if FileAccess.file_exists(config_path):
		var file = FileAccess.open(config_path, FileAccess.READ)
		var content = file.get_as_text()
		var json = JSON.new()
		var parse_result = json.parse(content)
		if parse_result == OK:
			var data = json.data
			weapon_positions.clear()
			for weapon_name in data:
				var pos_array = data[weapon_name]
				if pos_array is Array and pos_array.size() >= 2:
					weapon_positions[weapon_name] = Vector2(float(pos_array[0]), float(pos_array[1]))
			print("✅ Posiciones de armas cargadas desde JSON (", weapon_positions.size(), " armas)")
	
	if weapon_positions_config.size() > 0:
		for weapon_name in weapon_positions_config:
			var pos_data = weapon_positions_config[weapon_name]
			if pos_data is Array and pos_data.size() >= 2:
				weapon_positions[weapon_name] = Vector2(float(pos_data[0]), float(pos_data[1]))
			elif pos_data is Vector2:
				weapon_positions[weapon_name] = pos_data

func get_weapon_position(weapon_name: String) -> Vector2:
	if weapon_positions.has(weapon_name):
		var pos = weapon_positions[weapon_name]
		if pos is Array and pos.size() >= 2:
			return Vector2(float(pos[0]), float(pos[1]))
		elif pos is Vector2:
			return pos
	return Vector2(-50, 60)

func initialize(player: Node) -> void:
	player_node = player
	
	if player.has_signal("ui_ready"):
		if not player.ui_ready.is_connected(_on_player_ui_ready):
			player.ui_ready.connect(_on_player_ui_ready)
			print("⏳ WeaponVisuals: Esperando señal ui_ready...")
	
	if has_node("/root/PlayerState"):
		player_state = get_node("/root/PlayerState")
		connect_player_state_signals()
	
	if player.has_node("WeaponManager"):
		weapon_manager = player.weapon_manager
		connect_weapon_manager_signals()
	
	if player.has_node("MovementController"):
		movement_controller = player.get_node("MovementController")
		connect_movement_signals()
	
	print("✅ WeaponVisuals: Inicialización básica completa - Esperando UI...")

func _on_player_ui_ready():
	print("✅ WeaponVisuals: UI lista, configurando referencias visuales...")
	
	await get_tree().process_frame
	
	if player_node:
		gun2d = null
		
		if player_node.has_node("PlayerUI/GunBase/Gun"):
			gun2d = player_node.get_node("PlayerUI/GunBase/Gun")
			print("   ✅ Gun2D encontrado vía ruta directa")
		
		if not gun2d:
			gun2d = player_node.get_node_or_null("Gun")
			if gun2d:
				print("   ✅ Gun2D encontrado como hijo directo")
		
		if not gun2d:
			gun2d = _find_node_recursive(player_node, "Gun")
			if gun2d:
				print("   ✅ Gun2D encontrado vía búsqueda recursiva")
		
		if gun2d:
			setup_weapon_position()
			print("   ✅ Gun2D configurado")
		else:
			print("   ❌ No se pudo encontrar Gun2D")
	
	if player_node and player_node.has_node("PlayerUI/GunBase/KickAnimations"):
		kick2d = player_node.get_node("PlayerUI/GunBase/KickAnimations")
		if kick2d:
			setup_kick_animations()
			print("   ✅ KickAnimations configurado")
	
	if player_node and player_node.has_node("PlayerUI/GunBase/weaponitem"):
		weaponitem = player_node.get_node("PlayerUI/GunBase/weaponitem")
		if weaponitem:
			setup_weaponitem()
			print("   ✅ weaponitem configurado")
	
	if player_node and player_node.has_node("PlayerUI/GunBase/Mira"):
		mira = player_node.get_node("PlayerUI/GunBase/Mira")
		if mira:
			setup_mira()
			print("   ✅ Mira configurada")
	
	if weapon_manager and weapon_manager.current_weapon and not weapon_manager.current_weapon.is_empty():
		var weapon_name = weapon_manager.current_weapon.get("animation_base", "pistol")
		set_weapon_position(weapon_name)
		change_sight(weapon_name)
		show_weapon_logo(weapon_name)
	
	print("✅ WeaponVisuals: Configuración visual completada")

func _find_node_recursive(node: Node, name: String) -> Node:
	for child in node.get_children():
		if child.name == name:
			return child
		var found = _find_node_recursive(child, name)
		if found:
			return found
	return null

func connect_player_state_signals() -> void:
	if not player_state:
		return
	if player_state.has_signal("player_died"):
		player_state.player_died.connect(_on_player_died)

func connect_weapon_manager_signals() -> void:
	if not weapon_manager:
		return
	if weapon_manager.has_signal("weapon_fired"):
		weapon_manager.weapon_fired.connect(_on_weapon_fired)
	if weapon_manager.has_signal("weapon_reloaded"):
		weapon_manager.weapon_reloaded.connect(_on_weapon_reloaded)
	if weapon_manager.has_signal("weapon_changed"):
		weapon_manager.weapon_changed.connect(_on_weapon_changed)

func set_weapon_position(weapon_name: String) -> void:
	if not gun2d:
		print("⚠️ set_weapon_position: gun2d es null")
		return
	
	var new_position = get_weapon_position(weapon_name)
	
	if weapon_original_position != new_position:
		weapon_original_position = new_position
		weapon_target_position = weapon_original_position
		weapon_current_position = weapon_original_position
		idle_original_position = weapon_original_position
		print("📍 Posición del arma actualizada: ", weapon_original_position, " para: ", weapon_name)
		gun2d.position = weapon_original_position

func setup_weapon_position() -> void:
	if not gun2d:
		print("⚠️ setup_weapon_position: gun2d es null, saltando...")
		return
	
	var weapon_name = weapon_manager.current_weapon_name if weapon_manager else "pistol"
	weapon_original_position = get_weapon_position(weapon_name)
	
	gun2d.position = weapon_original_position
	weapon_target_position = weapon_original_position
	weapon_current_position = weapon_original_position
	idle_original_position = weapon_original_position
	gun2d.scale = weapon_original_scale
	print("✅ Arma posicionada en: ", weapon_original_position, " para: ", weapon_name)

func setup_kick_animations() -> void:
	if not kick2d:
		return
	kick2d.visible = false
	kick2d.z_index = 1
	if kick2d.has_signal("animation_finished"):
		kick2d.animation_finished.connect(_on_kick_animation_finished)

func setup_mira() -> void:
	if not mira:
		return
	mira.visible = true
	mira.z_index = 10
	mira.modulate.a = 1.0

func setup_weaponitem() -> void:
	if not weaponitem:
		return
	weaponitem.visible = false
	weaponitem.z_index = 5

func change_sight(weapon_name: String) -> void:
	if not mira:
		return
	
	var sight_name = weapon_sight_map.get(weapon_name, "default_sight")
	
	if mira.sprite_frames and mira.sprite_frames.has_animation(sight_name):
		mira.play(sight_name)
		sight_changed.emit(sight_name)
		print("🎯 Mira cambiada a: ", sight_name)
	else:
		print("⚠️ Animación de mira no encontrada: ", sight_name)
		if mira.sprite_frames and mira.sprite_frames.has_animation("default_sight"):
			mira.play("default_sight")

func show_weapon_logo(weapon_name: String) -> void:
	if not weaponitem:
		return
	
	var logo_name = weapon_logo_map.get(weapon_name, "default_logo")
	
	if weaponitem.sprite_frames and weaponitem.sprite_frames.has_animation(logo_name):
		weaponitem.visible = true
		weaponitem.play(logo_name)
		logo_shown.emit(logo_name)
		print("✨ Logo permanente: ", logo_name)
	else:
		print("⚠️ Logo no encontrado: ", logo_name)

func connect_movement_signals() -> void:
	if not movement_controller:
		return
	if movement_controller.has_signal("movement_state_changed"):
		movement_controller.movement_state_changed.connect(_on_movement_state_changed)
	if movement_controller.has_signal("sprint_state_changed"):
		movement_controller.sprint_state_changed.connect(_on_sprint_state_changed)
	if movement_controller.has_signal("crouch_state_changed"):
		movement_controller.crouch_state_changed.connect(_on_crouch_state_changed)
	if movement_controller.has_signal("dash_state_changed"):
		movement_controller.dash_state_changed.connect(_on_dash_state_changed)
	if movement_controller.has_signal("air_state_changed"):
		movement_controller.air_state_changed.connect(_on_air_state_changed)
	if movement_controller.has_signal("swimming_state_changed"):
		movement_controller.swimming_state_changed.connect(_on_swimming_state_changed)

func process(delta: float) -> void:
	# Verificar gun2d CADA FRAME
	if not gun2d or not is_instance_valid(gun2d):
		if not _is_recovering:
			print("🔄 Recuperación inmediata: gun2d perdido, buscando...")
			gun2d = get_gun2d()
			if gun2d:
				print("   ✅ gun2d recuperado exitosamente")
				force_return_to_idle_immediate()
				return
		# IMPORTANTE: NO retornamos aquí, continuamos para actualizar estados
		# pero sin animación
	
	# ACTUALIZAR ESTADOS SIEMPRE (incluso si gun2d es null)
	update_weapon_states()
	
	# Si tenemos gun2d, procesar animaciones
	if gun2d and enable_weapon_movements:
		if enable_state_animations:
			process_state_animations(delta)
		
		process_landing_state(delta)
		process_idle_movement(delta)
		process_weapon_bob(delta)
		process_doom_forward_bob(delta)
		process_weapon_sway(delta)
		process_weapon_tilt(delta)
		process_weapon_lower_raise(delta)
		update_weapon_position(delta)
	
	if showing_logo:
		logo_timer -= delta
		if logo_timer <= 0:
			if weaponitem:
				weaponitem.visible = false
				weaponitem.stop()
			showing_logo = false

func process_state_animations(delta: float) -> void:
	if is_transitioning:
		animation_transition_timer -= delta
		if animation_transition_timer <= 0:
			is_transitioning = false
	
	if is_transitioning_weapon:
		return
	
	if active_temporary_animations.size() > 0:
		for anim_name in active_temporary_animations.keys():
			if anim_name in ["melee", "kick", "shoot", "dash"]:
				return
	
	if is_melee_attacking:
		var expected_anim = get_full_animation_name(melee_animation)
		if current_animation != expected_anim:
			play_state_animation(melee_animation, 100)
		return
	
	if is_kicking:
		if current_animation != get_full_animation_name(kick_animation):
			play_state_animation(kick_animation, 100)
		return
	
	var new_animation = determine_animation_by_state()
	var new_priority = get_priority_for_animation(new_animation)
	
	if new_priority > current_priority and new_animation != current_animation:
		play_state_animation(new_animation, new_priority)

func determine_animation_by_state() -> String:
	if is_dead or (player_state and not player_state.is_alive()):
		return death_animation
	
	if is_melee_attacking:
		return melee_animation
	
	if is_kicking:
		return kick_animation
	
	if is_dashing:
		return dash_animation
	
	if is_manual_action:
		return manual_action_animation
	
	if is_weapon_switching:
		return weapon_switch_animation
	
	if is_reloading:
		return reload_animation
	
	if is_firing:
		return shoot_animation
	
	if is_swimming:
		return swimming_animation
	
	if is_in_air and not is_swimming:
		var current_velocity = movement_controller.get_velocity() if movement_controller else Vector3.ZERO
		if is_falling or current_velocity.y < -2.0:
			return falling_animation
		elif just_landed:
			return landing_animation
		else:
			return air_idle_animation
	
	if is_sprinting and is_moving:
		return sprinting_animation
	
	if is_moving and not is_crouching:
		var speed = movement_controller.get_current_speed() if movement_controller else 0
		if speed > 5.0:
			return running_animation
		else:
			return walking_animation
	
	if is_crouching:
		if is_moving:
			return crouch_walk_animation
		else:
			return crouching_animation
	
	return idle_animation

func get_priority_for_animation(animation_name: String) -> int:
	for state_name in animation_priorities:
		var prop_name = state_name + "_animation"
		if self.get(prop_name) == animation_name:
			return animation_priorities[state_name]
	return 0

func play_state_animation(animation_name: String, priority: int) -> void:
	if not gun2d or not gun2d.sprite_frames:
		return
	
	if is_melee_attacking:
		return
	
	var full_animation_name = get_full_animation_name(animation_name)
	
	if not gun2d.sprite_frames.has_animation(full_animation_name):
		return
	
	if animation_name == melee_animation:
		current_priority = priority
		current_animation = full_animation_name
		gun2d.play(full_animation_name)
		weapon_animation_changed.emit(full_animation_name)
		return
	
	if priority < current_priority and current_animation != "":
		return
	
	var previous_animation = current_animation
	current_animation = full_animation_name
	current_priority = priority
	
	gun2d.play(full_animation_name)
	weapon_animation_changed.emit(full_animation_name)
	on_animation_started(full_animation_name, previous_animation)

func get_full_animation_name(base_name: String) -> String:
	if not weapon_manager:
		return base_name
	
	if not gun2d or not gun2d.sprite_frames:
		return base_name
	
	var weapon_base = "fists"
	if weapon_manager.current_weapon_name and weapon_manager.current_weapon_name != "":
		weapon_base = weapon_manager.current_weapon_name
	elif weapon_manager.current_weapon and not weapon_manager.current_weapon.is_empty():
		weapon_base = weapon_manager.current_weapon.get("animation_base", "fists")
	
	var state_prefix = get_movement_state_prefix()
	
	if base_name == "idle":
		var idle_with_state = weapon_base + "_" + state_prefix + "_idle"
		if gun2d.sprite_frames.has_animation(idle_with_state):
			return idle_with_state
		var normal_idle = weapon_base + "_idle"
		if gun2d.sprite_frames.has_animation(normal_idle):
			return normal_idle
		for anim in gun2d.sprite_frames.get_animation_names():
			if anim.ends_with("_idle"):
				return anim
		return weapon_base + "_idle"
	
	var is_melee_attack = base_name in ["melee", "left_jab", "right_jab", "left_hook", "right_hook", "left_uppercut", "right_uppercut", "left_backhand", "right_backhand", "charged_attack"]
	
	if is_melee_attack:
		var state_animation = weapon_base + "_" + state_prefix + "_" + base_name
		if gun2d.sprite_frames.has_animation(state_animation):
			return state_animation
		var state_melee = weapon_base + "_" + state_prefix + "_melee"
		if gun2d.sprite_frames.has_animation(state_melee):
			return state_melee
		var normal_attack = weapon_base + "_" + base_name
		if gun2d.sprite_frames.has_animation(normal_attack):
			return normal_attack
	
	match base_name:
		"walk":
			var anim = weapon_base + "_" + state_prefix + "_walk"
			if gun2d.sprite_frames.has_animation(anim):
				return anim
			return weapon_base + "_walk"
		"run":
			var anim = weapon_base + "_" + state_prefix + "_run"
			if gun2d.sprite_frames.has_animation(anim):
				return anim
			return weapon_base + "_run"
		"sprint":
			var anim = weapon_base + "_" + state_prefix + "_sprint"
			if gun2d.sprite_frames.has_animation(anim):
				return anim
			return weapon_base + "_sprint"
		"shoot":
			var anim = weapon_base + "_" + state_prefix + "_shoot"
			if gun2d.sprite_frames.has_animation(anim):
				return anim
			return weapon_base + "_shoot"
		"reload":
			var anim = weapon_base + "_" + state_prefix + "_reload"
			if gun2d.sprite_frames.has_animation(anim):
				return anim
			return weapon_base + "_reload"
		_:
			return weapon_base + "_" + base_name

func get_movement_state_prefix() -> String:
	if is_dashing:
		return "dash"
	
	if is_in_air:
		var player_velocity = Vector3.ZERO
		if player_node and player_node is CharacterBody3D:
			player_velocity = player_node.velocity
		
		if player_velocity.y < -2.0:
			return "fall"
		elif player_velocity.y > 2.0:
			return "jump"
		return "air"
	
	if is_sprinting and is_moving:
		return "sprint"
	
	if is_moving and not is_crouching:
		var current_speed = 0.0
		if movement_controller and movement_controller.has_method("get_current_speed"):
			current_speed = movement_controller.get_current_speed()
		elif player_node and player_node is CharacterBody3D:
			var vel = player_node.velocity
			current_speed = Vector2(vel.x, vel.z).length()
		
		if current_speed > 8.0:
			return "run"
		else:
			return "walk"
	
	if is_crouching:
		if is_moving:
			return "crouch_walk"
		return "crouch"
	
	if is_swimming:
		return "swim"
	
	return "idle"

func on_animation_started(animation_name: String, previous_animation: String) -> void:
	match animation_name:
		landing_animation:
			add_camera_shake(0.2)
			weapon_target_position.y += 10.0
		dash_animation:
			add_camera_shake(0.15)
			weapon_target_position += Vector2(randf_range(-5, 5), -8)
		death_animation:
			lower_weapon_permanently()
		reload_animation:
			weapon_target_position.y += 5.0

func lower_weapon_permanently() -> void:
	is_weapon_lowered = true
	weapon_target_position.y = weapon_original_position.y + weapon_lower_amount * 2

func process_landing_state(delta: float) -> void:
	if just_landed:
		landing_timer -= delta
		if landing_timer <= 0:
			just_landed = false
			is_falling = false

func update_weapon_states() -> void:
	if not weapon_manager:
		return
	
	is_firing = weapon_manager.is_firing
	is_reloading = weapon_manager.is_reloading
	is_weapon_switching = weapon_manager.slot_system.is_switching if weapon_manager.slot_system else false
	
	if weapon_manager.has_method("is_manual_action"):
		is_manual_action = weapon_manager.is_manual_action

func process_idle_movement(delta: float) -> void:
	if not enable_idle_movement or not gun2d:
		return
	
	var is_priority_animation = current_priority > animation_priorities.get("idle", 40)
	var should_be_idle = not is_moving and not is_dashing and not is_kicking and not is_melee_attacking and not is_firing and movement_controller and movement_controller.is_on_floor() and not is_priority_animation
	
	if should_be_idle:
		idle_time += delta
		var circular_radius = idle_circular_intensity * 2.0
		var circular_x = sin(idle_time * idle_circular_speed) * circular_radius
		var circular_y = cos(idle_time * idle_circular_speed * 0.7) * (circular_radius * 0.5)
		idle_circular_offset = Vector2(circular_x, circular_y)
		
		idle_breathing_offset = sin(idle_time * idle_breathing_speed) * idle_breathing_intensity
		var idle_rotation = sin(idle_time * idle_circular_speed * 0.3) * 0.5
		
		weapon_target_position = weapon_original_position + idle_circular_offset + Vector2(0, idle_breathing_offset)
		
		if abs(weapon_sway_angle) < 0.01 and weapon_tilt_amount == 0:
			gun2d.rotation = deg_to_rad(idle_rotation)
		
		var idle_scale_wave = sin(idle_time * idle_breathing_speed * 1.2) * 0.02
		gun2d.scale = weapon_original_scale * (1.0 + idle_scale_wave)
	else:
		idle_time = 0.0
		idle_circular_offset = Vector2.ZERO
		idle_breathing_offset = 0.0

func process_weapon_bob(delta: float) -> void:
	if current_priority > animation_priorities.get("running", 55):
		weapon_bob_time = lerp(weapon_bob_time, 0.0, delta * 5.0)
		return
	
	if not is_moving or not movement_controller or not movement_controller.is_on_floor() or is_dashing:
		weapon_bob_time = lerp(weapon_bob_time, 0.0, delta * 5.0)
		return
	
	var bob_speed = weapon_bob_speed
	var bob_intensity = weapon_bob_intensity
	
	if is_sprinting:
		bob_speed *= 1.5
		bob_intensity *= 1.3
	elif is_crouching:
		bob_speed *= 0.5
		bob_intensity *= 0.3
	
	weapon_bob_time += delta * bob_speed
	
	var bob_y = sin(weapon_bob_time * 2.0) * bob_intensity * 10.0
	var bob_x = cos(weapon_bob_time * 1.5) * bob_intensity * 3.0
	
	weapon_target_position.x += bob_x
	weapon_target_position.y += bob_y

func process_doom_forward_bob(delta: float) -> void:
	if not is_moving or not movement_controller or not movement_controller.is_on_floor() or not gun2d:
		return
	
	var input_dir = Input.get_vector("A", "D", "W", "S")
	
	if abs(input_dir.y) < 0.3:
		weapon_bob_time_forward = 0.0
		return
	
	var forward_bob_speed = 4.0
	var forward_bob_amount = 15.0
	
	if is_sprinting:
		forward_bob_speed = 6.0
		forward_bob_amount = 20.0
	elif is_crouching:
		forward_bob_speed = 2.0
		forward_bob_amount = 8.0
	
	weapon_bob_time_forward += delta * forward_bob_speed
	
	var vertical = sin(weapon_bob_time_forward * 3.0) * forward_bob_amount
	var horizontal = cos(weapon_bob_time_forward * 2.0) * forward_bob_amount * 0.3
	
	if input_dir.y < -0.3:
		weapon_target_position.y -= vertical
		weapon_target_position.x += horizontal
	elif input_dir.y > 0.3:
		weapon_target_position.y += vertical
		weapon_target_position.x -= horizontal
	
	var scale_wave = 1.0 + sin(weapon_bob_time_forward * 2.5) * 0.05
	gun2d.scale = weapon_original_scale * scale_wave

func process_weapon_sway(delta: float) -> void:
	if not Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not player_node or not player_node.has_node("Head"):
		return
	
	var head = player_node.get_node("Head")
	var camera_rotation_x = head.rotation.x
	var camera_rotation_y = player_node.rotation.y
	
	var horizontal_sway = -camera_rotation_y * weapon_sway_intensity * 0.5
	var vertical_sway = camera_rotation_x * weapon_sway_intensity * 0.2
	
	var target_sway = horizontal_sway + vertical_sway
	var max_sway_angle = deg_to_rad(15.0)
	target_sway = clamp(target_sway, -max_sway_angle, max_sway_angle)
	
	weapon_sway_angle = lerp(weapon_sway_angle, target_sway, delta * weapon_sway_speed)
	
	var position_sway_x = -weapon_sway_angle * 10.0
	weapon_target_position.x = weapon_original_position.x + position_sway_x

func process_weapon_tilt(delta: float) -> void:
	if not is_moving:
		weapon_tilt_amount = lerp(weapon_tilt_amount, 0.0, delta * 8.0)
		return
	
	var input_dir = Input.get_vector("A", "D", "W", "S")
	var target_tilt = -input_dir.x * 6.0
	
	if is_sprinting:
		target_tilt *= 1.8
	elif is_crouching:
		target_tilt *= 0.5
	
	weapon_tilt_amount = lerp(weapon_tilt_amount, target_tilt, delta * 10.0)

func process_weapon_lower_raise(delta: float) -> void:
	if is_weapon_lowered:
		weapon_lower_timer += delta
		if weapon_lower_timer > 0.5 and not is_weapon_switching:
			raise_weapon()
	else:
		weapon_target_position = weapon_target_position.lerp(weapon_original_position, delta * weapon_raise_speed)

func update_weapon_position(delta: float) -> void:
	var current_gun = get_gun2d()
	if not current_gun:
		return
	
	var interpolation_speed = 8.0
	if is_firing:
		interpolation_speed = 15.0
	elif is_sprinting:
		interpolation_speed = 6.0
	elif not is_moving:
		interpolation_speed = 4.0
	
	weapon_current_position = weapon_current_position.lerp(weapon_target_position, delta * interpolation_speed)
	current_gun.position = weapon_current_position
	
	var total_rotation = weapon_sway_angle + deg_to_rad(weapon_tilt_amount)
	current_gun.rotation = total_rotation
	
	var max_offset = Vector2(30.0, 40.0)
	current_gun.position.x = clamp(current_gun.position.x, idle_original_position.x - max_offset.x, idle_original_position.x + max_offset.x)
	current_gun.position.y = clamp(current_gun.position.y, idle_original_position.y - max_offset.y, idle_original_position.y + max_offset.y + weapon_lower_amount)

func lower_weapon() -> void:
	if is_weapon_lowered:
		return
	is_weapon_lowered = true
	weapon_lower_timer = 0.0
	weapon_target_position.y = weapon_original_position.y + weapon_lower_amount

func raise_weapon() -> void:
	is_weapon_lowered = false
	weapon_target_position = weapon_original_position

func trigger_weapon_switch_effect() -> void:
	if not gun2d:
		return
	
	var flash_tween = get_tree().create_tween()
	flash_tween.tween_property(gun2d, "modulate", Color(1.5, 1.5, 1.5, 1.0), 0.05)
	flash_tween.tween_property(gun2d, "modulate", Color.WHITE, 0.1)
	
	var target_scale = weapon_original_scale * 1.1
	gun2d.scale = target_scale
	var scale_tween = get_tree().create_tween()
	scale_tween.tween_property(gun2d, "scale", weapon_original_scale, 0.2).set_ease(Tween.EASE_OUT)
	
	add_camera_shake(0.1)

func trigger_fire_effect() -> void:
	if not gun2d or not is_firing:
		return
	
	var kickback = Vector2(0, -5.0)
	var recoil = Vector2(randf_range(-2.0, 2.0), randf_range(-8.0, -12.0))
	weapon_target_position += kickback + recoil
	var recoil_rotation = deg_to_rad(randf_range(-3.0, 3.0))
	gun2d.rotation += recoil_rotation

func play_temporary_animation(animation_name: String, duration: float = -1, return_to: String = "idle") -> void:
	if not gun2d or not gun2d.sprite_frames:
		return
	
	var previous_animation = current_animation
	var previous_priority = current_priority
	
	if duration < 0 and animation_auto_return.has(animation_name):
		duration = animation_auto_return[animation_name]["duration"]
	elif duration < 0:
		duration = 0.3
	
	var full_anim_name = get_full_animation_name(animation_name)
	
	if not gun2d.sprite_frames.has_animation(full_anim_name):
		return
	
	var is_high_priority = animation_name in ["melee", "kick", "shoot"]
	
	if is_high_priority:
		for anim in active_temporary_animations.keys():
			var timer = active_temporary_animations[anim]
			if timer and timer.timeout.is_connected(_on_temporary_animation_end):
				timer.timeout.disconnect(_on_temporary_animation_end)
		active_temporary_animations.clear()
		
		if current_animation != "":
			previous_animation = current_animation
			previous_priority = current_priority
	
	gun2d.play(full_anim_name)
	current_animation = full_anim_name
	
	var temp_priority = 80
	if animation_auto_return.has(animation_name):
		temp_priority = animation_priorities.get(animation_name, 80)
	
	if animation_name in ["melee", "kick"]:
		temp_priority = 95
	
	current_priority = temp_priority
	
	if active_temporary_animations.has(animation_name):
		var old_timer = active_temporary_animations[animation_name]
		if old_timer and old_timer.timeout.is_connected(_on_temporary_animation_end):
			old_timer.timeout.disconnect(_on_temporary_animation_end)
		active_temporary_animations.erase(animation_name)
	
	var timer = get_tree().create_timer(duration)
	var return_target = return_to
	if return_target == "previous" and previous_animation:
		return_target = previous_animation
	
	timer.timeout.connect(func():
		_on_temporary_animation_end(animation_name, return_target, previous_priority)
	, CONNECT_ONE_SHOT)
	
	active_temporary_animations[animation_name] = timer
	
	if gun2d:
		gun2d.visible = true

func _on_temporary_animation_end(animation_name: String, return_to: String, previous_priority: int) -> void:
	active_temporary_animations.erase(animation_name)
	current_priority = previous_priority
	
	match return_to:
		"idle":
			play_state_animation(idle_animation, animation_priorities["idle"])
		"previous":
			if current_animation != "":
				reset_to_state_animation()
			else:
				play_state_animation(idle_animation, animation_priorities["idle"])
		_:
			play_state_animation(return_to, animation_priorities.get(return_to, 40))
	
	weapon_target_position = weapon_original_position

func get_gun2d() -> AnimatedSprite2D:
	if gun2d and is_instance_valid(gun2d):
		return gun2d
	
	# Método 1: Buscar por grupo (más rápido y confiable)
	var group_nodes = get_tree().get_nodes_in_group("WeaponSprite")
	for node in group_nodes:
		if node is AnimatedSprite2D and is_instance_valid(node):
			gun2d = node
			print("✅ gun2d encontrado por grupo: ", node.name)
			return gun2d
	
	# Método 2: Buscar en player_node (fallback)
	if player_node and is_instance_valid(player_node):
		var found = player_node.get_node_or_null("PlayerUI/GunBase/Gun")
		if found and found is AnimatedSprite2D:
			gun2d = found
			found.add_to_group("WeaponSprite")
			print("✅ gun2d encontrado en PlayerUI/GunBase/Gun y añadido al grupo")
			return gun2d
	
	return null

func force_return_to_idle_immediate() -> void:
	print("🔄 WeaponVisuals: Forzando retorno inmediato a idle")
	
	if _is_recovering:
		print("   ⚠️ Ya en recuperación")
		return
	
	_is_recovering = true
	
	for anim_name in active_temporary_animations.keys():
		var timer = active_temporary_animations[anim_name]
		if timer and timer.timeout.is_connected(_on_temporary_animation_end):
			timer.timeout.disconnect(_on_temporary_animation_end)
	
	active_temporary_animations.clear()
	is_kicking = false
	is_melee_attacking = false
	is_firing = false
	is_reloading = false
	is_manual_action = false
	is_weapon_switching = false
	is_dashing = false
	current_priority = 0
	is_transitioning = false
	is_transitioning_weapon = false
	
	var current_gun = get_gun2d()
	if not current_gun:
		print("   ⚠️ No se pudo obtener gun2d")
		_is_recovering = false
		return
	
	current_gun.visible = true
	current_gun.modulate = Color.WHITE
	current_gun.scale = weapon_original_scale
	
	if kick2d and is_instance_valid(kick2d):
		kick2d.visible = false
		kick2d.stop()
	
	var weapon_base = "fists"
	if weapon_manager and weapon_manager.current_weapon_name and weapon_manager.current_weapon_name != "":
		weapon_base = weapon_manager.current_weapon_name
	
	var idle_anim = weapon_base + "_idle"
	if not current_gun.sprite_frames.has_animation(idle_anim):
		idle_anim = "fists_idle"
	
	if current_gun.sprite_frames.has_animation(idle_anim):
		current_gun.play(idle_anim)
		current_animation = idle_anim
		print("   ✅ Reproduciendo: ", idle_anim)
	else:
		for anim in current_gun.sprite_frames.get_animation_names():
			if anim.ends_with("_idle"):
				current_gun.play(anim)
				current_animation = anim
				print("   ✅ Fallback: ", anim)
				break
	
	weapon_target_position = weapon_original_position
	weapon_current_position = weapon_original_position
	current_gun.position = weapon_original_position
	current_gun.rotation = 0
	
	_is_recovering = false

func _find_node_by_name(node: Node, name: String) -> Node:
	for child in node.get_children():
		if child.name == name and not child.is_queued_for_deletion():
			return child
		var found = _find_node_by_name(child, name)
		if found:
			return found
	return null

func force_return_to_idle() -> void:
	for anim_name in active_temporary_animations.keys():
		var timer = active_temporary_animations[anim_name]
		if timer and timer.timeout.is_connected(_on_temporary_animation_end):
			timer.timeout.disconnect(_on_temporary_animation_end)
	
	active_temporary_animations.clear()
	
	is_kicking = false
	is_melee_attacking = false
	is_firing = false
	is_reloading = false
	is_manual_action = false
	is_weapon_switching = false
	current_priority = 0
	
	var current_gun = get_gun2d()
	
	if current_gun:
		current_gun.visible = true
		current_gun.modulate = Color.WHITE
		current_gun.scale = weapon_original_scale
	
	if kick2d:
		kick2d.visible = false
		kick2d.stop()
	
	var idle_full_name = get_full_animation_name(idle_animation)
	if current_gun and current_gun.sprite_frames and current_gun.sprite_frames.has_animation(idle_full_name):
		current_gun.play(idle_full_name)
		current_animation = idle_full_name
	
	weapon_target_position = weapon_original_position
	weapon_current_position = weapon_original_position
	if current_gun:
		current_gun.position = weapon_original_position
		current_gun.rotation = 0

func play_kick_animation(kick_type: String) -> void:
	if not kick2d or not gun2d:
		return
	
	is_kicking = true
	
	play_temporary_animation("kick", 0.55, "idle")
	
	kick2d.visible = true
	var effect_anim = get_kick_effect_animation_name(kick_type)
	if kick2d.sprite_frames and kick2d.sprite_frames.has_animation(effect_anim):
		kick2d.play(effect_anim)
	else:
		kick2d.play("kick")
	
	var weapon_anim = get_weapon_kick_animation_name(kick_type)
	if gun2d.sprite_frames and gun2d.sprite_frames.has_animation(weapon_anim):
		gun2d.play(weapon_anim)
	else:
		var idle_anim = get_full_animation_name(idle_animation)
		if gun2d.sprite_frames and gun2d.sprite_frames.has_animation(idle_anim):
			gun2d.play(idle_anim)
		gun2d.visible = true
	
	if not kick2d.animation_finished.is_connected(_on_kick_animation_finished):
		kick2d.animation_finished.connect(_on_kick_animation_finished)
	
	get_tree().create_timer(0.6).timeout.connect(_on_kick_timeout, CONNECT_ONE_SHOT)

func _on_kick_timeout() -> void:
	if is_kicking:
		_on_kick_animation_finished()

func get_weapon_kick_animation_name(kick_type: String) -> String:
	var base_name = weapon_manager.current_weapon_name if weapon_manager else "pistol"
	match kick_type:
		"weapon_kick", "kick":
			return base_name + "_kick"
		"weapon_slide_kick", "slide_kick":
			return base_name + "_slide_kick"
		"weapon_air_kick", "air_kick":
			return base_name + "_air_kick"
		_:
			return base_name + "_kick"

func get_kick_effect_animation_name(kick_type: String) -> String:
	match kick_type:
		"weapon_kick", "kick":
			return "kick"
		"weapon_slide_kick", "slide_kick":
			return "slide_kick"
		"weapon_air_kick", "air_kick":
			return "air_kick"
		_:
			return "kick"

func _on_kick_animation_finished() -> void:
	if kick2d:
		kick2d.visible = false
		kick2d.stop()
	if gun2d:
		gun2d.visible = true
	is_kicking = false

func trigger_temporary_animation(animation_type: String, duration: float = 0.2) -> void:
	match animation_type:
		"shoot":
			if enable_state_animations:
				play_temporary_animation("shoot", duration, "idle")
		"reload":
			if enable_state_animations:
				play_temporary_animation("reload", duration, "idle")
		"melee":
			if enable_state_animations:
				play_temporary_animation("melee", duration, "idle")

func force_animation(animation_name: String, priority: int = 100) -> void:
	if not gun2d or not gun2d.sprite_frames:
		return
	
	var full_anim_name = get_full_animation_name(animation_name)
	
	if not gun2d.sprite_frames.has_animation(full_anim_name):
		if not gun2d.sprite_frames.has_animation(animation_name):
			return
		full_anim_name = animation_name
	
	for anim_name in active_temporary_animations.keys():
		var timer = active_temporary_animations[anim_name]
		if timer and timer.timeout.is_connected(_on_temporary_animation_end):
			timer.timeout.disconnect(_on_temporary_animation_end)
	active_temporary_animations.clear()
	
	current_priority = priority
	current_animation = full_anim_name
	gun2d.play(full_anim_name)
	weapon_animation_changed.emit(full_anim_name)

func reset_to_state_animation() -> void:
	print("🎬 reset_to_state_animation llamado")
	
	for anim_name in active_temporary_animations.keys():
		var timer = active_temporary_animations[anim_name]
		if timer and timer.timeout.is_connected(_on_temporary_animation_end):
			timer.timeout.disconnect(_on_temporary_animation_end)
	active_temporary_animations.clear()
	
	is_kicking = false
	is_melee_attacking = false
	is_firing = false
	is_reloading = false
	is_manual_action = false
	is_weapon_switching = false
	current_priority = 0
	
	force_return_to_idle_immediate()

func emergency_reset_animations() -> void:
	for anim_name in active_temporary_animations.keys():
		var timer = active_temporary_animations[anim_name]
		if timer and timer.timeout.is_connected(_on_temporary_animation_end):
			timer.timeout.disconnect(_on_temporary_animation_end)
	active_temporary_animations.clear()
	
	is_kicking = false
	is_melee_attacking = false
	is_firing = false
	is_reloading = false
	is_manual_action = false
	is_weapon_switching = false
	is_dashing = false
	current_priority = 0
	is_transitioning = false
	
	if gun2d:
		gun2d.visible = true
		gun2d.modulate = Color.WHITE
		gun2d.scale = weapon_original_scale
	
	if kick2d:
		kick2d.visible = false
		kick2d.stop()
	
	var idle_full_name = get_full_animation_name(idle_animation)
	if gun2d and gun2d.sprite_frames and gun2d.sprite_frames.has_animation(idle_full_name):
		gun2d.play(idle_full_name)
		current_animation = idle_full_name
	
	weapon_target_position = weapon_original_position
	weapon_current_position = weapon_original_position
	gun2d.position = weapon_original_position
	gun2d.rotation = 0

func _on_movement_state_changed(moving: bool) -> void:
	is_moving = moving
	if moving and just_landed:
		just_landed = false

func _on_sprint_state_changed(sprinting: bool) -> void:
	is_sprinting = sprinting

func _on_crouch_state_changed(crouching: bool) -> void:
	is_crouching = crouching

func _on_dash_state_changed(dashing: bool) -> void:
	is_dashing = dashing
	if dashing and enable_state_animations:
		play_temporary_animation("dash", 0.3, "idle")

func _on_air_state_changed(in_air: bool) -> void:
	var was_in_air = is_in_air
	is_in_air = in_air
	
	if was_in_air and not in_air and movement_controller and movement_controller.is_on_floor():
		just_landed = true
		landing_timer = 0.5
		is_falling = false
		if enable_state_animations:
			play_temporary_animation("landing", 0.4, "idle")

func _on_swimming_state_changed(swimming: bool) -> void:
	is_swimming = swimming

func _on_player_died() -> void:
	is_dead = true
	if enable_state_animations:
		play_state_animation(death_animation, animation_priorities["death"])

func _on_weapon_fired(slot: int, current_ammo: int, max_ammo: int) -> void:
	trigger_fire_effect()
	play_temporary_animation("shoot", 0.88, "idle")

func _on_weapon_reloaded(slot: int) -> void:
	play_temporary_animation("reload", 0.8, "idle")

func _on_weapon_changed(slot: int, weapon_data: Dictionary) -> void:
	trigger_weapon_switch_effect()
	
	var current_gun = null
	if player_node and player_node.has_node("PlayerUI/GunBase/Gun"):
		current_gun = player_node.get_node("PlayerUI/GunBase/Gun")
	
	var new_weapon_name = weapon_data.get("animation_base", "pistol")
	var is_melee = weapon_data.get("is_melee", false) or weapon_data.get("weapon_category") == "melee"
	
	current_weapon_is_melee = is_melee
	
	is_transitioning_weapon = true
	
	if current_gun and current_gun.sprite_frames:
		var transition_anim = ""
		if is_melee:
			transition_anim = "fists_draw"
		else:
			transition_anim = new_weapon_name + "_draw"
		
		if current_gun.sprite_frames.has_animation(transition_anim):
			current_gun.play(transition_anim)
			print("🎬 Transición de arma: ", transition_anim)
			await get_tree().create_timer(0.3).timeout
		else:
			await get_tree().process_frame
	else:
		await get_tree().process_frame
	
	is_transitioning_weapon = false
	
	weapon_original_position = get_weapon_position(new_weapon_name)
	weapon_target_position = weapon_original_position
	idle_original_position = weapon_original_position
	
	change_sight(new_weapon_name)
	show_weapon_logo(new_weapon_name)
	
	if current_gun and current_gun.sprite_frames:
		var idle_anim = new_weapon_name + "_idle"
		if current_gun.sprite_frames.has_animation(idle_anim):
			current_gun.play(idle_anim)
			current_animation = idle_anim
	
	print("🔄 Arma cambiada a: ", new_weapon_name, " - Nueva posición: ", weapon_original_position)

func add_camera_shake(trauma: float) -> void:
	if player_node and player_node.has_method("add_camera_shake"):
		player_node.add_camera_shake(trauma)

func set_melee_attacking(attacking: bool) -> void:
	print("🔧 set_melee_attacking: ", attacking, " (anterior: ", is_melee_attacking, ")")
	is_melee_attacking = attacking
	
	if not attacking:
		print("   ➕ Ataque terminado, restaurando idle...")
		force_return_to_idle_immediate()

func is_melee_attacking_conflict() -> bool:
	return is_melee_attacking or (current_animation and "melee" in current_animation)

func set_kicking(kicking: bool) -> void:
	is_kicking = kicking

func set_weapon_switching(switching: bool) -> void:
	is_weapon_switching = switching

func update_weapon_sprite(weapon_data: Dictionary) -> void:
	if not gun2d or not weapon_data:
		return
	
	var animation_base = weapon_data.get("animation_base", "pistol")
	var idle_anim = animation_base + "_idle"
	if gun2d.sprite_frames and gun2d.sprite_frames.has_animation(idle_anim):
		gun2d.play(idle_anim)
		current_animation = idle_anim

func find_correct_idle_animation(gun: AnimatedSprite2D) -> String:
	if not gun or not gun.sprite_frames:
		return ""
	
	var weapon_base = "fists"
	if weapon_manager and weapon_manager.current_weapon_name and weapon_manager.current_weapon_name != "":
		weapon_base = weapon_manager.current_weapon_name
	elif weapon_manager and weapon_manager.current_weapon and not weapon_manager.current_weapon.is_empty():
		weapon_base = weapon_manager.current_weapon.get("animation_base", "fists")
	
	var state_prefix = get_movement_state_prefix()
	
	var possible_idles = [
		weapon_base + "_" + state_prefix + "_idle",
		weapon_base + "_idle",
		"fists_idle",
		"idle"
	]
	
	for idle_name in possible_idles:
		if gun.sprite_frames.has_animation(idle_name):
			print("   ✅ Encontrada animación idle: ", idle_name)
			return idle_name
	
	for anim in gun.sprite_frames.get_animation_names():
		if anim.ends_with("_idle"):
			print("   ✅ Fallback encontrado: ", anim)
			return anim
	
	return ""

func debug_kick_state() -> void:
	print("=== 🦵 DEBUG KICK STATE ===")
	print("is_kicking: ", is_kicking)
	print("kick2d visible: ", kick2d.visible if kick2d else "no kick2d")
	print("gun2d visible: ", gun2d.visible if gun2d else "no gun2d")
	print("current_animation: ", current_animation)
	print("current_priority: ", current_priority)
	print("is_transitioning: ", is_transitioning)

func debug_animation_state() -> void:
	print("=== 🎬 WEAPON VISUALS DEBUG ===")
	print("current_animation: ", current_animation)
	print("current_priority: ", current_priority)
	print("is_melee_attacking: ", is_melee_attacking)
	print("is_kicking: ", is_kicking)
	print("is_moving: ", is_moving)
	print("active_temporary_animations: ", active_temporary_animations.keys())
	print("is_transitioning: ", is_transitioning)
	print("================================")
