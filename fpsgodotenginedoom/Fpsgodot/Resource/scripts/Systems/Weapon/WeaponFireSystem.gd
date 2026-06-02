extends Node
class_name WeaponFireSystem

signal weapon_fired(slot: int, current_ammo: int, max_ammo: int)
signal weapon_reloaded(slot: int)

const StandardFireModeClass = preload("res://Resource/scripts/WeaponFireModes/StandardFireMode.gd")
const ShotgunFireModeClass = preload("res://Resource/scripts/WeaponFireModes/ShotgunFireMode.gd")
const TurretLauncherFireModeClass = preload("res://Resource/scripts/WeaponFireModes/TurretLauncherFireMode.gd")

var weapon_manager: Node
var current_fire_mode: WeaponFireMode
var is_processing: bool = false

var weapon_cooldowns: Dictionary = {}
var weapon_manual_actions: Dictionary = {}

func initialize(manager: Node) -> void:
	weapon_manager = manager
	print("WeaponFireSystem initialized")

func _process(delta: float):
	var to_remove = []
	for weapon_id in weapon_cooldowns:
		weapon_cooldowns[weapon_id] -= delta
		if weapon_cooldowns[weapon_id] <= 0:
			to_remove.append(weapon_id)
	
	for weapon_id in to_remove:
		weapon_cooldowns.erase(weapon_id)
	
	var manual_to_remove = []
	for weapon_id in weapon_manual_actions:
		weapon_manual_actions[weapon_id] -= delta
		if weapon_manual_actions[weapon_id] <= 0:
			manual_to_remove.append(weapon_id)
	
	for weapon_id in manual_to_remove:
		weapon_manual_actions.erase(weapon_id)

func update_fire_mode() -> void:
	if not weapon_manager or not weapon_manager.current_weapon:
		print("update_fire_mode: weapon_manager or current_weapon not available")
		return
	
	var weapon_data = weapon_manager.current_weapon
	var weapon_type = weapon_data.get("weapon_type", -1)
	var weapon_name = weapon_data.get("name", "Unknown")
	
	var is_turret_launcher = (weapon_type == 12) or weapon_data.get("is_turret_launcher", false)
	var is_shotgun = (weapon_type == 4)
	
	var new_fire_mode: WeaponFireMode = null
	
	if is_turret_launcher:
		print("Creating TurretLauncherFireMode for: ", weapon_name)
		new_fire_mode = TurretLauncherFireModeClass.new()
	elif is_shotgun:
		print("Creating ShotgunFireMode for: ", weapon_name)
		new_fire_mode = ShotgunFireModeClass.new()
	else:
		print("Creating StandardFireMode for: ", weapon_name)
		new_fire_mode = StandardFireModeClass.new()
	
	if new_fire_mode:
		new_fire_mode.initialize(weapon_manager, weapon_data)
		
		if current_fire_mode and current_fire_mode.fired.is_connected(_on_fire_mode_fired):
			current_fire_mode.fired.disconnect(_on_fire_mode_fired)
		
		current_fire_mode = new_fire_mode
		
		if current_fire_mode:
			current_fire_mode.fired.connect(_on_fire_mode_fired)
			print("Fire mode updated: ", current_fire_mode.get_script().resource_path)
			register_turret_mode_if_needed()

func try_fire() -> Dictionary:
	var result = {
		"success": false,
		"ammo_used": 0,
		"hits": [],
		"total_damage": 0
	}
	
	if _cannot_fire():
		return result
	
	var weapon_data = weapon_manager.current_weapon
	var weapon_type = weapon_data.get("weapon_type", -1)
	var is_melee = (weapon_manager.current_slot == -1) or (weapon_type == 6)
	var fire_rate = weapon_data.get("fire_rate", 0.3)
	
	if weapon_cooldowns.has(weapon_type):
		return result
	
	if weapon_manual_actions.has(weapon_type):
		return result
	
	if weapon_type == 11:
		var grenade_system = weapon_manager.get_node("WeaponGrenadeSystem")
		if grenade_system:
			var success = grenade_system.fire_grenade()
			if success:
				result.success = true
				result.ammo_used = 1
				weapon_cooldowns[weapon_type] = fire_rate
				_play_weapon_fire_sound(weapon_type, is_melee)
				var ammo_system = weapon_manager.get_node("WeaponAmmoSystem")
				weapon_fired.emit(weapon_manager.current_slot, ammo_system.ammo, ammo_system.max_ammo)
				_notify_after_fire()
			return result
		return result
	
	if weapon_type == 12 or weapon_data.get("is_turret_launcher", false):
		if not current_fire_mode or not current_fire_mode is TurretLauncherFireMode:
			update_fire_mode()
		
		if current_fire_mode and current_fire_mode is TurretLauncherFireMode:
			var fire_result = current_fire_mode.fire()
			if fire_result.success:
				result = fire_result
				weapon_cooldowns[weapon_type] = fire_rate
				_play_weapon_fire_sound(weapon_type, is_melee)
				var ammo_system = weapon_manager.get_node("WeaponAmmoSystem")
				weapon_fired.emit(weapon_manager.current_slot, ammo_system.ammo, ammo_system.max_ammo)
				_notify_after_fire()
				_check_auto_reload()
			return result
		return result
	
	if weapon_type == 4:
		if not current_fire_mode or not current_fire_mode is ShotgunFireMode:
			update_fire_mode()
		
		if current_fire_mode:
			var fire_result = current_fire_mode.fire()
			result = fire_result
			
			if result.success:
				weapon_cooldowns[weapon_type] = fire_rate
				_play_weapon_fire_sound(weapon_type, is_melee)
				var ammo_system = weapon_manager.get_node("WeaponAmmoSystem")
				weapon_fired.emit(weapon_manager.current_slot, ammo_system.ammo, ammo_system.max_ammo)
				_notify_after_fire()
				_check_auto_reload()
			return result
	
	if not current_fire_mode or _weapon_changed():
		update_fire_mode()
	
	if current_fire_mode:
		var fire_result = current_fire_mode.fire()
		result = fire_result
		
		if result.success:
			weapon_cooldowns[weapon_type] = fire_rate
			_play_weapon_fire_sound(weapon_type, is_melee)
			var ammo_system = weapon_manager.get_node("WeaponAmmoSystem")
			weapon_fired.emit(weapon_manager.current_slot, ammo_system.ammo, ammo_system.max_ammo)
			_notify_after_fire()
			_check_auto_reload()
	
	return result

func can_fire_weapon(weapon_type: int) -> bool:
	return not weapon_cooldowns.has(weapon_type)

func get_cooldown_remaining(weapon_type: int) -> float:
	return weapon_cooldowns.get(weapon_type, 0.0)

func apply_cooldown_to_weapon(weapon_type: int, cooldown_time: float) -> void:
	weapon_cooldowns[weapon_type] = cooldown_time

func start_manual_action(weapon_type: int, action_time: float) -> void:
	weapon_manual_actions[weapon_type] = action_time

func is_manual_action_active(weapon_type: int) -> bool:
	return weapon_manual_actions.has(weapon_type)

func clear_all_cooldowns() -> void:
	weapon_cooldowns.clear()
	weapon_manual_actions.clear()

func _play_weapon_fire_sound(weapon_type: int, is_melee: bool) -> void:
	if not AudioManager:
		return
	
	if is_melee or weapon_type == 6:
		AudioManager.play_melee_attack()
		return
	
	match weapon_type:
		3: AudioManager.play_weapon_sound(3, "shoot")
		4: AudioManager.play_weapon_sound(4, "shoot")
		5: AudioManager.play_weapon_sound(5, "shoot")
		7: AudioManager.play_weapon_sound(7, "shoot")
		8: AudioManager.play_weapon_sound(8, "shoot")
		9: AudioManager.play_weapon_sound(9, "shoot")
		10: AudioManager.play_weapon_sound(10, "shoot")
		11: AudioManager.play_weapon_sound(11, "shoot")
		12: AudioManager.play_weapon_sound(12, "shoot")
		20: AudioManager.play_weapon_sound(20, "shoot")
		_: AudioManager.play_sound("shoot")

func _cannot_fire() -> bool:
	if not weapon_manager:
		return true
	return (weapon_manager.is_reloading or 
			weapon_manager.current_weapon.is_empty() or 
			weapon_manager.get_node("WeaponSlotSystem").is_switching or
			weapon_manager._is_in_shop())

func _weapon_changed() -> bool:
	return false

func _notify_after_fire() -> void:
	var healing = weapon_manager.get_node_or_null("WeaponHealingIntegration")
	if healing:
		healing.notify_weapon_fired()

func _check_auto_reload() -> void:
	var ammo_system = weapon_manager.get_node("WeaponAmmoSystem")
	if ammo_system and ammo_system.ammo <= 0 and ammo_system.can_reload():
		weapon_manager.start_reload()

func _on_fire_mode_fired(hits: Array, total_damage: int) -> void:
	if total_damage > 0:
		weapon_manager.player_damage_updated.emit(total_damage)

func start_reload(slot: int, weapon_data: Dictionary, ammo_system) -> Dictionary:
	var result = {
		"started": false,
		"reload_time": 0,
		"slot": slot,
		"weapon_type": null
	}
	
	if not ammo_system:
		return result
	
	if not ammo_system.can_reload():
		if AudioManager:
			var weapon_type = _get_weapon_type_at_slot(slot)
			if weapon_type != null:
				AudioManager.play_weapon_sound(weapon_type, "empty")
			else:
				AudioManager.play_sound("empty")
		return result
	
	var slot_system = weapon_manager.get_node("WeaponSlotSystem")
	if slot_system:
		result.weapon_type = slot_system.get_weapon_at_slot(slot)
	
	result.reload_time = weapon_data.get("effective_reload_time", weapon_data.get("reload_time", 2.0))
	result.started = true
	
	if AudioManager:
		var weapon_type = result.weapon_type
		if weapon_type != null:
			AudioManager.play_weapon_sound(weapon_type, "reload")
		else:
			AudioManager.play_sound("reload")
	
	return result

func complete_reload(slot: int, weapon_data: Dictionary, ammo_system) -> Dictionary:
	var result = {
		"success": false,
		"ammo_added": 0
	}
	
	if not ammo_system:
		return result
	
	var ammo_needed = ammo_system.max_ammo - ammo_system.ammo
	
	if ammo_needed <= 0:
		return result
	
	var weapon_type = _get_weapon_type_at_slot(slot)
	
	if weapon_type == null:
		return result
	
	if not ammo_system.reserve_ammo.has(weapon_type):
		return result
	
	var ammo_available = ammo_system.reserve_ammo[weapon_type]
	
	if ammo_available <= 0:
		return result
	
	var ammo_to_reload = min(ammo_needed, ammo_available)
	
	ammo_system.use_reserve_ammo(weapon_type, ammo_to_reload)
	
	result.ammo_added = ammo_to_reload
	result.success = true
	
	weapon_reloaded.emit(slot)
	
	return result

func _get_weapon_type_at_slot(slot: int):
	var slot_system = weapon_manager.get_node("WeaponSlotSystem")
	if slot_system:
		return slot_system.get_weapon_at_slot(slot)
	return null

func debug_status() -> void:
	print("Fire System:")
	print("  Current mode: ", current_fire_mode.get_script().resource_path if current_fire_mode else "None")
	print("  Cooldowns: ", weapon_cooldowns)
	print("  Manual actions: ", weapon_manual_actions)

func get_current_fire_mode() -> WeaponFireMode:
	return current_fire_mode

func register_turret_mode_if_needed():
	if not weapon_manager:
		return
	
	if current_fire_mode and current_fire_mode is TurretLauncherFireMode:
		if weapon_manager.has_method("_register_turret_fire_mode"):
			weapon_manager._register_turret_fire_mode(current_fire_mode)
	else:
		if weapon_manager.has_method("_unregister_turret_fire_mode"):
			weapon_manager._unregister_turret_fire_mode()
