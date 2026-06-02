# player_combat_component.gd
extends Node
class_name PlayerCombatComponent

# ========== SEÑALES ==========
signal weapon_fired(slot, current_ammo, max_ammo)
signal weapon_reloaded(slot)
signal weapon_changed(slot, weapon_data)
signal ammo_updated(ammo_value, max_ammo_value)
signal reserve_ammo_updated(reserve_ammo_value, weapon_type)
signal player_damage_updated(total_damage)
signal weapon_level_up(weapon_id, new_level)
signal weapon_experience_gained(weapon_id, exp_gained)
signal enemy_killed(enemy_type, experience)
signal target_acquired(target_name, target_health, max_health)
signal target_updated(target_health)
signal target_lost()
signal melee_attack_performed(attack_type, damage)
signal kick_performed(kick_type, damage)

# ========== CONSTANTES ==========
const EMPTY_SLOT = {"name": "Vacío", "description": "Slot vacío", "icon": "⚫", "type": "empty", "value": 0, "damage": 0, "empty": true}

# ========== EXPORTS - CONFIGURACIÓN DESDE EDITOR ==========
@export_category("Configuración General")
@export var base_damage: int = 10
@export var critical_chance: float = 0.05
@export var critical_multiplier: float = 2.0
@export var invincibility_frames: float = 0.5
@export var damage_reduction: float = 0.0

@export_category("Sistema de Armas")
@export var weapon_slots_count: int = 4
@export var default_reserve_multiplier: int = 5

@export_category("Sistema Melee")
@export var melee_combo_window: float = 1.5
@export var max_charge_time: float = 1.5
@export var base_melee_damage: int = 10
@export var melee_range: float = 2.0
@export var melee_angle: float = 90.0

@export_category("Sistema de Patadas")
@export var kick_cooldown: float = 0.8
@export var base_kick_damage: int = 25
@export var air_kick_dash_force: float = 25.0
@export var air_kick_dash_duration: float = 0.4
@export var air_kick_cooldown: float = 1.5
@export var slide_kick_damage_multiplier: float = 3.0
@export var air_kick_damage_multiplier: float = 2.0

@export_category("Sistema de Portal Gun")
@export var portal_scene: PackedScene
@export var portal_lifetime: float = 60.0
@export var max_portals: int = 2

@export_category("Sistema de Targeting")
@export var target_update_rate: float = 0.1
@export var target_max_distance: float = 30.0
@export var target_screen_radius: float = 200.0

# ========== DATOS DE ITEMS ==========
var ITEM_DATA = {}

# ========== REFERENCIAS ==========
var player: CharacterBody3D
var head: Node3D
var camera: Camera3D
var raycast: RayCast3D
var gun_2d: AnimatedSprite2D
var kick_2d: AnimatedSprite2D
var stats_component: Node
var feedback_component: Node

# ========== SISTEMA DE ARMAS ==========
var weapon_slots: Array = [null, null, null, null]
var weapon_ammo_by_slot: Array = [-1, -1, -1, -1]
var equipped_weapons: Array = [-1, -1, -1, -1]
var reserve_ammo: Dictionary = {}
var current_slot: int = 0
var current_weapon: Dictionary = {}
var current_weapon_name: String = "pistol"
var ammo: int = 0
var max_ammo: int = 0
var is_reloading: bool = false
var is_reloading_anim: bool = false
var gundelay: float = 0.0
var is_firing: bool = false
var is_weapon_switching: bool = false
var weapon_switch_time: float = 0.0
var weapon_switch_duration: float = 0.5

# ========== SISTEMA MELEE ==========
var is_melee_attacking: bool = false
var melee_attack_type: String = ""
var melee_attack_duration: float = 0.0
var melee_attack_progress: float = 0.0
var can_melee_attack: bool = true

var left_attack_sequence: Array = ["left_jab", "left_hook", "left_uppercut", "left_backhand"]
var right_attack_sequence: Array = ["right_jab", "right_hook", "right_uppercut", "right_backhand"]
var current_left_index: int = 0
var current_right_index: int = 0
var last_attack_side: String = ""

var melee_combo_timer: float = 0.0
var melee_combo_count: int = 0
var melee_combo_chain: Array = []
var last_melee_attack: String = ""

var is_charging_attack: bool = false
var charge_time: float = 0.0

# ========== SISTEMA DE PATADAS ==========
var is_kicking: bool = false
var current_kick_type: String = ""
var kick_duration: float = 0.0
var kick_progress: float = 0.0
var can_kick: bool = true
var current_kick_cooldown: float = 0.0
var air_kick_available: bool = true
var air_kick_timer: float = 0.0

# ========== SISTEMA DE PORTALES ==========
var portal_mode_active: bool = false
var portal_entrance: Node3D = null
var portal_exit: Node3D = null
var portal_placement_mode: int = 0

# ========== SISTEMA DE TARGETING ==========
var current_target: Node = null
var target_update_cooldown: float = 0.0

# ========== SISTEMA DE DAÑO TEMPORAL ==========
var temporary_damage_multiplier: float = 1.0
var temporary_multiplier_timer: float = 0.0
var is_temporary_multiplier_active: bool = false

# ========== ÚLTIMA ARMA RANGED ==========
var last_ranged_weapon_slot: int = -1
var last_ranged_weapon_type: int = -1

# ========== MÉTODOS DE CONFIGURACIÓN ==========
func setup(player_node: CharacterBody3D, head_node: Node3D, camera_node: Camera3D, raycast_node: RayCast3D, gun_node: AnimatedSprite2D, kick_node: AnimatedSprite2D, stats: Node, feedback: Node):
	player = player_node
	head = head_node
	camera = camera_node
	raycast = raycast_node
	gun_2d = gun_node
	kick_2d = kick_node
	stats_component = stats
	feedback_component = feedback
	
	if Engine.has_singleton("ItemData"):
		ITEM_DATA = Engine.get_singleton("ItemData").get_all_items()
		print("✅ ITEM_DATA cargado desde singleton")
	else:
		ITEM_DATA = get_fallback_item_data()
		print("⚠️ Usando ITEM_DATA de respaldo")
	
	if raycast:
		raycast.enabled = true
		raycast.collision_mask = 0b1111
		raycast.target_position = Vector3(0, 0, -50)
	
	initialize_weapon_slots()
	initialize_melee_system()
	initialize_kick_system()
	initialize_portal_system()
	
	print("✅ PlayerCombatComponent inicializado")

func get_fallback_item_data() -> Dictionary:
	var data = {}
	data[3] = {"name": "Pistola", "animation_base": "pistol", "max_ammo": 12, "fire_rate": 0.3, "reload_time": 1.5, "damage": 15}
	data[4] = {"name": "Escopeta", "animation_base": "shotgun", "max_ammo": 6, "fire_rate": 1.0, "reload_time": 2.5, "damage": 40}
	data[5] = {"name": "Subfusil", "animation_base": "smg", "max_ammo": 30, "fire_rate": 0.1, "reload_time": 2.0, "damage": 25}
	data[6] = {"name": "Puños", "animation_base": "fists", "max_ammo": 0, "fire_rate": 0.6, "damage": 10, "is_melee": true}
	data[7] = {"name": "Portal Gun", "animation_base": "portal", "max_ammo": 2, "fire_rate": 0.5, "portal_mode": true}
	data[8] = {"name": "Generador", "animation_base": "spawner", "max_ammo": 4, "fire_rate": 0.8, "reload_time": 2.0, "is_spawner": true}
	return data

func initialize_weapon_slots():
	weapon_slots.resize(weapon_slots_count)
	weapon_ammo_by_slot.resize(weapon_slots_count)
	equipped_weapons.resize(weapon_slots_count)
	
	for i in range(weapon_slots_count):
		weapon_slots[i] = null
		weapon_ammo_by_slot[i] = -1
		equipped_weapons[i] = -1
	
	reserve_ammo = {
		3: 60,
		4: 24,
		5: 90,
		7: 2,
		8: 4,
		9: 8,
		10: 10
	}
	
	print("✅ Slots de armas inicializados")

# ========== MANEJO DE INPUTS ==========
func handle_input(event: InputEvent) -> bool:
	if stats_component and stats_component.has_method("is_dead") and stats_component.is_dead:
		return false
	
	if portal_mode_active and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			return handle_portal_fire(0)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			return handle_portal_fire(1)
	
	if handle_weapon_switching(event):
		return true
	
	if event.is_action_pressed("melee_kick") and can_kick and not is_weapon_switching:
		if handle_kick_input():
			return true
	
	if is_melee_mode():
		if handle_melee_inputs(event):
			return true
	
	if not is_melee_mode():
		if event.is_action_pressed("reload"):
			start_reload()
			return true
		
		if event.is_action_pressed("Fire"):
			return true
	
	return false

func handle_portal_fire(portal_type: int) -> bool:
	if not raycast or not raycast.is_colliding():
		return false
	
	if ammo <= 0:
		play_empty_sound()
		return false
	
	var collision_point = raycast.get_collision_point()
	var collision_normal = raycast.get_collision_normal()
	
	if abs(collision_normal.y) < 0.3 and abs(collision_normal.y) > 0.7:
		return false
	
	if not check_portal_space(collision_point):
		return false
	
	if portal_type == 0:
		if portal_entrance and is_instance_valid(portal_entrance):
			portal_entrance.queue_free()
		
		portal_entrance = create_portal_instance(collision_point, collision_normal, 0)
		SubtitleManager.display("🌀 Portal AZUL colocado", 2.0)
	else:
		if portal_exit and is_instance_valid(portal_exit):
			portal_exit.queue_free()
		
		portal_exit = create_portal_instance(collision_point, collision_normal, 1)
		SubtitleManager.display("🌀 Portal NARANJA colocado", 2.0)
	
	if portal_entrance and portal_exit:
		connect_portals()
	
	ammo -= 1
	weapon_ammo_by_slot[current_slot] = ammo
	ammo_updated.emit(ammo, max_ammo)
	
	if feedback_component:
		feedback_component.add_camera_shake(0.1)
		feedback_component.trigger_fire_headbob(7)
	
	return true

func handle_weapon_switching(event: InputEvent) -> bool:
	var slot = -1
	
	if event.is_action_pressed("weapon_slot_1"):
		slot = 0
	elif event.is_action_pressed("weapon_slot_2"):
		slot = 1
	elif event.is_action_pressed("weapon_slot_3"):
		slot = 2
	elif event.is_action_pressed("weapon_slot_4"):
		slot = 3
	elif event.is_action_pressed("toggle_melee"):
		return toggle_melee_mode()
	
	if slot != -1:
		return switch_to_slot(slot)
	
	return false

func switch_to_slot(slot: int) -> bool:
	if slot == current_slot:
		return false
	
	if weapon_slots[slot] == null:
		return activate_fists_mode()
	
	return switch_weapon(slot)

# ========== SISTEMA DE ARMAS ==========
func switch_weapon(slot: int) -> bool:
	if slot < 0 or slot >= weapon_slots.size():
		return false
	
	var weapon_type = weapon_slots[slot]
	if weapon_type == null:
		return false
	
	if weapon_type not in ITEM_DATA:
		return false
	
	print("🔫 Cambiando a slot ", slot, " - Tipo: ", weapon_type)
	
	if not is_melee_mode() and current_slot != -1:
		var current_id = weapon_slots[current_slot] if current_slot >= 0 else null
		if current_id != null and current_id != 6:
			last_ranged_weapon_slot = current_slot
			last_ranged_weapon_type = current_id
	
	if current_slot >= 0 and current_slot < weapon_slots.size() and weapon_slots[current_slot] != null:
		weapon_ammo_by_slot[current_slot] = ammo
	
	current_slot = slot
	
	current_weapon = ITEM_DATA[weapon_type].duplicate()
	current_weapon_name = current_weapon.get("animation_base", "pistol")
	portal_mode_active = current_weapon.get("portal_mode", false)
	
	max_ammo = current_weapon.get("effective_ammo", current_weapon.get("max_ammo", 0))
	if max_ammo <= 0:
		max_ammo = current_weapon.get("max_ammo", 12)
	
	var saved_ammo = weapon_ammo_by_slot[slot]
	if saved_ammo >= 0:
		ammo = saved_ammo
	else:
		ammo = max_ammo
		weapon_ammo_by_slot[slot] = ammo
	
	start_weapon_switch_animation()
	emit_weapon_signals()
	
	print("✅ Arma cambiada: ", current_weapon.get("name", "Desconocida"), " - Munición: ", ammo, "/", max_ammo)
	return true

func start_weapon_switch_animation():
	is_weapon_switching = true
	weapon_switch_time = 0.0
	
	if gun_2d:
		var start_pos = Vector2(
			gun_2d.position.x,
			gun_2d.position.y + 100
		)
		
		var tween = player.create_tween()
		tween.set_parallel(true)
		
		tween.tween_property(gun_2d, "position", gun_2d.position, 0.3)\
			.from(start_pos)\
			.set_ease(Tween.EASE_OUT)\
			.set_trans(Tween.TRANS_BACK)
		
		tween.tween_property(gun_2d, "modulate:a", 1.0, 0.2).from(0.0)
		
		player.get_tree().create_timer(0.5).timeout.connect(
			_on_weapon_switch_completed,
			CONNECT_ONE_SHOT
		)

func _on_weapon_switch_completed():
	is_weapon_switching = false
	update_weapon_animation_state()

func try_fire() -> bool:
	if is_reloading or current_weapon.is_empty() or is_weapon_switching:
		return false
	
	if gundelay > 0:
		return false
	
	var weapon_id = current_weapon.get("weapon_type", -1)
	
	if weapon_id == 7:
		return false
	
	if weapon_id == 8:
		return fire_weapon_spawner()
	
	if ammo <= 0:
		if weapon_id != null and reserve_ammo.has(weapon_id) and reserve_ammo[weapon_id] > 0:
			start_reload()
		else:
			play_empty_sound()
		return false
	
	ammo -= 1
	gundelay = current_weapon.get("effective_fire_rate", current_weapon.get("fire_rate", 0.3))
	weapon_ammo_by_slot[current_slot] = ammo
	
	process_shot()
	
	is_firing = true
	weapon_fired.emit(current_slot, ammo, max_ammo)
	ammo_updated.emit(ammo, max_ammo)
	
	if feedback_component:
		feedback_component.add_camera_shake(0.1)
		feedback_component.trigger_fire_headbob(weapon_id)
	
	play_shoot_sound()
	update_weapon_animation_state()
	
	player.get_tree().create_timer(0.2).timeout.connect(
		func(): 
			is_firing = false
			update_weapon_animation_state(),
		CONNECT_ONE_SHOT
	)
	
	return true

func fire_weapon_spawner() -> bool:
	if ammo <= 0:
		play_empty_sound()
		return false
	
	var weapon_spawner = player.get_node_or_null("WeaponSpawnerInstance")
	if not weapon_spawner:
		var spawner_scene = load("res://Resource/scenes/weapons/WeaponSpawner.tscn")
		if spawner_scene:
			weapon_spawner = spawner_scene.instantiate()
			weapon_spawner.name = "WeaponSpawnerInstance"
			player.add_child(weapon_spawner)
	
	if weapon_spawner and weapon_spawner.has_method("fire"):
		var spawner_data = current_weapon.get("spawner_data", {})
		var success = weapon_spawner.fire(raycast, head)
		
		if success:
			ammo -= 1
			weapon_ammo_by_slot[current_slot] = ammo
			ammo_updated.emit(ammo, max_ammo)
			gundelay = current_weapon.get("fire_rate", 0.8)
			
			if feedback_component:
				feedback_component.add_camera_shake(0.15)
				feedback_component.trigger_fire_headbob(8)
			
			AudioManager.play_sound("spawner_fire")
			return true
	
	return false

func process_shot():
	if not raycast:
		return
	
	raycast.force_raycast_update()
	
	if raycast.is_colliding():
		var collision_point = raycast.get_collision_point()
		var collision_normal = raycast.get_collision_normal()
		var collider = raycast.get_collider()
		
		handle_shot_collision(collider, collision_point, collision_normal)

func handle_shot_collision(collider: Object, position: Vector3, normal: Vector3):
	if collider.is_in_group("Enemy"):
		var damage_amount = get_total_damage()
		
		if collider.has_method("take_damage"):
			collider.take_damage(damage_amount)
			
			if collider == current_target:
				if collider.has_method("get_health"):
					target_updated.emit(collider.get_health())
			
			if collider.has_method("is_dead") and collider.is_dead():
				var enemy_type = collider.name
				var experience = 25
				process_enemy_kill(enemy_type, experience)
	else:
		if feedback_component and feedback_component.has_method("spawn_bullet_decal"):
			feedback_component.spawn_bullet_decal(position, normal)

func start_reload():
	if is_reloading or current_weapon.is_empty() or ammo == max_ammo or is_weapon_switching:
		return
	
	var weapon_type = weapon_slots[current_slot]
	if weapon_type == null:
		return
	
	if not reserve_ammo.has(weapon_type) or reserve_ammo[weapon_type] <= 0:
		play_empty_sound()
		return
	
	is_reloading = true
	is_reloading_anim = true
	update_weapon_animation_state()
	AudioManager.play_sound("reload")
	
	var reload_time = current_weapon.get("effective_reload_time", current_weapon.get("reload_time", 2.0))
	
	player.get_tree().create_timer(reload_time).timeout.connect(
		_complete_reload.bind(weapon_type),
		CONNECT_ONE_SHOT
	)

func _complete_reload(weapon_type: int):
	if current_slot >= 0 and weapon_slots[current_slot] == weapon_type:
		var ammo_needed = max_ammo - ammo
		var ammo_available = reserve_ammo[weapon_type]
		var ammo_to_reload = min(ammo_needed, ammo_available)
		
		ammo += ammo_to_reload
		reserve_ammo[weapon_type] -= ammo_to_reload
		weapon_ammo_by_slot[current_slot] = ammo
		
		weapon_reloaded.emit(current_slot)
		ammo_updated.emit(ammo, max_ammo)
		reserve_ammo_updated.emit(reserve_ammo[weapon_type], weapon_type)
	
	is_reloading = false
	is_reloading_anim = false
	update_weapon_animation_state()

# ========== SISTEMA DE PORTALES ==========
func initialize_portal_system():
	if not portal_scene:
		portal_scene = preload("res://Resource/scenes/portal.tscn")
	print("✅ Sistema de portales inicializado")

func create_portal_instance(position: Vector3, normal: Vector3, portal_type: int) -> Node3D:
	if not portal_scene:
		return null
	
	var portal = portal_scene.instantiate()
	player.get_tree().current_scene.add_child(portal)
	
	portal.global_position = position + normal * 0.1
	portal.rotation_degrees = Vector3(90, 0, 0)
	
	if portal_type == 0:
		portal.portal_color = Color(0, 0.8, 1)
		portal.is_entrance = true
	else:
		portal.portal_color = Color(1, 0.5, 0)
		portal.is_entrance = false
	
	return portal

func connect_portals():
	if portal_entrance and portal_exit:
		portal_entrance.set_other_portal(portal_exit)
		portal_exit.set_other_portal(portal_entrance)
		SubtitleManager.display("✅ ¡Portales conectados!", 2.0)

func check_portal_space(position: Vector3) -> bool:
	var space_state = player.get_world_3d().direct_space_state
	var portal_radius = 1.0
	
	var checks = [
		Vector3(portal_radius, 0, 0),
		Vector3(-portal_radius, 0, 0),
		Vector3(0, portal_radius, 0),
		Vector3(0, -portal_radius, 0)
	]
	
	for offset in checks:
		var query = PhysicsRayQueryParameters3D.create(position, position + offset)
		query.exclude = [player]
		var result = space_state.intersect_ray(query)
		
		if not result.is_empty():
			var distance = position.distance_to(result.position)
			if distance < portal_radius * 0.8:
				return false
	
	return true

func clear_portals():
	if portal_entrance and is_instance_valid(portal_entrance):
		portal_entrance.queue_free()
		portal_entrance = null
	
	if portal_exit and is_instance_valid(portal_exit):
		portal_exit.queue_free()
		portal_exit = null

# ========== SISTEMA MELEE ==========
func initialize_melee_system():
	left_attack_sequence = ["left_jab", "left_hook", "left_uppercut", "left_backhand"]
	right_attack_sequence = ["right_jab", "right_hook", "right_uppercut", "right_backhand"]
	
	current_left_index = 0
	current_right_index = 0
	
	print("✅ Sistema melee inicializado")

func is_melee_mode() -> bool:
	return current_slot == -1 or (current_slot >= 0 and weapon_slots[current_slot] == 6)

func activate_fists_mode() -> bool:
	print("👊 Activando modo puños")
	
	if not is_melee_mode() and current_slot != -1:
		var weapon_id = weapon_slots[current_slot]
		if weapon_id != null and weapon_id != 6:
			last_ranged_weapon_slot = current_slot
			last_ranged_weapon_type = weapon_id
	
	current_slot = -1
	current_weapon = {
		"name": "Puños",
		"damage": base_melee_damage,
		"is_melee": true,
		"animation_base": "fists",
		"weapon_type": -1
	}
	current_weapon_name = "fists"
	ammo = 0
	max_ammo = 0
	portal_mode_active = false
	
	start_weapon_switch_animation()
	
	weapon_changed.emit(-1, current_weapon)
	ammo_updated.emit(0, 0)
	player_damage_updated.emit(get_total_damage())
	
	return true

func toggle_melee_mode() -> bool:
	if is_melee_mode():
		return switch_to_last_ranged_weapon()
	else:
		return activate_fists_mode()

func switch_to_last_ranged_weapon() -> bool:
	if last_ranged_weapon_slot != -1 and last_ranged_weapon_type != -1:
		if weapon_slots[last_ranged_weapon_slot] == last_ranged_weapon_type:
			return switch_weapon(last_ranged_weapon_slot)
	
	for i in range(weapon_slots.size()):
		var weapon_type = weapon_slots[i]
		if weapon_type != null and weapon_type != 6:
			return switch_weapon(i)
	
	return false

func handle_melee_inputs(event: InputEvent) -> bool:
	if is_melee_attacking or not can_melee_attack or is_kicking:
		return false
	
	if event.is_action_pressed("Fire"):
		var attack_type = left_attack_sequence[current_left_index]
		var result = execute_melee_attack(attack_type)
		
		if result:
			current_left_index = (current_left_index + 1) % left_attack_sequence.size()
			last_attack_side = "left"
		
		return result
	
	if event.is_action_pressed("secondary_fire"):
		var attack_type = right_attack_sequence[current_right_index]
		var result = execute_melee_attack(attack_type)
		
		if result:
			current_right_index = (current_right_index + 1) % right_attack_sequence.size()
			last_attack_side = "right"
		
		return result
	
	return false

func execute_melee_attack(attack_type: String, damage_multiplier: float = 1.0) -> bool:
	if is_melee_attacking or not can_melee_attack:
		return false
	
	print("👊 Ataque melee: ", attack_type)
	
	is_melee_attacking = true
	melee_attack_type = attack_type
	melee_attack_progress = 0.0
	
	var attack_data = get_melee_attack_data(attack_type)
	melee_attack_duration = attack_data.duration
	
	var final_damage = int(attack_data.damage * damage_multiplier)
	
	handle_melee_combo(attack_type)
	play_melee_animation(attack_type)
	apply_melee_damage(attack_type, final_damage)
	play_melee_sound(attack_type)
	
	if feedback_component:
		feedback_component.add_camera_shake(attack_data.shake_intensity * damage_multiplier)
	
	can_melee_attack = false
	melee_attack_performed.emit(attack_type, final_damage)
	
	player.get_tree().create_timer(melee_attack_duration).timeout.connect(
		_on_melee_attack_finished,
		CONNECT_ONE_SHOT
	)
	
	return true

func _on_melee_attack_finished():
	is_melee_attacking = false
	can_melee_attack = true
	update_weapon_animation_state()

func get_melee_attack_data(attack_type: String) -> Dictionary:
	var base_damage = get_total_damage()
	var combo_multiplier = 1.0 + (melee_combo_count * 0.15)
	
	match attack_type:
		"left_jab", "right_jab":
			return {
				"damage": int(base_damage * 0.8 * combo_multiplier),
				"duration": 0.3,
				"range": 1.8,
				"shake_intensity": 0.15
			}
		"left_hook", "right_hook":
			return {
				"damage": int(base_damage * 1.0 * combo_multiplier),
				"duration": 0.4,
				"range": 2.0,
				"shake_intensity": 0.2
			}
		"left_uppercut", "right_uppercut":
			return {
				"damage": int(base_damage * 2.0 * combo_multiplier),
				"duration": 0.6,
				"range": 1.8,
				"shake_intensity": 0.4
			}
		"left_backhand", "right_backhand":
			return {
				"damage": int(base_damage * 1.5 * combo_multiplier),
				"duration": 0.5,
				"range": 2.2,
				"shake_intensity": 0.3
			}
		_:
			return {
				"damage": base_damage,
				"duration": 0.4,
				"range": 2.0,
				"shake_intensity": 0.2
			}

func apply_melee_damage(attack_type: String, damage: int):
	var attack_data = get_melee_attack_data(attack_type)
	var melee_range = attack_data.range
	var attack_angle = 90.0
	
	var enemies = player.get_tree().get_nodes_in_group("Enemy")
	
	for enemy in enemies:
		if not is_instance_valid(enemy) or (enemy.has_method("is_dead") and enemy.is_dead()):
			continue
		
		var distance = player.global_position.distance_to(enemy.global_position)
		if distance <= melee_range:
			var direction_to_enemy = (enemy.global_position - player.global_position).normalized()
			var dot_product = -player.global_transform.basis.z.dot(direction_to_enemy)
			var angle_rad = acos(dot_product)
			var angle_deg = rad_to_deg(angle_rad)
			
			if angle_deg <= attack_angle / 2:
				if enemy.has_method("take_damage"):
					enemy.take_damage(damage)
					apply_melee_knockback(enemy, attack_type)
					
					if enemy.has_method("is_dead") and enemy.is_dead():
						process_enemy_kill(enemy.name, 15)

func apply_melee_knockback(enemy: Node, attack_type: String):
	if enemy.has_method("apply_knockback"):
		var knockback_force = Vector3.ZERO
		var knockback_strength = 0.0
		
		match attack_type:
			"left_uppercut", "right_uppercut":
				knockback_force = Vector3(0, 1, -1) * 8.0
				knockback_strength = 10.0
			"left_backhand", "right_backhand":
				knockback_force = -player.global_transform.basis.z * 6.0
				knockback_strength = 8.0
			_:
				knockback_force = -player.global_transform.basis.z * 4.0
				knockback_strength = 6.0
		
		enemy.apply_knockback(knockback_force, knockback_strength)

func handle_melee_combo(attack_type: String):
	var current_time = Time.get_unix_time_from_system()
	
	if current_time - melee_combo_timer <= melee_combo_window:
		melee_combo_count += 1
		melee_combo_chain.append(attack_type)
		
		if melee_combo_count >= 2:
			var speed_bonus = 1.0 + (melee_combo_count * 0.1)
			var damage_bonus = 1.0 + (melee_combo_count * 0.15)
			set_temporary_damage_multiplier(damage_bonus, 2.0)
			
			if player and player.has_method("get_movement_component"):
				var movement = player.get_movement_component()
				if movement and movement.has_method("set_temporary_speed_bonus"):
					movement.set_temporary_speed_bonus(speed_bonus, 2.0)
	else:
		reset_combo()
	
	melee_combo_timer = current_time
	last_melee_attack = attack_type

func reset_combo():
	melee_combo_count = 0
	melee_combo_chain.clear()
	
	current_left_index = 0
	current_right_index = 0
	last_attack_side = ""

# ========== SISTEMA DE PATADAS ==========
func initialize_kick_system():
	if kick_2d:
		kick_2d.visible = false
		if kick_2d.has_signal("animation_finished"):
			if not kick_2d.animation_finished.is_connected(_on_kick_animation_finished):
				kick_2d.animation_finished.connect(_on_kick_animation_finished)
	
	print("✅ Sistema de patadas inicializado")

func handle_kick_input() -> bool:
	if is_kicking or not can_kick:
		return false
	
	var kick_type = determine_kick_type()
	var kick_data = get_kick_data(kick_type)
	
	if stats_component and stats_component.has_method("get_stamina"):
		if stats_component.stamina < kick_data.stamina_cost:
			SubtitleManager.display("¡Sin stamina!", 1.0)
			return false
		
		stats_component.stamina -= kick_data.stamina_cost
	
	return execute_kick(kick_type)

func determine_kick_type() -> String:
	var movement = player.get_movement_component() if player.has_method("get_movement_component") else null
	var is_on_floor = player.is_on_floor()
	var is_sprinting = movement and movement.is_sprinting if movement else false
	var input_dir = Input.get_vector("A", "D", "W", "S")
	
	if not is_on_floor:
		return "air_kick"
	elif is_sprinting and input_dir.y < -0.1:
		return "slide_kick"
	else:
		return "kick"

func execute_kick(kick_type: String) -> bool:
	if is_kicking or not can_kick:
		return false
	
	print("👟 Patada: ", kick_type)
	
	is_kicking = true
	current_kick_type = kick_type
	kick_progress = 0.0
	can_kick = false
	
	var kick_data = get_kick_data(kick_type)
	kick_duration = kick_data.duration
	
	play_kick_animations(kick_type)
	apply_kick_damage(kick_type, kick_data.damage)
	apply_kick_movement_effects(kick_type, kick_data)
	play_kick_sound(kick_type)
	
	if feedback_component:
		feedback_component.add_camera_shake(kick_data.shake_intensity)
		feedback_component.trigger_fire_headbob()
	
	kick_performed.emit(kick_type, kick_data.damage)
	
	player.get_tree().create_timer(kick_duration).timeout.connect(
		_on_kick_finished,
		CONNECT_ONE_SHOT
	)
	
	return true

func _on_kick_finished():
	is_kicking = false
	current_kick_type = ""
	
	if kick_2d:
		kick_2d.visible = false
		kick_2d.stop()
	
	player.get_tree().create_timer(kick_cooldown).timeout.connect(
		func(): can_kick = true,
		CONNECT_ONE_SHOT
	)

func _on_kick_animation_finished():
	if kick_2d:
		kick_2d.visible = false

func get_kick_data(kick_type: String) -> Dictionary:
	var base_damage = base_kick_damage
	
	match kick_type:
		"kick":
			return {
				"damage": base_damage,
				"duration": 0.5,
				"range": 2.2,
				"shake_intensity": 0.25,
				"stamina_cost": 8,
				"knockback": 15.0,
				"dash_force": 0.0,
				"dash_duration": 0.0
			}
		"slide_kick":
			return {
				"damage": int(base_damage * slide_kick_damage_multiplier),
				"duration": 0.8,
				"range": 3.5,
				"shake_intensity": 0.6,
				"stamina_cost": 20,
				"knockback": 30.0,
				"dash_force": 15.0,
				"dash_duration": 0.3
			}
		"air_kick":
			return {
				"damage": int(base_damage * air_kick_damage_multiplier),
				"duration": 0.6,
				"range": 2.5,
				"shake_intensity": 0.4,
				"stamina_cost": 12,
				"knockback": 20.0,
				"dash_force": air_kick_dash_force,
				"dash_duration": air_kick_dash_duration
			}
		_:
			return get_kick_data("kick")

func apply_kick_damage(kick_type: String, damage: int):
	var kick_data = get_kick_data(kick_type)
	var kick_range = kick_data.range
	var kick_angle = 120.0
	
	var enemies = player.get_tree().get_nodes_in_group("Enemy")
	
	for enemy in enemies:
		if not is_instance_valid(enemy) or (enemy.has_method("is_dead") and enemy.is_dead()):
			continue
		
		var distance = player.global_position.distance_to(enemy.global_position)
		if distance <= kick_range:
			var direction_to_enemy = (enemy.global_position - player.global_position).normalized()
			var dot_product = -player.global_transform.basis.z.dot(direction_to_enemy)
			var angle_rad = acos(dot_product)
			var angle_deg = rad_to_deg(angle_rad)
			
			if angle_deg <= kick_angle / 2:
				if enemy.has_method("take_damage"):
					enemy.take_damage(damage)
					apply_kick_knockback(enemy, kick_type)

func apply_kick_knockback(enemy: Node, kick_type: String):
	if enemy.has_method("apply_knockback"):
		var knockback_force = Vector3.ZERO
		var knockback_strength = 0.0
		
		match kick_type:
			"slide_kick":
				knockback_force = -player.global_transform.basis.z * 20.0
				knockback_strength = 25.0
			"air_kick":
				knockback_force = -player.global_transform.basis.z * 15.0 + Vector3(0, 0.3, 0)
				knockback_strength = 18.0
			_:
				knockback_force = -player.global_transform.basis.z * 10.0
				knockback_strength = 12.0
		
		enemy.apply_knockback(knockback_force, knockback_strength)

func apply_kick_movement_effects(kick_type: String, kick_data: Dictionary):
	if kick_type == "air_kick" and kick_data.dash_force > 0:
		var camera_forward = -head.global_transform.basis.z
		
		if head.rotation.x > 0.3:
			var dash_force = camera_forward * kick_data.dash_force * 1.2
			player.velocity += dash_force
		else:
			camera_forward.y = 0
			camera_forward = camera_forward.normalized()
			var dash_force = camera_forward * kick_data.dash_force
			player.velocity += dash_force
		
		start_air_dash_timer(kick_data.dash_duration, camera_forward, kick_data.dash_force)
	
	elif kick_type == "slide_kick":
		var kick_force = -player.global_transform.basis.z * kick_data.dash_force
		player.velocity += kick_force

func start_air_dash_timer(duration: float, direction: Vector3, force: float):
	player.set_meta("air_dash_active", true)
	player.set_meta("air_dash_direction", direction)
	player.set_meta("air_dash_force", force)
	player.set_meta("air_dash_end_time", Time.get_unix_time_from_system() + duration)

func play_kick_animations(kick_type: String):
	if gun_2d:
		var weapon_anim = get_kick_animation_name(kick_type, false)
		if gun_2d.sprite_frames and gun_2d.sprite_frames.has_animation(weapon_anim):
			gun_2d.play(weapon_anim)
	
	if kick_2d:
		var effect_anim = get_kick_animation_name(kick_type, true)
		kick_2d.visible = true
		if kick_2d.sprite_frames and kick_2d.sprite_frames.has_animation(effect_anim):
			kick_2d.play(effect_anim)
		else:
			kick_2d.play("kick")

func get_kick_animation_name(kick_type: String, is_effect: bool) -> String:
	if is_effect:
		match kick_type:
			"kick": return "kick"
			"slide_kick": return "slide_kick"
			"air_kick": return "air_kick"
			_: return "kick"
	else:
		var base = current_weapon_name if not is_melee_mode() else "fists"
		match kick_type:
			"kick": return base + "_kick"
			"slide_kick": return base + "_slide_kick"
			"air_kick": return base + "_air_kick"
			_: return base + "_kick"

# ========== SISTEMA DE DAÑO ==========
func get_total_damage() -> int:
	if not current_weapon.is_empty():
		var base = current_weapon.get("effective_damage", current_weapon.get("damage", base_damage))
		if is_temporary_multiplier_active:
			base = int(base * temporary_damage_multiplier)
		return base
	return base_damage

func set_temporary_damage_multiplier(multiplier: float, duration: float):
	temporary_damage_multiplier = multiplier
	temporary_multiplier_timer = duration
	is_temporary_multiplier_active = true
	
	player.get_tree().create_timer(duration).timeout.connect(
		_on_temporary_multiplier_expired,
		CONNECT_ONE_SHOT
	)

func _on_temporary_multiplier_expired():
	temporary_damage_multiplier = 1.0
	is_temporary_multiplier_active = false

# ========== SISTEMA DE EXPERIENCIA ==========
func process_enemy_kill(enemy_type: String, experience: int = 25):
	enemy_killed.emit(enemy_type, experience)
	
	if player.has_method("get_weapon_level_system"):
		var level_system = player.get_weapon_level_system()
		if level_system and not current_weapon.is_empty():
			var weapon_id = current_weapon.get("weapon_type", -1)
			if weapon_id != -1:
				level_system.add_experience(weapon_id, experience)
	
	if player.has_method("add_money"):
		player.add_money(experience * 2, "enemigo")

# ========== SISTEMA DE TARGETING ==========
func update_targeting(delta: float):
	target_update_cooldown -= delta
	
	if target_update_cooldown <= 0:
		update_current_target()
		target_update_cooldown = target_update_rate
	
	if current_target and not is_instance_valid(current_target):
		clear_target()

func update_current_target():
	var new_target = find_best_target()
	
	if new_target != current_target:
		if new_target:
			set_target(new_target)
		else:
			clear_target()

func find_best_target() -> Node:
	var enemies = player.get_tree().get_nodes_in_group("Enemy")
	var best_target = null
	var best_score = 0.0
	
	for enemy in enemies:
		if not is_instance_valid(enemy) or (enemy.has_method("is_dead") and enemy.is_dead()):
			continue
		
		if is_enemy_in_sights(enemy):
			var score = calculate_target_score(enemy)
			if score > best_score:
				best_score = score
				best_target = enemy
	
	return best_target

func is_enemy_in_sights(enemy: Node) -> bool:
	if not enemy or not raycast:
		return false
	
	var distance = player.global_position.distance_to(enemy.global_position)
	if distance > target_max_distance:
		return false
	
	raycast.force_raycast_update()
	if raycast.is_colliding():
		var collider = raycast.get_collider()
		if collider == enemy:
			return true
	
	return false

func calculate_target_score(enemy: Node) -> float:
	var score = 0.0
	
	if enemy and is_instance_valid(enemy):
		var screen_center = player.get_viewport().size / 2
		var enemy_pos = camera.unproject_position(enemy.global_position)
		var distance_to_center = screen_center.distance_to(enemy_pos)
		
		score = 1000.0 / (distance_to_center + 1.0)
		
		if enemy == current_target:
			score += 500.0
	
	return score

func set_target(enemy: Node):
	if current_target == enemy:
		return
	
	clear_target()
	
	current_target = enemy
	if enemy.has_method("get_health") and enemy.has_method("get_max_health"):
		var health = enemy.get_health()
		var max_health = enemy.get_max_health()
		var enemy_name = enemy.enemy_type.capitalize() if enemy.has_method("get_enemy_type") else "Enemigo"
		
		target_acquired.emit(enemy_name, health, max_health)

func clear_target():
	if current_target and is_instance_valid(current_target):
		pass
	
	current_target = null
	target_lost.emit()

# ========== UTILIDADES ==========
func process_combat(delta: float):
	if gundelay > 0:
		gundelay -= delta
	
	if temporary_multiplier_timer > 0:
		temporary_multiplier_timer -= delta
	
	if Input.is_action_pressed("Fire") and gundelay <= 0 and not is_melee_mode():
		try_fire()
	
	update_targeting(delta)
	
	if is_melee_mode() and Input.is_action_pressed("Fire"):
		handle_charged_attack(delta)
	elif is_charging_attack and Input.is_action_just_released("Fire"):
		execute_charged_attack()

func handle_charged_attack(delta: float):
	if not is_charging_attack:
		is_charging_attack = true
		charge_time = 0.0
	
	charge_time += delta
	charge_time = min(charge_time, max_charge_time)

func execute_charged_attack():
	var charge_ratio = charge_time / max_charge_time
	var damage_multiplier = 1.0 + (charge_ratio * 2.0)
	
	var impulse_force = -player.global_transform.basis.z * (10.0 * charge_ratio)
	player.velocity += impulse_force
	
	execute_melee_attack("charged_attack", damage_multiplier)
	is_charging_attack = false

func update_weapon_animation_state():
	if not gun_2d or not gun_2d.sprite_frames:
		return
	
	if is_kicking or is_weapon_switching:
		return
	
	var target_animation = ""
	var prefix = current_weapon_name
	
	if is_melee_attacking:
		target_animation = prefix + "_attack"
	elif is_reloading_anim:
		target_animation = prefix + "_reload"
	elif is_firing:
		target_animation = prefix + "_shot"
	elif not player.is_on_floor():
		target_animation = prefix + "_jump"
	else:
		target_animation = prefix + "_idle"
	
	if gun_2d.sprite_frames.has_animation(target_animation):
		gun_2d.play(target_animation)

func play_melee_animation(attack_type: String):
	if not gun_2d or not gun_2d.sprite_frames:
		return
	
	var anim_name = "fists_" + attack_type
	if gun_2d.sprite_frames.has_animation(anim_name):
		gun_2d.play(anim_name)

func play_melee_sound(attack_type: String):
	match attack_type:
		"left_uppercut", "right_uppercut":
			AudioManager.play_sound("melee_heavy")
		"left_backhand", "right_backhand":
			AudioManager.play_sound("melee_slash")
		_:
			AudioManager.play_sound("melee_attack")

func play_kick_sound(kick_type: String):
	match kick_type:
		"slide_kick":
			AudioManager.play_sound("kick_heavy")
		"air_kick":
			AudioManager.play_sound("air_kick_whoosh")
		_:
			AudioManager.play_sound("kick")

func play_shoot_sound():
	AudioManager.play_sound("shoot")

func play_empty_sound():
	AudioManager.play_sound("empty")

func emit_weapon_signals():
	weapon_changed.emit(current_slot, current_weapon)
	ammo_updated.emit(ammo, max_ammo)
	player_damage_updated.emit(get_total_damage())
	
	if current_slot >= 0 and current_slot < weapon_slots.size():
		var weapon_type = weapon_slots[current_slot]
		if weapon_type != null and reserve_ammo.has(weapon_type):
			reserve_ammo_updated.emit(reserve_ammo[weapon_type], weapon_type)

# ========== API PÚBLICA ==========
func get_current_weapon() -> Dictionary:
	return current_weapon.duplicate()

func get_weapon_slots() -> Array:
	return weapon_slots.duplicate()

func get_weapon_ammo() -> Array:
	return weapon_ammo_by_slot.duplicate()

func get_reserve_ammo() -> Dictionary:
	return reserve_ammo.duplicate()

func get_current_target() -> Node:
	return current_target

func add_ammo(amount: int, weapon_type: int = -1):
	if weapon_type == -1:
		for wt in reserve_ammo:
			reserve_ammo[wt] += amount
			reserve_ammo_updated.emit(reserve_ammo[wt], wt)
	elif reserve_ammo.has(weapon_type):
		reserve_ammo[weapon_type] += amount
		reserve_ammo_updated.emit(reserve_ammo[weapon_type], weapon_type)

func equip_weapon_to_slot(slot: int, weapon_id: int, initial_ammo: int = -1) -> bool:
	if slot < 0 or slot >= weapon_slots.size():
		return false
	
	if weapon_id not in ITEM_DATA:
		return false
	
	weapon_slots[slot] = weapon_id
	equipped_weapons[slot] = weapon_id
	
	if initial_ammo >= 0:
		weapon_ammo_by_slot[slot] = initial_ammo
	else:
		var weapon_data = ITEM_DATA[weapon_id]
		weapon_ammo_by_slot[slot] = weapon_data.get("max_ammo", 12)
	
	return true

func is_melee_weapon_equipped() -> bool:
	return is_melee_mode()
