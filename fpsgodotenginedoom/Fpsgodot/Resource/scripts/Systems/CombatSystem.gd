extends Node
class_name CombatSystem

# Señales
signal melee_attack_performed(attack_type: String, damage: int)
signal kick_performed(kick_type: String, damage: int)
signal combo_updated(combo_count: int)
signal finishing_move_performed(move_name: String)
signal stamina_used(amount: float)
signal enemy_killed(enemy_type: String, experience: int)

# Configuración de debug
const DEBUG_MODE: bool = false  # Cambiar a false en producción

# Enums para tipado fuerte
enum AttackCategory { JAB, HOOK, UPPERCUT, BACKHAND, CHARGED }
enum KickCategory { NORMAL, SLIDE, AIR, AIR_DOWN }

# Referencias a nodos
var player_node: CharacterBody3D
var weapon_manager: WeaponManager
var movement_controller: MovementController
var weapon_visuals: WeaponVisuals
var head: Node3D
var camera: Camera3D
var hitbox: RayCast3D
var gun2d: AnimatedSprite2D
var kick2d: AnimatedSprite2D
var bloodanim: Node
var healing_manager: HealingManager
var particle_pool: Node = null
var combat_effects: CombatEffects

# Estado del sistema
var ultra_low_mode: bool = false
var combat_quality: int = 0
var has_executed_charged_attack: bool = false
var is_melee_attacking: bool = false
var is_kicking: bool = false
var can_melee_attack: bool = true
var can_kick: bool = true
var is_charging_attack: bool = false
var is_performing_glory_kill: bool = false
var glory_kill_target: Node = null
var original_camera_fov: float = 0.0
var player_ui: CanvasLayer = null
var original_ui_visibility: bool = true

# Timers y tiempo
var charge_time: float = 0.0
var melee_cooldown_timer: float = 0.0
var kick_cooldown_timer: float = 0.0
var melee_combo_timer: float = 0.0
var temporary_multiplier_timer: float = 0.0
var last_subtitle_time: float = 0.0
var last_attack_time: float = 0.0

# Variables de ataque actual
var current_attack_type: String = ""
var current_attack_duration: float = 0.0
var current_attack_progress: float = 0.0
var current_kick_type: String = ""
var current_kick_duration: float = 0.0
var current_kick_progress: float = 0.0

# Combos
var melee_combo_count: int = 0
var melee_combo_chain: Array[String] = []
var last_melee_attack: String = ""
var current_left_index: int = 0
var current_right_index: int = 0
var last_attack_side: String = ""

# Multiplicadores
var temporary_damage_multiplier: float = 1.0
var is_temporary_multiplier_active: bool = false
var charge_multiplier: float = 1.0

# Propiedades exportadas
@export var base_melee_damage: int = 1
@export var base_kick_damage: int = 3
@export var critical_chance: float = 0.05
@export var critical_multiplier: float = 2.0
@export var air_kick_max_vertical_dash: float = 0.0
@export var air_kick_down_vertical_force: float = -0.5
@export var max_charge_time: float = 1.5
@export var melee_cooldown: float = 0.3
@export var kick_cooldown: float = 0.8
@export var melee_combo_window: float = 1.5
@export var max_combo_count: int = 10
@export var subtitle_cooldown: float = 0.5

# Secuencias de ataque tipadas
var left_attack_sequence: Array[String] = ["left_jab", "left_hook", "left_uppercut", "left_backhand"]
var right_attack_sequence: Array[String] = ["right_jab", "right_hook", "right_uppercut", "right_backhand"]

# Kick properties
@export var air_kick_dash_force: float = 13.0
@export var air_kick_dash_duration: float = 0.2
@export var air_kick_cooldown: float = 1.5
var can_air_kick: bool = true

@export var slide_kick_duration: float = 0.8
@export var slide_kick_speed_multiplier: float = 2.5
@export var slide_kick_cooldown: float = 2.0
var can_slide_kick: bool = true

# Glory kill properties
@export var glory_kill_range: float = 2.5
@export var glory_kill_threshold: float = 0.25
@export var glory_kill_camera_zoom: float = 55.0
@export var glory_kill_duration: float = 1.2

# Recursos precargados
var decal_scene: PackedScene = preload("res://Resource/scenes/decal/bullet_decal.tscn")
var blood_scene: PackedScene

# Caché de objetos
var _camera_tween: Tween = null
var _is_exiting: bool = false
var _enemies_cache: Array[Node] = []
var _enemies_cache_time: float = 0.0
var _cached_attack_data: Dictionary = {}
var _attack_data_cache_time: float = 0.0

# Configuración de efectos de cámara (constante para evitar recreación)
const PUNCH_CONFIG: Dictionary[String, Dictionary] = {
	"jab": {
		"intensity": 0.25,
		"duration": 0.18,
		"shake": 0.15
	},
	"hook": {
		"intensity": 0.25,
		"duration": 0.18,
		"shake": 0.15
	},
	"uppercut": {
		"intensity": 0.20,
		"duration": 0.18,
		"shake": 0.15
	},
	"backhand": {
		"intensity": 0.25,
		"duration": 0.18,
		"shake": 0.15
	},
	"charged": {
		"intensity": 0.25,
		"duration": 0.18,
		"shake": 0.15
	}
}

# ==================== CICLO DE VIDA ====================

func _exit_tree() -> void:
	_is_exiting = true
	_cleanup_tweens()
	_disconnect_signals()
	_cleanup_timers()

func _cleanup_tweens() -> void:
	if _camera_tween and _camera_tween.is_valid():
		_camera_tween.kill()
		_camera_tween = null

func _disconnect_signals() -> void:
	if weapon_visuals and weapon_visuals.weapon_animation_changed.is_connected(_on_weapon_visuals_animation_changed):
		weapon_visuals.weapon_animation_changed.disconnect(_on_weapon_visuals_animation_changed)
	
	if kick2d and kick2d.animation_finished.is_connected(_on_kick_animation_finished):
		kick2d.animation_finished.disconnect(_on_kick_animation_finished)

func _cleanup_timers() -> void:
	# Los timers se limpiarán automáticamente al salir del árbol
	pass

# ==================== INICIALIZACIÓN ====================

func initialize(player: CharacterBody3D) -> void:
	if not player:
		printerr("CombatSystem: Player es null")
		return
	
	player_node = player
	_initialize_references()
	_initialize_components()
	_log_if_debug("✅ CombatSystem inicializado")

func _initialize_references() -> void:
	head = player_node.get_node("Head") if player_node.has_node("Head") else null
	camera = player_node.get_node("Head/Camera3D") if player_node.has_node("Head/Camera3D") else null
	
	if player_node.has_node("Head/Camera3D/HitBox"):
		hitbox = player_node.get_node("Head/Camera3D/HitBox")
		_configure_hitbox()
	else:
		printerr("CombatSystem: No se encontró HitBox")
	
	weapon_manager = player_node.get_node("WeaponManager") if player_node.has_node("WeaponManager") else null
	movement_controller = player_node.get_node("MovementController") if player_node.has_node("MovementController") else null
	
	if player_node.has_node("WeaponVisuals"):
		weapon_visuals = player_node.get_node("WeaponVisuals")
		if weapon_visuals and weapon_visuals.has_signal("weapon_animation_changed"):
			weapon_visuals.weapon_animation_changed.connect(_on_weapon_visuals_animation_changed)
	
	gun2d = player_node.gun2d if player_node.has_node("PlayerUI/GunBase/Gun") else null
	
	if player_node.has_node("PlayerUI/GunBase/KickAnimations"):
		kick2d = player_node.get_node("PlayerUI/GunBase/KickAnimations")
		setup_kick_animations()
	elif player_node.has_node("KickAnimations"):
		kick2d = player_node.get_node("KickAnimations")
		setup_kick_animations()
	
	bloodanim = player_node.get_node("ScreenBlood") if player_node.has_node("ScreenBlood") else null
	healing_manager = player_node.get_node("HealingManager") if player_node.has_node("HealingManager") else null
	
	particle_pool = get_node("/root/ParticlePool")

func _initialize_components() -> void:
	if healing_manager:
		_log_if_debug("✅ CombatSystem conectado con HealingManager")
	
	if particle_pool:
		_log_if_debug("✅ CombatSystem: ParticlePool conectado correctamente")
	else:
		printerr("⚠️ CombatSystem: ParticlePool no encontrado")
	
	combat_effects = CombatEffects.new()
	combat_effects.initialize(self)
	add_child(combat_effects)
	_log_if_debug("✅ CombatEffects inicializado")

func _configure_hitbox() -> void:
	if not hitbox:
		return
	
	hitbox.enabled = true
	hitbox.hit_from_inside = true
	if player_node:
		hitbox.add_exception(player_node)
	
	hitbox.target_position = Vector3(0, 0, -2.2)
	_log_if_debug("✅ HitBox configurado - Distancia: 2.2")

# ==================== SISTEMA DE KICK ====================

func setup_kick_animations() -> void:
	if not kick2d:
		printerr("kick2d es null en setup_kick_animations")
		return
	
	kick2d.visible = false
	kick2d.z_index = 1
	
	if kick2d.sprite_frames and DEBUG_MODE:
		var animations: Array[String] = kick2d.sprite_frames.get_animation_names()
		_log_if_debug("📁 Animaciones disponibles en kick2d: " + str(animations))
	
	if kick2d.animation_finished.is_connected(_on_kick_animation_finished):
		kick2d.animation_finished.disconnect(_on_kick_animation_finished)
	
	kick2d.animation_finished.connect(_on_kick_animation_finished)

func _on_kick_animation_finished() -> void:
	_log_if_debug("🎬 Animación de patada COMPLETADA")
	
	if not is_kicking:
		return
	
	if kick2d:
		kick2d.visible = false
		kick2d.stop()
	
	if gun2d:
		gun2d.visible = true
	
	if player_node and player_node.has_meta("air_dash_active"):
		player_node.set_meta("air_dash_active", false)
	
	is_kicking = false

func _on_weapon_visuals_animation_changed(animation_name: String) -> void:
	if DEBUG_MODE and "melee" in animation_name:
		_log_if_debug("🎬 WeaponVisuals reproduciendo melee: " + animation_name)

# ==================== PROCESAMIENTO PRINCIPAL ====================

func process_combat(delta: float) -> void:
	if is_melee_attacking:
		_process_melee_attack_state(delta)
	if is_kicking:
		_process_kick_state(delta)
	if not can_melee_attack:
		_process_melee_cooldown(delta)
	if not can_kick:
		_process_kick_cooldown(delta)
	if is_charging_attack:
		_process_charged_attack_state(delta)
	
	_process_combo_timer(delta)
	_process_temporary_multiplier(delta)

func _process_melee_attack_state(delta: float) -> void:
	current_attack_progress += delta
	
	if current_attack_progress >= current_attack_duration:
		_log_if_debug("✅ Ataque melee completado")
		is_melee_attacking = false
		current_attack_type = ""
		can_melee_attack = true
		
		if has_executed_charged_attack:
			has_executed_charged_attack = false
			_log_if_debug("🔄 Estado de ataque cargado reseteado")

func _process_kick_state(delta: float) -> void:
	current_kick_progress += delta
	
	if player_node and player_node.has_meta("air_dash_active") and player_node.get_meta("air_dash_active") == true:
		var current_time: float = Time.get_unix_time_from_system()
		var end_time: float = player_node.get_meta("air_dash_end_time")
		
		if current_time < end_time:
			var direction: Vector3 = player_node.get_meta("air_dash_direction")
			var force: float = player_node.get_meta("air_dash_force") * 0.7
			player_node.velocity += direction * force * delta * 60.0
		else:
			player_node.set_meta("air_dash_active", false)
	
	if current_kick_progress > 3.0:
		printerr("⚠️ Fallback: Patada terminada por timeout")
		_on_kick_animation_finished()

func _process_melee_cooldown(delta: float) -> void:
	melee_cooldown_timer -= delta
	if melee_cooldown_timer <= 0.0:
		can_melee_attack = true
		melee_cooldown_timer = 0.0

func _process_kick_cooldown(delta: float) -> void:
	kick_cooldown_timer -= delta
	if kick_cooldown_timer <= 0.0:
		can_kick = true
		kick_cooldown_timer = 0.0

func _process_combo_timer(delta: float) -> void:
	if melee_combo_count > 0:
		melee_combo_timer -= delta
		if melee_combo_timer <= 0.0:
			reset_combo()

func _process_temporary_multiplier(delta: float) -> void:
	if is_temporary_multiplier_active:
		temporary_multiplier_timer -= delta
		if temporary_multiplier_timer <= 0.0:
			temporary_damage_multiplier = 1.0
			is_temporary_multiplier_active = false

func _process_charged_attack_state(delta: float) -> void:
	charge_time += delta
	charge_time = min(charge_time, max_charge_time)
	_show_charge_effect(charge_time / max_charge_time)

# ==================== ATAQUES MELEE ====================

func try_melee_attack(side: String) -> bool:
	if is_melee_attacking or not can_melee_attack or is_kicking:
		return false
	
	if weapon_visuals and weapon_visuals.is_melee_attacking:
		weapon_visuals.is_melee_attacking = false
		weapon_visuals.force_return_to_idle()
	
	var attack_type: String = ""
	if side == "left":
		attack_type = left_attack_sequence[current_left_index]
		current_left_index = (current_left_index + 1) % left_attack_sequence.size()
		last_attack_side = "left"
	else:
		attack_type = right_attack_sequence[current_right_index]
		current_right_index = (current_right_index + 1) % right_attack_sequence.size()
		last_attack_side = "right"
	
	return _execute_melee_attack(attack_type)

func _execute_melee_attack(attack_type: String, damage_multiplier: float = 1.0) -> bool:
	# Validaciones de estado
	if is_melee_attacking or not can_melee_attack or is_kicking:
		if attack_type == "charged_attack" and has_executed_charged_attack:
			has_executed_charged_attack = false
		return false
	
	# Validación de PlayerState
	if not PlayerState:
		printerr("CombatSystem: PlayerState no disponible")
		return false
	
	var attack_data: Dictionary = _get_melee_attack_data(attack_type)
	if attack_data.is_empty():
		printerr("CombatSystem: Datos de ataque inválidos para: ", attack_type)
		return false
	
	# Verificar stamina
	if PlayerState.stamina < attack_data.get("stamina_cost", 0):
		SubtitleManager.display("¡Sin stamina!", 1.0, null, SubtitleManager.SpeakerType.SYSTEM)
		_log_if_debug("⚠️ Stamina insuficiente para: " + attack_type)
		if attack_type == "charged_attack" and has_executed_charged_attack:
			has_executed_charged_attack = false
		return false
	
	# Limitar combo máximo
	melee_combo_count = mini(melee_combo_count, max_combo_count)
	
	_log_if_debug("👊 Ejecutando ataque melee: " + attack_type)
	
	# Configurar estado
	is_melee_attacking = true
	current_attack_type = attack_type
	current_attack_progress = 0.0
	can_melee_attack = false
	melee_cooldown_timer = melee_cooldown
	
	# Consumir stamina
	var stamina_cost: float = attack_data.get("stamina_cost", 0.0)
	PlayerState.drain_stamina(stamina_cost)
	stamina_used.emit(stamina_cost)
	
	current_attack_duration = attack_data.get("duration", 0.4)
	
	# Calcular daño
	var final_damage: int = attack_data.get("damage", 1)
	if damage_multiplier != 1.0:
		final_damage = int(final_damage * damage_multiplier)
	
	# Golpe crítico
	var was_critical: bool = randf() < critical_chance
	if was_critical:
		final_damage = int(final_damage * critical_multiplier)
	
	# Ejecutar ataque
	_handle_melee_combo(attack_type)
	_play_melee_animation(attack_type)
	_apply_melee_damage_with_hitbox(attack_type, final_damage)
	_play_melee_sound(attack_type)
	
	# Efectos visuales
	var combo_intensity: float = 1.0 + (melee_combo_count * 0.15)
	_apply_punch_camera_effect(_get_attack_category(attack_type), combo_intensity)
	
	melee_attack_performed.emit(attack_type, final_damage)
	
	_log_if_debug("✅ Ataque melee ejecutado: " + attack_type + " - Daño: " + str(final_damage))
	return true

func _get_attack_category(attack_type: String) -> AttackCategory:
	if "hook" in attack_type:
		return AttackCategory.HOOK
	elif "uppercut" in attack_type:
		return AttackCategory.UPPERCUT
	elif "backhand" in attack_type:
		return AttackCategory.BACKHAND
	elif "charged" in attack_type:
		return AttackCategory.CHARGED
	return AttackCategory.JAB

# ==================== DATOS DE ATAQUE CON CACHÉ ====================

func _get_melee_attack_data(attack_type: String) -> Dictionary:
	# Cache por 0.1 segundos para evitar recálculos excesivos
	var current_time: float = Time.get_ticks_msec() / 1000.0
	if current_time - _attack_data_cache_time < 0.1 and _cached_attack_data.has(attack_type):
		return _cached_attack_data[attack_type]
	
	var base_damage: int = base_melee_damage
	if weapon_manager and weapon_manager.has_method("get_total_damage"):
		base_damage = weapon_manager.get_total_damage()
	
	var combo_multiplier: float = 1.0 + (melee_combo_count * 0.15)
	var temp_mult: float = temporary_damage_multiplier if is_temporary_multiplier_active else 1.0
	var doom_style_base: float = base_damage * 1.5 * temp_mult
	
	var result: Dictionary = {}
	match attack_type:
		"left_jab", "right_jab":
			result = {
				"damage": int(doom_style_base * 0.2 * combo_multiplier),
				"duration": 0.3,
				"range": 1.8,
				"stamina_cost": 4
			}
		"left_hook", "right_hook":
			result = {
				"damage": int(doom_style_base * 0.3 * combo_multiplier),
				"duration": 0.4,
				"range": 2.0,
				"stamina_cost": 6
			}
		"left_uppercut", "right_uppercut":
			result = {
				"damage": int(doom_style_base * 0.4 * combo_multiplier),
				"duration": 0.6,
				"range": 1.8,
				"stamina_cost": 12
			}
		"left_backhand", "right_backhand":
			result = {
				"damage": int(doom_style_base * 0.5 * combo_multiplier),
				"duration": 0.5,
				"range": 2.2,
				"stamina_cost": 8
			}
		"charged_attack":
			result = {
				"damage": int(doom_style_base * 0.6 * charge_multiplier),
				"duration": 0.8,
				"range": 2.5,
				"stamina_cost": 20
			}
		_:
			result = {
				"damage": doom_style_base,
				"duration": 0.4,
				"range": 2.0,
				"stamina_cost": 6
			}
	
	_cached_attack_data[attack_type] = result
	_attack_data_cache_time = current_time
	return result

# ==================== DAÑO Y HITBOX ====================

func _apply_melee_damage_with_hitbox(attack_type: String, damage: int) -> void:
	if not hitbox:
		printerr("HitBox no disponible")
		return
	
	if not hitbox.enabled:
		hitbox.enabled = true
	
	var attack_data: Dictionary = _get_melee_attack_data(attack_type)
	var original_target: Vector3 = hitbox.target_position
	hitbox.target_position = Vector3(0, 0, -attack_data.get("range", 1.8))
	
	hitbox.force_raycast_update()
	hitbox.target_position = original_target
	
	if not hitbox.is_colliding():
		_log_if_debug("👊 Golpe al aire")
		_play_melee_sound(attack_type)
		AudioManager.play_melee_attack()
		return
	
	var collider: Node = hitbox.get_collider()
	var hit_point: Vector3 = hitbox.get_collision_point()
	var hit_normal: Vector3 = hitbox.get_collision_normal()
	
	if collider and collider.is_in_group("Enemy"):
		if collider.has_method("take_damage"):
			_log_if_debug("💥 GOLPE MELEE ACERTADO! Daño: " + str(damage))
			collider.take_damage(damage, attack_type)
			
			if combat_effects:
				var is_crit: bool = randf() < critical_chance
				combat_effects.apply_attack_effect(collider, attack_type, melee_combo_count, is_crit)
			
			AudioManager.play_melee_hit()
			_spawn_impact_effect(hit_point, hit_normal, "blood")
			_apply_melee_knockback(collider, attack_type)
			
			if healing_manager:
				healing_manager.on_enemy_hit(damage)
			
			if collider.has_method("is_dead") and collider.is_dead():
				var enemy_type: String = _get_enemy_type(collider)
				var experience: int = _calculate_melee_experience(attack_type)
				_log_if_debug("💀 Enemigo eliminado con melee! Exp: " + str(experience))
				
				if healing_manager:
					healing_manager.on_enemy_killed()
				
				enemy_killed.emit(enemy_type, experience)
		else:
			printerr("El collider es Enemy pero no tiene take_damage")
	
	elif collider and (collider.is_in_group("Environment") or collider is StaticBody3D or collider is CSGShape3D):
		_log_if_debug("🧱 Golpe melee impactó en entorno")
		_play_melee_sound(attack_type)
		AudioManager.play_melee_attack()
		_spawn_impact_effect(hit_point, hit_normal, "spark")

func _get_enemy_type(enemy: Node) -> String:
	if enemy.has_method("get_enemy_type"):
		return enemy.get_enemy_type()
	elif "enemy_type" in enemy:
		return enemy.enemy_type
	return enemy.name

func _apply_melee_knockback(enemy: Node, attack_type: String) -> void:
	if not enemy.has_method("apply_knockback"):
		return
	
	var knockback_force: Vector3 = Vector3.ZERO
	var knockback_strength: float = 0.0
	
	match attack_type:
		"left_uppercut", "right_uppercut":
			knockback_force = Vector3(0, 1, -1) * 2.0
			knockback_strength = 10.0
		"left_backhand", "right_backhand":
			knockback_force = -player_node.global_transform.basis.z * 6.0
			knockback_strength = 8.0
		_:
			knockback_force = -player_node.global_transform.basis.z * 4.0
			knockback_strength = 6.0
	
	enemy.apply_knockback(knockback_force, knockback_strength, player_node)

# ==================== SISTEMA DE PATADAS ====================

func try_kick() -> bool:
	if is_kicking or not can_kick or is_melee_attacking:
		return false
	
	var kick_type: String = _detect_kick_type()
	var kick_data: Dictionary = _get_kick_data(kick_type)
	
	if not PlayerState:
		return false
	
	if PlayerState.stamina < kick_data.get("stamina_cost", 0):
		SubtitleManager.display("¡Sin stamina!", 1.0, null, SubtitleManager.SpeakerType.SYSTEM)
		return false
	
	PlayerState.drain_stamina(kick_data.get("stamina_cost", 0))
	stamina_used.emit(kick_data.get("stamina_cost", 0))
	
	return _execute_kick(kick_type)

func _detect_kick_type() -> String:
	if not head or not is_instance_valid(head):
		return "kick"
	
	if not movement_controller or not movement_controller.is_on_floor():
		var camera_angle: float = head.rotation.x
		if camera_angle > 0.3:
			return "air_kick_down"
		return "air_kick"
	
	if Input.is_action_pressed("sprint") and movement_controller.is_on_floor():
		var input_dir: Vector2 = Input.get_vector("A", "D", "W", "S")
		if input_dir.y < -0.1:
			return "slide_kick"
	
	return "kick"

func _get_kick_data(kick_type: String) -> Dictionary:
	var base_damage: int = base_kick_damage
	var temp_mult: float = temporary_damage_multiplier if is_temporary_multiplier_active else 1.0
	
	match kick_type:
		"kick":
			return {
				"damage": int(base_damage * temp_mult),
				"duration": 0.5,
				"range": 2.2,
				"stamina_cost": 8,
				"dash_force": 0.0,
				"dash_duration": 0.0
			}
		"slide_kick":
			return {
				"damage": int(base_damage * 3.0 * temp_mult),
				"duration": slide_kick_duration,
				"range": 3.5,
				"stamina_cost": 20,
				"dash_force": 15.0,
				"dash_duration": 0.3
			}
		"air_kick":
			return {
				"damage": int(base_damage * 2.0 * temp_mult),
				"duration": 0.6,
				"range": 2.5,
				"stamina_cost": 12,
				"dash_force": air_kick_dash_force,
				"dash_duration": air_kick_dash_duration
			}
		"air_kick_down":
			return {
				"damage": int(base_damage * 2.5 * temp_mult),
				"duration": 0.7,
				"range": 3.0,
				"stamina_cost": 15,
				"dash_force": air_kick_dash_force * 1.2,
				"dash_duration": air_kick_dash_duration
			}
		_:
			return {
				"damage": int(base_damage * temp_mult),
				"duration": 0.5,
				"range": 2.2,
				"stamina_cost": 8,
				"dash_force": 0.0,
				"dash_duration": 0.0
			}

func _execute_kick(kick_type: String) -> bool:
	if is_kicking or not can_kick:
		return false
	
	_log_if_debug("👟 Ejecutando patada: " + kick_type)
	
	is_kicking = true
	current_kick_type = kick_type
	current_kick_progress = 0.0
	can_kick = false
	kick_cooldown_timer = kick_cooldown
	
	var kick_data: Dictionary = _get_kick_data(kick_type)
	current_kick_duration = kick_data.get("duration", 0.5)
	
	_play_kick_animations(kick_type)
	_apply_kick_damage_with_hitbox(kick_type, kick_data.get("damage", 3))
	_play_kick_sound(kick_type)
	add_camera_shake(0.25)
	_apply_kick_movement_effects(kick_type, kick_data)
	kick_performed.emit(kick_type, kick_data.get("damage", 3))
	
	return true

func _play_kick_animations(kick_type: String) -> void:
	if not gun2d or not kick2d:
		printerr("No se pueden reproducir animaciones de patada")
		return
	
	kick2d.visible = true
	var effect_anim: String = _get_kick_effect_animation_name(kick_type)
	if kick2d.sprite_frames and kick2d.sprite_frames.has_animation(effect_anim):
		kick2d.play(effect_anim)
	else:
		kick2d.play("kick")
	
	var weapon_anim: String = _get_weapon_kick_animation_name(kick_type)
	if gun2d.sprite_frames and gun2d.sprite_frames.has_animation(weapon_anim):
		gun2d.play(weapon_anim)
	else:
		gun2d.visible = false

func _get_weapon_kick_animation_name(kick_type: String) -> String:
	var base_name: String = weapon_manager.current_weapon_name if weapon_manager else "fists"
	
	if weapon_manager and weapon_manager.is_melee_mode():
		base_name = "fists"
	
	var suffix: String = ""
	if "slide" in kick_type:
		suffix = "_slide_kick"
	elif "air" in kick_type:
		suffix = "_air_kick"
	else:
		suffix = "_kick"
	
	return base_name + suffix

func _get_kick_effect_animation_name(kick_type: String) -> String:
	if "slide" in kick_type:
		return "slide_kick"
	elif "air" in kick_type:
		return "air_kick"
	return "kick"

func _apply_kick_damage_with_hitbox(kick_type: String, damage: int) -> void:
	if not hitbox:
		return
	
	var kick_data: Dictionary = _get_kick_data(kick_type)
	var original_target: Vector3 = hitbox.target_position
	hitbox.target_position = Vector3(0, 0, -kick_data.get("range", 2.2))
	
	hitbox.force_raycast_update()
	hitbox.target_position = original_target
	
	if not hitbox.is_colliding():
		AudioManager.play_sound("kick_swish")
		return
	
	var collider: Node = hitbox.get_collider()
	var hit_point: Vector3 = hitbox.get_collision_point()
	var hit_normal: Vector3 = hitbox.get_collision_normal()
	
	if collider and collider.is_in_group("Enemy") and collider.has_method("take_damage"):
		var final_damage: int = damage
		if "slide" in kick_type:
			final_damage = int(final_damage * 1.2)
		elif "air" in kick_type:
			final_damage = int(final_damage * 1.1)
		
		collider.take_damage(final_damage, kick_type)
		AudioManager.play_kick_impact()
		_spawn_impact_effect(hit_point, hit_normal, "blood")
		_apply_kick_knockback(collider, kick_type)
		
		if healing_manager:
			healing_manager.on_enemy_hit(final_damage)
		
		if collider.has_method("is_dead") and collider.is_dead():
			var enemy_type: String = _get_enemy_type(collider)
			var experience: int = _calculate_kick_experience(kick_type)
			
			if healing_manager:
				healing_manager.on_enemy_killed()
			
			enemy_killed.emit(enemy_type, experience)

func _apply_kick_knockback(enemy: Node, kick_type: String) -> void:
	if not enemy.has_method("apply_knockback"):
		return
	
	var knockback_force: Vector3 = Vector3.ZERO
	var knockback_strength: float = 0.0
	
	match kick_type:
		"slide_kick":
			knockback_force = -player_node.global_transform.basis.z * 4.0
			knockback_strength = 6.0
		"air_kick":
			knockback_force = -player_node.global_transform.basis.z * 3.0
			knockback_strength = 5.0
		"air_kick_down":
			knockback_force = (-player_node.global_transform.basis.z * 5.0) + Vector3(0, -1.0, 0)
			knockback_strength = 7.0
		_:
			knockback_force = -player_node.global_transform.basis.z * 8.0
			knockback_strength = 10.0
	
	enemy.apply_knockback(knockback_force, knockback_strength, player_node)

func _apply_kick_movement_effects(kick_type: String, kick_data: Dictionary) -> void:
	if "slide" in kick_type and kick_data.get("dash_force", 0.0) > 0:
		var kick_force: Vector3 = -player_node.global_transform.basis.z * kick_data.get("dash_force", 0.0)
		player_node.velocity += kick_force
	
	elif "air" in kick_type and kick_data.get("dash_force", 0.0) > 0:
		if head and is_instance_valid(head):
			var camera_forward: Vector3 = -head.global_transform.basis.z
			camera_forward.y = 0
			camera_forward = camera_forward.normalized()
			
			if "down" in kick_type:
				camera_forward.y = -0.5
				camera_forward = camera_forward.normalized()
			
			var air_dash: Vector3 = camera_forward * kick_data.get("dash_force", 0.0)
			player_node.velocity += air_dash
			_start_air_dash_timer(kick_data.get("dash_duration", 0.2), camera_forward, kick_data.get("dash_force", 0.0))

func _start_air_dash_timer(duration: float, direction: Vector3, force: float) -> void:
	if not player_node:
		return
	
	player_node.set_meta("air_dash_active", true)
	player_node.set_meta("air_dash_direction", direction)
	player_node.set_meta("air_dash_force", force)
	player_node.set_meta("air_dash_end_time", Time.get_unix_time_from_system() + duration)
	
	var timer: SceneTreeTimer = player_node.get_tree().create_timer(duration)
	timer.timeout.connect(
		func(): 
			if player_node and player_node.has_meta("air_dash_active"):
				player_node.set_meta("air_dash_active", false),
		CONNECT_ONE_SHOT
	)

# ==================== ATAQUE CARGADO ====================

func start_charged_attack() -> void:
	if is_charging_attack or is_melee_attacking or is_kicking or has_executed_charged_attack:
		return
	
	is_charging_attack = true
	charge_time = 0.0
	charge_multiplier = 1.0
	_log_if_debug("⚡ Cargando ataque...")

func update_charged_attack(delta: float) -> void:
	if is_charging_attack:
		charge_time += delta
		charge_time = min(charge_time, max_charge_time)
		charge_multiplier = 1.0 + (charge_time / max_charge_time) * 2.0

func execute_charged_attack() -> bool:
	if not is_charging_attack or has_executed_charged_attack:
		return false
	
	has_executed_charged_attack = true
	
	var charge_percent: int = int(charge_time / max_charge_time * 100)
	_log_if_debug("💥 Ataque cargado! Carga: " + str(charge_percent) + "%")
	
	var impulse_force: Vector3 = -player_node.global_transform.basis.z * (10.0 * (charge_time / max_charge_time))
	player_node.velocity += impulse_force
	
	var result: bool = _execute_melee_attack("charged_attack", charge_multiplier)
	
	is_charging_attack = false
	charge_time = 0.0
	charge_multiplier = 1.0
	
	return result

func cancel_charged_attack() -> void:
	if is_charging_attack:
		is_charging_attack = false
		has_executed_charged_attack = false
		charge_time = 0.0
		charge_multiplier = 1.0
		_log_if_debug("⚡ Ataque cargado cancelado")

func force_reset_charged_attack_state() -> void:
	if has_executed_charged_attack:
		has_executed_charged_attack = false
		is_charging_attack = false
		charge_time = 0.0
		charge_multiplier = 1.0
		_log_if_debug("🔄 [FORZADO] Estado de ataque cargado reseteado")

# ==================== SISTEMA DE COMBOS ====================

func _handle_melee_combo(attack_type: String) -> void:
	if melee_combo_timer > 0.0:
		melee_combo_count = mini(melee_combo_count + 1, max_combo_count)
		melee_combo_chain.append(attack_type)
		
		if melee_combo_count >= 2:
			var speed_bonus: float = 1.0 + (melee_combo_count * 0.1)
			var damage_bonus: float = 1.0 + (melee_combo_count * 0.15)
			_set_combo_bonus(speed_bonus, damage_bonus, 2.0)
			_show_combo_effects(melee_combo_count)
	else:
		melee_combo_count = 1
		melee_combo_chain = [attack_type]
	
	melee_combo_timer = melee_combo_window
	last_melee_attack = attack_type
	combo_updated.emit(melee_combo_count)
	_check_special_combos()

func _check_special_combos() -> void:
	if melee_combo_count < 3:
		return
	
	var last_three: Array[String] = melee_combo_chain.slice(-3) if melee_combo_chain.size() >= 3 else melee_combo_chain
	var combo_string: String = "_".join(last_three)
	
	match combo_string:
		"left_jab_right_jab_left_jab", "right_jab_left_jab_right_jab":
			_execute_finishing_move("Combo Rápido", 2.0, 4.0, "head_smash")
		"left_hook_right_hook_left_hook", "right_hook_left_hook_right_hook":
			_execute_finishing_move("Combo Potente", 2.5, 5.0, "body_slam")
		"left_uppercut_right_uppercut_left_uppercut":
			_execute_finishing_move("Combo Devastador", 3.0, 6.0, "ground_pound")

func _execute_finishing_move(move_name: String, damage_multiplier: float, duration: float, animation: String) -> void:
	_log_if_debug("🎯 " + move_name + "! x" + str(damage_multiplier))
	
	SubtitleManager.display(move_name + "! x" + str(damage_multiplier), 3.0, null, SubtitleManager.SpeakerType.PLAYER)
	finishing_move_performed.emit(move_name)
	
	_set_temporary_damage_multiplier(damage_multiplier, duration)
	_play_finishing_animation(animation)
	add_camera_shake(0.8)
	AudioManager.play_sound("finishing_move")
	_execute_area_melee_attack(damage_multiplier)

func _execute_area_melee_attack(damage_multiplier: float) -> void:
	var enemies: Array[Node] = _get_cached_enemies()
	var base_damage: int = base_melee_damage
	if weapon_manager and weapon_manager.has_method("get_total_damage"):
		base_damage = weapon_manager.get_total_damage()
	
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		
		var distance: float = player_node.global_position.distance_to(enemy.global_position)
		if distance <= 4.0 and enemy.has_method("take_damage"):
			var final_damage: int = int(base_damage * damage_multiplier)
			enemy.take_damage(final_damage)
			
			if healing_manager:
				healing_manager.on_enemy_hit(final_damage)
			
			if enemy.has_method("apply_knockback"):
				var knockback_force: Vector3 = (enemy.global_position - player_node.global_position).normalized() * 25.0
				enemy.apply_knockback(knockback_force, 30.0, player_node)

func _get_cached_enemies() -> Array[Node]:
	var current_time: float = Time.get_ticks_msec() / 1000.0
	if current_time - _enemies_cache_time > 0.5:
		_enemies_cache = get_tree().get_nodes_in_group("Enemy")
		_enemies_cache_time = current_time
	return _enemies_cache

func reset_combo() -> void:
	melee_combo_count = 0
	melee_combo_chain.clear()
	current_left_index = 0
	current_right_index = 0
	last_attack_side = ""
	
	if melee_combo_count > 1:
		SubtitleManager.display("Combo perdido", 1.0, null, SubtitleManager.SpeakerType.PLAYER)
		AudioManager.play_sound("combo_lost")
		add_camera_shake(0.1)
	
	combo_updated.emit(0)
	_reset_camera_after_combat()

# ==================== EFECTOS VISUALES ====================

func _apply_punch_camera_effect(category: AttackCategory, intensity_multiplier: float = 1.0) -> void:
	if not player_node or not player_node.has_node("HeadBobManager"):
		return
	
	var headbob: Node = player_node.get_node("HeadBobManager")
	if not headbob:
		return
	
	var config_key: String = ""
	match category:
		AttackCategory.HOOK:
			config_key = "hook"
		AttackCategory.UPPERCUT:
			config_key = "uppercut"
		AttackCategory.BACKHAND:
			config_key = "backhand"
		AttackCategory.CHARGED:
			config_key = "charged"
		_:
			config_key = "jab"
	
	var config: Dictionary = PUNCH_CONFIG.get(config_key, PUNCH_CONFIG["jab"])
	var final_intensity: float = config.get("intensity", 0.25) * intensity_multiplier
	var kickback: Vector3 = Vector3(randf_range(-0.3, 0.3), -0.5, -0.8) * intensity_multiplier
	
	headbob.trigger_kick_headbob(final_intensity, config.get("duration", 0.18), kickback)
	add_camera_shake(config.get("shake", 0.15) * intensity_multiplier)
	_apply_punch_zoom_effect(0.08, 0.92)

func _apply_punch_zoom_effect(duration: float = 0.1, zoom_amount: float = 0.85) -> void:
	if not camera:
		return
	
	_cleanup_tweens()
	_camera_tween = create_tween()
	_camera_tween.set_ease(Tween.EASE_OUT)
	_camera_tween.set_trans(Tween.TRANS_QUART)
	_camera_tween.tween_property(camera, "fov", camera.fov * zoom_amount, duration * 0.3)
	_camera_tween.tween_property(camera, "fov", camera.fov, duration * 0.7)

func add_camera_shake(trauma: float) -> void:
	if player_node and player_node.has_method("add_camera_shake"):
		player_node.add_camera_shake(trauma)

func _reset_camera_after_combat() -> void:
	if player_node and player_node.has_node("HeadBobManager"):
		var headbob: Node = player_node.get_node("HeadBobManager")
		if headbob and headbob.has_method("_reset_camera_completely"):
			headbob._reset_camera_completely()

# ==================== EFECTOS DE PARTÍCULAS ====================

func _spawn_impact_effect(position: Vector3, normal: Vector3, effect_type: String = "spark") -> void:
	if not particle_pool:
		return
	
	var particle_type: String = _get_particle_type(effect_type)
	var direction: Vector3 = normal.normalized()
	particle_pool.spawn(particle_type, position, direction)
	
	if effect_type == "blood":
		var offset: Vector3 = position + Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.3), randf_range(-0.2, 0.2))
		particle_pool.spawn(particle_type, offset, direction)

func _get_particle_type(effect_type: String) -> String:
	match effect_type:
		"blood": return "blood"
		"spark": return "spark"
		"smoke": return "smoke"
		"explosion": return "explosion"
	return "spark"

func spawn_death_effect(position: Vector3, enemy_type: String = "basic") -> void:
	if not particle_pool:
		return
	
	match enemy_type:
		"tank":
			particle_pool.spawn("explosion", position)
			particle_pool.spawn("smoke", position + Vector3(0, 1, 0))
			for i in range(3):
				var offset: Vector3 = Vector3(randf_range(-0.5, 0.5), randf_range(0, 0.5), randf_range(-0.5, 0.5))
				particle_pool.spawn("spark", position + offset)
		"explosive", "grenadier":
			particle_pool.spawn("explosion", position)
			particle_pool.spawn("smoke", position)
		_:
			particle_pool.spawn("blood", position)
			particle_pool.spawn("blood", position + Vector3(0, 0.5, 0))

# ==================== SONIDOS ====================

func _play_melee_sound(attack_type: String) -> void:
	var sound_type: String = attack_type
	if attack_type.begins_with("left_"):
		sound_type = attack_type.replace("left_", "")
	elif attack_type.begins_with("right_"):
		sound_type = attack_type.replace("right_", "")
	
	match sound_type:
		"jab":
			AudioManager.play_attack_sound("jab", melee_combo_count)
		"hook":
			AudioManager.play_attack_sound("hook", melee_combo_count)
		"uppercut":
			AudioManager.play_attack_sound("uppercut", melee_combo_count)
		"backhand":
			AudioManager.play_attack_sound("backhand", melee_combo_count)
		"charged_attack":
			AudioManager.play_attack_sound("charged_attack", melee_combo_count)
		_:
			AudioManager.play_random_variant("melee_attack", 4, -2.0)

func _play_kick_sound(kick_type: String) -> void:
	match kick_type:
		"kick":
			AudioManager.play_attack_sound("kick", 0)
		"slide_kick":
			AudioManager.play_attack_sound("slide_kick", 0)
		"air_kick":
			AudioManager.play_attack_sound("air_kick", 0)
		"air_kick_down":
			AudioManager.play_attack_sound("air_kick_down", 0)
		_:
			AudioManager.play_random_variant("kick", 4, -1.0)

# ==================== EXPERIENCIA ====================

func _calculate_melee_experience(attack_type: String) -> int:
	var base_exp: int = 15
	if "uppercut" in attack_type:
		return base_exp * 2
	elif "backhand" in attack_type:
		return int(base_exp * 1.5)
	return base_exp

func _calculate_kick_experience(kick_type: String) -> int:
	var base_exp: int = 10
	if "slide" in kick_type:
		return base_exp * 2
	elif "air" in kick_type:
		return int(base_exp * 1.5)
	return base_exp

# ==================== ANIMACIONES ====================

func _play_melee_animation(attack_type: String) -> void:
	if not gun2d or not gun2d.sprite_frames:
		if weapon_visuals:
			weapon_visuals.set_melee_attacking(false)
		return
	
	var animation_name: String = ""
	if weapon_visuals:
		animation_name = weapon_visuals.get_full_animation_name(attack_type)
	
	if animation_name.is_empty() or not gun2d.sprite_frames.has_animation(animation_name):
		animation_name = "fists_" + attack_type
		if not gun2d.sprite_frames.has_animation(animation_name):
			var fallback: String = "fists_attack"
			if attack_type.begins_with("left"):
				fallback = "fists_left_attack"
			elif attack_type.begins_with("right"):
				fallback = "fists_right_attack"
			
			if gun2d.sprite_frames.has_animation(fallback):
				animation_name = fallback
			else:
				printerr("No se encontró animación melee para: " + attack_type)
				if weapon_visuals:
					weapon_visuals.set_melee_attacking(false)
				return
	
	gun2d.visible = true
	gun2d.play(animation_name)
	
	await gun2d.animation_finished
	
	await get_tree().process_frame
	
	if weapon_visuals:
		weapon_visuals.set_melee_attacking(false)

func _play_finishing_animation(animation_name: String) -> void:
	if not gun2d or not gun2d.sprite_frames:
		return
	
	var full_animation_name: String = "fists_" + animation_name
	
	if gun2d.sprite_frames.has_animation(full_animation_name):
		gun2d.play(full_animation_name)
	else:
		gun2d.play("fists_heavy_attack")

func restore_after_kick() -> void:
	if kick2d:
		kick2d.visible = false
		kick2d.stop()
	
	if gun2d:
		gun2d.visible = true
	
	if weapon_visuals:
		weapon_visuals.set_kicking(false)

# ==================== MULTIPLICADORES ====================

func _set_combo_bonus(speed_multiplier: float, damage_multiplier: float, duration: float) -> void:
	_log_if_debug("⚡ Combo bonus - Velocidad: x" + str(speed_multiplier) + " Daño: x" + str(damage_multiplier))
	
	_set_temporary_damage_multiplier(damage_multiplier, duration)
	
	if movement_controller:
		movement_controller.set_speed_bonus(speed_multiplier, duration)

func _set_temporary_damage_multiplier(multiplier: float, duration: float) -> void:
	temporary_damage_multiplier = multiplier
	temporary_multiplier_timer = duration
	is_temporary_multiplier_active = true

# ==================== EFECTOS UI ====================

func _show_combo_effects(combo_count: int) -> void:
	if bloodanim and bloodanim.has_method("show_combo_effect"):
		bloodanim.show_combo_effect(combo_count)
	
	if combo_count >= 3:
		SubtitleManager.display("COMBO x" + str(combo_count), 1.5, null, SubtitleManager.SpeakerType.PLAYER)

func _show_charge_effect(charge_ratio: float) -> void:
	if has_executed_charged_attack:
		return
	
	var current_time: float = Time.get_unix_time_from_system()
	add_camera_shake(charge_ratio * 0.1)
	
	if charge_ratio > 0.75:
		if current_time - last_subtitle_time >= subtitle_cooldown:
			SubtitleManager.display("⚡ CARGA MÁXIMA!", 0.5)
			last_subtitle_time = current_time
	elif charge_ratio > 0.5:
		if current_time - last_subtitle_time >= subtitle_cooldown:
			SubtitleManager.display("⚡ Cargando...", 0.5)
			last_subtitle_time = current_time

# ==================== GLORY KILL ====================

func check_glory_kill_opportunity() -> bool:
	if is_performing_glory_kill or is_attacking() or not hitbox:
		return false
	
	var original_target: Vector3 = hitbox.target_position
	hitbox.target_position = Vector3(0, 0, -glory_kill_range)
	hitbox.force_raycast_update()
	hitbox.target_position = original_target
	
	if not hitbox.is_colliding():
		return false
	
	var collider: Node = hitbox.get_collider()
	if collider and collider.is_in_group("Enemy"):
		var health_percent: float = 1.0
		if collider.has_method("get_health_percent"):
			health_percent = collider.get_health_percent()
		elif "health" in collider and "max_health" in collider:
			health_percent = collider.health / collider.max_health
		
		if health_percent <= glory_kill_threshold:
			glory_kill_target = collider
			return true
	
	return false

func execute_glory_kill() -> bool:
	if not check_glory_kill_opportunity():
		return false
	
	_log_if_debug("💀 ¡GLORY KILL! Ejecutando a: " + glory_kill_target.name)
	
	is_performing_glory_kill = true
	
	if camera:
		original_camera_fov = camera.fov
		var zoom_tween: Tween = create_tween()
		zoom_tween.set_ease(Tween.EASE_OUT)
		zoom_tween.set_trans(Tween.TRANS_QUART)
		zoom_tween.tween_property(camera, "fov", glory_kill_camera_zoom, 0.15)
	
	if gun2d:
		gun2d.visible = false
	
	var ui: CanvasLayer = get_tree().get_first_node_in_group("PlayerUI")
	if ui:
		original_ui_visibility = ui.visible
		ui.visible = false
	
	Engine.time_scale = 0.3
	await get_tree().create_timer(0.12).timeout
	Engine.time_scale = 1.0
	
	if glory_kill_target and glory_kill_target.has_method("take_damage"):
		glory_kill_target.take_damage(9999)
		add_camera_shake(0.8)
		AudioManager.play_sound("melee_hit")
		
		if healing_manager:
			healing_manager.on_enemy_killed()
		
		var enemy_type: String = _get_enemy_type(glory_kill_target)
		enemy_killed.emit(enemy_type, 30)
	
	await get_tree().create_timer(glory_kill_duration).timeout
	
	if camera:
		var zoom_tween: Tween = create_tween()
		zoom_tween.set_ease(Tween.EASE_IN)
		zoom_tween.set_trans(Tween.TRANS_QUART)
		zoom_tween.tween_property(camera, "fov", original_camera_fov, 0.2)
	
	if gun2d:
		gun2d.visible = true
	
	if ui:
		ui.visible = original_ui_visibility
	
	is_performing_glory_kill = false
	glory_kill_target = null
	add_camera_shake(0.2)
	
	return true

# ==================== MÉTODOS PÚBLICOS ====================

func is_melee_mode() -> bool:
	return weapon_manager and weapon_manager.is_melee_mode()

func get_combo_count() -> int:
	return melee_combo_count

func get_current_damage_multiplier() -> float:
	return temporary_damage_multiplier if is_temporary_multiplier_active else 1.0

func is_attacking() -> bool:
	return is_melee_attacking or is_kicking

func get_attack_type() -> String:
	if is_melee_attacking:
		return current_attack_type
	elif is_kicking:
		return current_kick_type
	return ""

func reset_melee_sequences() -> void:
	current_left_index = 0
	current_right_index = 0
	last_attack_side = ""

# ==================== CALIDAD Y MODO ULTRA LOW ====================

func set_combat_quality(quality: int) -> void:
	combat_quality = quality
	match quality:
		0:
			melee_cooldown = 0.3
			kick_cooldown = 0.8
		1:
			melee_cooldown = 0.5
			kick_cooldown = 1.0
		2:
			melee_cooldown = 0.7
			kick_cooldown = 1.2
	_log_if_debug("⚔️ Calidad de combate: " + str(quality))

func set_ultra_low_mode(enabled: bool) -> void:
	ultra_low_mode = enabled
	if enabled:
		set_combat_quality(2)
		base_melee_damage = max(1, base_melee_damage / 2)
		base_kick_damage = max(2, base_kick_damage / 2)
		_log_if_debug("⚔️ Modo Ultra-Low activado en CombatSystem")
	else:
		set_combat_quality(0)
		_log_if_debug("⚔️ Modo Ultra-Low desactivado en CombatSystem")

# ==================== DEBUG ====================

func _log_if_debug(message: String) -> void:
	if DEBUG_MODE:
		print(message)

func debug_status() -> void:
	print("=== 👊 DEBUG COMBAT SYSTEM ===")
	print("Modo melee: ", is_melee_mode())
	print("Atacando: ", is_attacking())
	print("  - Melee: ", is_melee_attacking, " (", current_attack_type, ")")
	print("  - Patada: ", is_kicking, " (", current_kick_type, ")")
	print("Puede atacar: ", can_melee_attack)
	print("Puede patear: ", can_kick)
	print("Combo: x", melee_combo_count)
	print("Multiplicador daño: x", get_current_damage_multiplier())
	print("Stamina actual: ", PlayerState.stamina if PlayerState else "N/A")
	print("HitBox válido: ", hitbox != null)
	print("Healing Manager: ", "✅ Conectado" if healing_manager else "❌ No conectado")
	print("Glory Kill disponible: ", check_glory_kill_opportunity())
	print("================================")

func debug_kick_animation_setup() -> void:
	print("\n=== 🦵 DIAGNÓSTICO DE ANIMACIÓN DE PATADA ===")
	
	if not kick2d:
		print("❌ kick2d: NO INICIALIZADO")
		return
	
	print("✅ kick2d: INICIALIZADO")
	
	if not kick2d.sprite_frames:
		print("❌ sprite_frames: NO ASIGNADO")
		return
	
	print("✅ sprite_frames: ASIGNADO")
	
	var animations: Array[String] = kick2d.sprite_frames.get_animation_names()
	print("  - Animaciones disponibles: ", animations)
	
	for anim in animations:
		var frames: int = kick2d.sprite_frames.get_frame_count(anim)
		var fps: float = kick2d.sprite_frames.get_animation_speed(anim)
		var duration: float = frames / fps if fps > 0 else 0
		print("  " + anim + ": " + str(frames) + " frames @ " + str(fps) + " FPS = " + str(duration) + "s")
	
	print("==========================================\n")
