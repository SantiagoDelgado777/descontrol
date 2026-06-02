extends Node
class_name WeaponManager

signal weapon_changed(slot, weapon_data)
signal weapon_fired(slot, current_ammo, max_ammo)
signal weapon_reloaded(slot)
signal ammo_updated(ammo_value, max_ammo_value)
signal reserve_ammo_updated(reserve_ammo_value, weapon_type)
signal player_damage_updated(total_damage)
signal weapon_level_up(weapon_id: int, new_level: int)
signal weapon_experience_gained(weapon_id: int, exp_gained: int)
signal trajectory_toggled(visible: bool)

const MELEE_SLOT: int = -1
const MAX_SLOTS: int = 4
var _turret_fire_mode: TurretLauncherFireMode = null
enum WeaponActionType {
	MANUAL,
	SEMI_AUTO,
	AUTO
}
var _particle_pool_checked: bool = false
var ultra_low_mode: bool = false
var ammo_system
var slot_system
var fire_system
var damage_system
var decal_system
var portal_system
var grenade_system
var healing_integration

var _is_restoring: bool = false
var is_firing: bool = false
var is_reloading: bool = false
var reload_timer: float = 0.0
# var gundelay: float = 0.0  # ELIMINADO - Usamos cooldowns por arma en fire_system
var current_slot: int = MELEE_SLOT
var current_weapon_name: String = "fists"
var show_trajectory_global: bool = true
var is_animation_playing: bool = false
var is_manual_action: bool = false
var manual_action_timer: float = 0.0
var auto_fire_timer: float = 0.0
var trigger_reset_needed: bool = false

var current_weapon: Dictionary = {}
var weapon_slots: Array:
	get: return slot_system.weapon_slots if slot_system else [null, null, null, null]
	set(value):
		if slot_system: slot_system.weapon_slots = value

var equipped_weapons: Array:
	get: return slot_system.equipped_weapons if slot_system else [-1, -1, -1, -1]
	set(value):
		if slot_system: slot_system.equipped_weapons = value

var base_damage: int = 10

var ammo: int:
	get: return ammo_system.ammo if ammo_system else 0
	set(value): 
		if ammo_system: ammo_system.ammo = value

var max_ammo: int:
	get: return ammo_system.max_ammo if ammo_system else 0
	set(value):
		if ammo_system: ammo_system.max_ammo = value

var reserve_ammo: Dictionary:
	get: return ammo_system.get_reserve_ammo() if ammo_system else {}
	set(value):
		if ammo_system: ammo_system.reserve_ammo = value

var weapon_ammo_by_slot: Array:
	get: return ammo_system.get_weapon_ammo_by_slot() if ammo_system else [-1, -1, -1, -1]
	set(value):
		if ammo_system: ammo_system.weapon_ammo_by_slot = value

var weapon_ammo_preservation: Dictionary:
	get: return ammo_system.weapon_ammo_preservation if ammo_system else {}
	set(value):
		if ammo_system: ammo_system.weapon_ammo_preservation = value

var player_node: Node
var head: Node3D
var camera: Camera3D
var ray: RayCast3D
var gun2d: AnimatedSprite2D
var kick2d: AnimatedSprite2D

var weapon_level_system: WeaponLevelSystem
var weapon_upgrade_system: Node
var healing_manager: HealingManager

var portal_mode_active: bool = false
var portal_entrance: Node3D:
	get: return portal_system.portal_entrance if portal_system else null
	set(value):
		if portal_system: portal_system.portal_entrance = value

var portal_exit: Node3D:
	get: return portal_system.portal_exit if portal_system else null
	set(value):
		if portal_system: portal_system.portal_exit = value

var decal_scene:
	get: return decal_system.decal_scene if decal_system else null
	set(value):
		if decal_system: decal_system.decal_scene = value

var max_decals: int:
	get: return decal_system.MAX_DECALS if decal_system else 15

var decal_lifetime: float:
	get: return decal_system.DECAL_LIFETIME if decal_system else 25.0

var spawned_decals: Array:
	get: return decal_system.spawned_decals if decal_system else []

var decal_enabled: bool:
	get: return decal_system.decal_enabled if decal_system else true
	set(value):
		if decal_system: decal_system.decal_enabled = value

func initialize(player: Node) -> void:
	player_node = player
	_find_child_nodes()
	_find_external_systems()
	_create_subsystems()
	_connect_subsystem_signals()
	_configure_raycast()
	_connect_visuals()
	print("🔫 WeaponManager (MODULAR) inicializado")

func _connect_visuals() -> void:
	if player_node.has_node("WeaponVisuals"):
		var visuals = player_node.get_node("WeaponVisuals")
		print("✅ WeaponManager conectado con WeaponVisuals")

func _find_child_nodes() -> void:
	if player_node.has_node("Head"):
		head = player_node.head
	if player_node.has_node("Head/Camera3D"):
		camera = player_node.camera
	if player_node.has_node("Head/Camera3D/RayCast3D"):
		ray = player_node.ray
	if player_node.has_node("PlayerUI/GunBase/Gun"):
		gun2d = player_node.gun2d
	if player_node.has_node("PlayerUI/GunBase/KickAnimations"):
		kick2d = player_node.kick2d

func _find_external_systems() -> void:
	if player_node.has_node("HealingManager"):
		healing_manager = player_node.get_node("HealingManager")
		print("✅ WeaponManager conectado con HealingManager: ", healing_manager)
	weapon_level_system = player_node.get_node_or_null("WeaponLevelSystem")
	if not weapon_level_system:
		weapon_level_system = get_tree().get_first_node_in_group("WeaponLevelSystem")
	weapon_upgrade_system = player_node.get_node_or_null("WeaponUpgradeSystem")

func _create_subsystems() -> void:
	ammo_system = load("res://Resource/scripts/Systems/Weapon/WeaponAmmoSystem.gd").new()
	ammo_system.name = "WeaponAmmoSystem"
	add_child(ammo_system)
	ammo_system.initialize(self)
	
	slot_system = load("res://Resource/scripts/Systems/Weapon/WeaponSlotSystem.gd").new()
	slot_system.name = "WeaponSlotSystem"
	add_child(slot_system)
	slot_system.initialize(self)
	
	fire_system = load("res://Resource/scripts/Systems/Weapon/WeaponFireSystem.gd").new()
	fire_system.name = "WeaponFireSystem"
	add_child(fire_system)
	fire_system.initialize(self)
	
	damage_system = load("res://Resource/scripts/Systems/Weapon/WeaponDamageSystem.gd").new()
	damage_system.name = "WeaponDamageSystem"
	add_child(damage_system)
	damage_system.initialize(self)
	
	decal_system = load("res://Resource/scripts/Systems/Weapon/WeaponDecalSystem.gd").new()
	decal_system.name = "WeaponDecalSystem"
	add_child(decal_system)
	decal_system.initialize(self)
	
	portal_system = load("res://Resource/scripts/Systems/Weapon/WeaponPortalSystem.gd").new()
	portal_system.name = "WeaponPortalSystem"
	add_child(portal_system)
	portal_system.initialize(self)
	
	grenade_system = load("res://Resource/scripts/Systems/Weapon/WeaponGrenadeSystem.gd").new()
	grenade_system.name = "WeaponGrenadeSystem"
	add_child(grenade_system)
	grenade_system.initialize(self)
	
	healing_integration = load("res://Resource/scripts/Systems/Weapon/WeaponHealingIntegration.gd").new()
	healing_integration.name = "WeaponHealingIntegration"
	add_child(healing_integration)
	healing_integration.initialize(self)

func _connect_subsystem_signals() -> void:
	ammo_system.ammo_updated.connect(_on_ammo_updated_from_system)
	ammo_system.reserve_ammo_updated.connect(_on_reserve_ammo_updated_from_system)
	slot_system.weapon_changed.connect(_on_weapon_changed_from_system)
	fire_system.weapon_fired.connect(_on_weapon_fired_from_system)
	fire_system.weapon_reloaded.connect(_on_weapon_reloaded_from_system)
	damage_system.player_damage_updated.connect(_on_player_damage_updated_from_system)

func _configure_raycast() -> void:
	if not ray:
		return
	ray.enabled = true
	ray.collision_mask = 0b011
	ray.target_position = Vector3(0, 0, -50)
	ray.hit_from_inside = true
	print("✅ RayCast configurado correctamente")

func _on_ammo_updated_from_system(ammo_value: int, max_ammo_value: int) -> void:
	ammo_updated.emit(ammo_value, max_ammo_value)

func _on_reserve_ammo_updated_from_system(reserve_value: int, weapon_type: int) -> void:
	reserve_ammo_updated.emit(reserve_value, weapon_type)

func _on_weapon_changed_from_system(slot: int, weapon_data: Dictionary) -> void:
	current_slot = slot
	current_weapon = weapon_data
	
	if fire_system:
		print("🔄 WeaponManager: Arma cambiada a ", current_weapon.get("name", "Desconocida"), " - Actualizando fire mode")
		fire_system.update_fire_mode()
	
	weapon_changed.emit(slot, weapon_data)

func _on_weapon_fired_from_system(slot: int, current_ammo: int, max_ammo: int) -> void:
	weapon_fired.emit(slot, current_ammo, max_ammo)

func _on_weapon_reloaded_from_system(slot: int) -> void:
	weapon_reloaded.emit(slot)

func _on_player_damage_updated_from_system(damage: int) -> void:
	player_damage_updated.emit(damage)

func initialize_default_state() -> void:
	slot_system.initialize_default_state()
	
	# Inicializar reservas según configuración de cada arma
	ammo_system.reserve_ammo = {}
	for weapon_id in [3, 4, 5, 7, 8, 9, 10, 11, 12, 20]:
		var start_ammo = get_reserve_start_for_weapon(weapon_id)
		if start_ammo > 0:
			ammo_system.reserve_ammo[weapon_id] = start_ammo
	
	current_slot = MELEE_SLOT
	_set_melee_weapon_data()
	print("🔫 Estado de armas por defecto inicializado")

func _set_melee_weapon_data() -> void:
	current_weapon = {
		"name": "Vacío",
		"damage": 10,
		"is_melee": true,
		"animation_base": "fists",
		"weapon_type": MELEE_SLOT,
		"action_type": WeaponActionType.MANUAL
	}
	current_weapon_name = "fists"
	if ammo_system:
		ammo_system.ammo = 0
		ammo_system.max_ammo = 0

func process(delta: float) -> void:
	_update_timers(delta)
	
	var action_type = current_weapon.get("action_type", WeaponActionType.SEMI_AUTO)
	
	match action_type:
		WeaponActionType.MANUAL:
			_process_manual_weapon(delta)
		WeaponActionType.SEMI_AUTO:
			_process_semi_auto_weapon(delta)
		WeaponActionType.AUTO:
			_process_auto_weapon(delta)
	
	if Input.is_action_just_pressed("reload") and can_reload():
		start_reload()

func _update_timers(delta: float) -> void:
	# gundelay eliminado - los cooldowns se manejan en fire_system
	
	if auto_fire_timer > 0:
		auto_fire_timer -= delta
	
	if manual_action_timer > 0:
		manual_action_timer -= delta
		if manual_action_timer <= 0 and is_manual_action:
			is_manual_action = false
			print("🔧 Acción manual completada")
	
	if reload_timer > 0:
		reload_timer -= delta
		if reload_timer <= 0 and is_reloading:
			_complete_reload()

func _process_manual_weapon(delta: float) -> void:
	if Input.is_action_just_pressed("Fire") and can_fire_manual():
		try_fire()
	elif Input.is_action_just_pressed("manual_action") and is_manual_action:
		_perform_manual_action()

func can_fire_manual() -> bool:
	if is_reloading or _is_weapon_switching() or _is_in_shop():
		return false
	if is_manual_action or manual_action_timer > 0:
		return false
	# gundelay eliminado
	return true

func _perform_manual_action() -> void:
	if not is_manual_action:
		return
	var action_time = current_weapon.get("manual_action_time", 0.5)
	manual_action_timer = action_time
	play_manual_action_animation()
	print("🔧 Accionando mecanismo manual... (", action_time, "s)")

func play_manual_action_animation() -> void:
	if not gun2d:
		print("❌ gun2d es null")
		return
	
	print("🔧 DEBUG: current_weapon_name = ", current_weapon_name)
	var action_anim = current_weapon_name + "_manual_action"
	print("🎬 Buscando: ", action_anim)
	
	if gun2d.sprite_frames:
		var anims = gun2d.sprite_frames.get_animation_names()
		print("   Animaciones disponibles: ", anims)
		
		if gun2d.sprite_frames.has_animation(action_anim):
			gun2d.play(action_anim)
			print("🎬 Reproduciendo acción manual: ", action_anim)
		else:
			print("⚠️ No existe: ", action_anim)
	else:
		print("❌ gun2d.sprite_frames es null")

func _process_semi_auto_weapon(delta: float) -> void:
	if Input.is_action_just_released("Fire"):
		trigger_reset_needed = false
	if Input.is_action_just_pressed("Fire") and not trigger_reset_needed and can_fire_semi():
		try_fire()
		trigger_reset_needed = true

func can_fire_semi() -> bool:
	if is_reloading or _is_weapon_switching() or _is_in_shop():
		return false
	# gundelay eliminado
	return true

func _process_auto_weapon(delta: float) -> void:
	if Input.is_action_pressed("Fire") and can_fire_auto():
		try_fire()

func can_fire_auto() -> bool:
	if is_reloading or _is_weapon_switching() or _is_in_shop():
		return false
	if auto_fire_timer > 0:
		return false
	return true

# ========== TRY_FIRE CORREGIDA ==========
func try_fire() -> bool:
	print("\n🔫 ========== WEAPONMANAGER.TRY_FIRE ==========")
	print("🔫 Arma actual: ", current_weapon.get("name", "Desconocida"))
	print("🔫 Tipo de arma: ", current_weapon.get("weapon_type", -1))
	print("🔫 Slot actual: ", current_slot)
	
	var action_type = current_weapon.get("action_type", WeaponActionType.SEMI_AUTO)
	var fire_rate = current_weapon.get("fire_rate", 0.3)
	var weapon_id = current_weapon.get("weapon_type", -1)
	
	# 🔥 VERIFICAR COOLDOWN POR ARMA EN EL FIRE_SYSTEM
	if fire_system and fire_system.has_method("can_fire_weapon") and not fire_system.can_fire_weapon(weapon_id):
		print("❌ DISPARO BLOQUEADO - Arma en cooldown en fire_system")
		return false
	
	if action_type == WeaponActionType.MANUAL and (is_manual_action or manual_action_timer > 0):
		print("❌ DISPARO BLOQUEADO - Arma manual en acción")
		return false
	
	if is_reloading:
		print("❌ DISPARO BLOQUEADO - Recargando")
		return false
	
	if _is_weapon_switching():
		print("❌ DISPARO BLOQUEADO - Cambiando de arma")
		return false
	
	if _is_in_shop():
		print("❌ DISPARO BLOQUEADO - En tienda")
		return false
	
	print("✅ Validaciones pasadas - Intentando disparar...")
	
	var result = fire_system.try_fire()
	
	if result.success:
		match action_type:
			WeaponActionType.MANUAL:
				is_manual_action = true
				print("🔫 Disparo MANUAL - Acciona el mecanismo")
			WeaponActionType.SEMI_AUTO:
				print("🔫 Disparo SEMIAUTOMÁTICO")
			WeaponActionType.AUTO:
				print("🔫 Disparo AUTOMÁTICO")
		
		_play_weapon_shoot_sound()
		play_shoot_animation()
		
		print("✅ Disparo EXITOSO")
		return true
	else:
		print("❌ fire_system.try_fire() falló")
		return false

func debug_weapon_state() -> void:
	print("\n=== 🔫 DEBUG ESTADO DEL ARMA ===")
	print("Arma actual: ", current_weapon.get("name", "Ninguna"))
	print("Tipo: ", current_weapon.get("weapon_type", -1))
	print("Slot: ", current_slot)
	print("Munición: ", ammo, "/", max_ammo)
	print("is_reloading: ", is_reloading)
	print("is_manual_action: ", is_manual_action)
	print("manual_action_timer: ", manual_action_timer)
	print("auto_fire_timer: ", auto_fire_timer)
	print("is_firing: ", is_firing)
	
	# Verificar cooldowns en fire_system
	if fire_system and fire_system.has_method("debug_status"):
		fire_system.debug_status()
	
	print("================================\n")

func _play_weapon_shoot_sound() -> void:
	if not AudioManager:
		return
	
	var weapon_type = current_weapon.get("weapon_type", -1)
	
	# Caso especial: manos/melee
	if current_slot == MELEE_SLOT or weapon_type == 6:
		AudioManager.play_melee_attack()
		return
	
	# Armas normales
	if weapon_type != -1:
		AudioManager.play_weapon_sound(weapon_type, "shoot")
	else:
		AudioManager.play_sound("shoot")

func _play_weapon_reload_sound() -> void:
	if not AudioManager:
		return
	
	var weapon_type = current_weapon.get("weapon_type", -1)
	
	if weapon_type != -1:
		AudioManager.play_weapon_sound(weapon_type, "reload")
	else:
		AudioManager.play_sound("reload")

func _play_weapon_switch_sound() -> void:
	if not AudioManager:
		return
	
	AudioManager.play_weapon_switch()

func _play_weapon_empty_sound() -> void:
	if not AudioManager:
		return
	
	var weapon_type = current_weapon.get("weapon_type", -1)
	
	if weapon_type != -1:
		AudioManager.play_weapon_sound(weapon_type, "empty")
	else:
		AudioManager.play_sound("empty")

func can_reload() -> bool:
	return ammo_system.can_reload()

func start_reload() -> void:
	if is_reloading or current_weapon.is_empty() or ammo == max_ammo or _is_weapon_switching() or _is_in_shop():
		return
	
	if is_manual_action:
		is_manual_action = false
		manual_action_timer = 0
	
	var weapon_type = slot_system.get_weapon_at_slot(current_slot)
	if weapon_type == null:
		return
	
	# 🔥 REPRODUCIR SONIDO DE RECARGA
	_play_weapon_reload_sound()
	
	if weapon_type == 11:
		print("💣 Iniciando recarga de lanzagranadas...")
		if grenade_system:
			grenade_system.start_reload()
			return
	
	var reload_result = fire_system.start_reload(current_slot, current_weapon, ammo_system)
	if not reload_result.started:
		return
	
	is_reloading = true
	_set_reloading_state(true)
	reload_timer = reload_result.reload_time
	play_reload_animation()

func _complete_reload() -> void:
	if not is_reloading:
		return
	
	var slot = current_slot
	var weapon_type_before = slot_system.get_weapon_at_slot(slot)
	
	if not _validate_reload_completion(slot, weapon_type_before):
		is_reloading = false
		_set_reloading_state(false)
		return
	
	var reload_result = fire_system.complete_reload(slot, current_weapon, ammo_system)
	
	if reload_result.success:
		ammo_system.apply_reload(reload_result.ammo_added)
		healing_integration.notify_reload()
	
	is_reloading = false
	_set_reloading_state(false)
	reload_timer = 0.0

func _validate_reload_completion(slot: int, weapon_type_before) -> bool:
	var weapon_type = slot_system.get_weapon_at_slot(slot)
	var weapon_type_before_int = -1
	
	if weapon_type_before != null:
		weapon_type_before_int = int(weapon_type_before)
	
	var current_weapon_type_int = -1
	if weapon_type != null:
		current_weapon_type_int = int(weapon_type)
	
	return (current_slot == slot and 
			current_weapon_type_int == weapon_type_before_int and
			not current_weapon.is_empty())


func switch_weapon(slot: int) -> bool:
	var old_slot = current_slot
	
	# 🔥 REPRODUCIR SONIDO DE CAMBIO DE ARMA
	_play_weapon_switch_sound()
	
	play_weapon_switch_animation()
	
	var result = slot_system.switch_weapon(slot)
	
	if result.success:
		is_manual_action = false
		manual_action_timer = 0
		auto_fire_timer = 0
		trigger_reset_needed = false
		
		if old_slot != result.slot and old_slot >= 0 and healing_integration:
			print("🧹 Desactivando efectos del slot anterior: ", old_slot)
			healing_integration.clear_weapon_effects(old_slot)
		
		if result.slot >= 0 and healing_integration:
			print("✨ Reactivando efectos del nuevo slot: ", result.slot)
			healing_integration.reactivate_weapon_effects(result.slot)
		
		current_slot = result.slot
		current_weapon = result.weapon_data
		ammo_system.set_current_weapon(current_weapon)
		ammo_system.load_ammo_for_slot(current_slot)
		damage_system.update_damage(current_weapon)
		
		current_weapon_name = current_weapon.get("animation_base", "pistol")
		var weapon_type = current_weapon.get("weapon_type", -1)
		
		_update_weapon_visuals_position(current_weapon_name)
		_update_headbob_manager_weapon(weapon_type)
		
		play_idle_animation()
		
		weapon_changed.emit(current_slot, current_weapon)
		ammo_updated.emit(ammo, max_ammo)
		player_damage_updated.emit(get_total_damage())
		
		if weapon_type != -1 and reserve_ammo.has(weapon_type):
			reserve_ammo_updated.emit(reserve_ammo[weapon_type], weapon_type)
		
		print("✅ Cambio completado a: ", current_weapon.get("name", "Desconocida"), " - Posición actualizada")
	
	return result.success

# 🔥 NUEVA FUNCIÓN AUXILIAR PARA ACTUALIZAR POSICIÓN DEL ARMA
func _update_weapon_visuals_position(weapon_name: String) -> void:
	if not player_node:
		return
	
	var visuals = player_node.get_node_or_null("WeaponVisuals")
	if visuals and visuals.has_method("set_weapon_position"):
		visuals.set_weapon_position(weapon_name)
		print("📍 WeaponVisuals actualizado con posición para: ", weapon_name)


# En WeaponManager.gd

func equip_weapon_to_slot(weapon_id: int, slot: int = -1) -> bool:
	# 🔥 CREAR RESERVA ANTES DE INICIALIZAR MUNICIÓN
	var ammo_type_id = get_ammo_type_for_weapon(weapon_id)
	var start_reserve = get_reserve_start_for_weapon(weapon_id)
	
	if start_reserve > 0 and ammo_type_id != -1:
		if not ammo_system.reserve_ammo.has(ammo_type_id) or ammo_system.reserve_ammo[ammo_type_id] == 0:
			ammo_system.reserve_ammo[ammo_type_id] = start_reserve
			print("   📦 Reserva de munición creada para arma ", weapon_id, ": ", start_reserve)
			ammo_system.reserve_ammo_updated.emit(start_reserve, ammo_type_id)
	
	var result = slot_system.equip_weapon_to_slot(weapon_id, slot)
	
	if result.success:
		# Ahora la reserva YA EXISTE cuando se llama a initialize_weapon_ammo
		ammo_system.initialize_weapon_ammo(weapon_id, result.slot)
		switch_weapon(result.slot)
		_notify_inventory_update()
		print("✅ Arma equipada exitosamente - ID: ", weapon_id, " en slot: ", result.slot)
	
	return result.success
func equip_weapon_with_healing(weapon_id: int, slot: int) -> bool:
	print("\n🔫 equip_weapon_with_healing() llamado para arma ", weapon_id, " slot ", slot)
	
	if not healing_integration:
		print("   ❌ healing_integration no disponible")
		return false
	
	var weapon_data = get_weapon_data(weapon_id)
	var equip_result = slot_system.equip_weapon_to_slot(weapon_id, slot)
	
	if not equip_result.success:
		print("   ❌ slot_system.equip_weapon_to_slot() falló")
		return false
	
	print("   ✅ Arma equipada en slot ", equip_result.slot)
	ammo_system.initialize_weapon_ammo(weapon_id, equip_result.slot)
	
	print("   🧹 Limpiando efectos previos del slot ", equip_result.slot)
	healing_integration.clear_weapon_effects(equip_result.slot)
	
	if weapon_data and weapon_data.has("healing_effects"):
		print("   🩸 Efectos curativos encontrados: ", weapon_data.healing_effects.size())
		healing_integration.register_weapon_effects(equip_result.slot, weapon_data)
	
	print("   🔄 Cambiando al arma equipada...")
	switch_weapon(equip_result.slot)
	_notify_inventory_update()
	
	print("✅ Arma equipada exitosamente - ID: ", weapon_id, " en slot: ", equip_result.slot)
	return true

func unequip_weapon_from_slot(slot_index: int, inventory: Array) -> bool:
	# 🔥 Cuando se desequipa un arma (por venta), eliminar efectos permanentemente
	if healing_integration:
		print("   🧹 Eliminando efectos permanentemente del slot ", slot_index)
		healing_integration.remove_weapon_effects_permanently(slot_index)
	
	var result = slot_system.unequip_weapon_from_slot(slot_index, inventory)
	
	if result:
		if slot_index == current_slot:
			var next_slot = _find_next_available_weapon()
			if next_slot != -1:
				switch_weapon(next_slot)
			else:
				_activate_melee_mode()
		_notify_inventory_update()
	
	return result

func _find_next_available_weapon() -> int:
	for i in range(weapon_slots.size()):
		if weapon_slots[i] != null and weapon_slots[i] != -1:
			return i
	return -1

func _notify_inventory_update() -> void:
	if player_node and player_node.has_node("InventoryManager"):
		var inv = player_node.get_node("InventoryManager")
		if inv.has_method("get_inventory"):
			player_node.inventory_updated.emit(inv.get_inventory())
		if inv.has_method("get_equipped_weapons"):
			player_node.equipped_weapons_updated.emit(inv.get_equipped_weapons())

func _activate_melee_mode() -> bool:
	print("👊 Activando modo melee")
	current_slot = MELEE_SLOT
	_set_melee_weapon_data()
	weapon_changed.emit(MELEE_SLOT, current_weapon)
	ammo_updated.emit(0, 0)
	player_damage_updated.emit(10)
	return true

func get_weapon_data(weapon_id: int) -> Dictionary:
	if ItemDatabase and ItemDatabase.ITEM_DATA.has(weapon_id):
		return ItemDatabase.ITEM_DATA[weapon_id]
	return {}

func notify_weapon_fired() -> void:
	if healing_integration:
		healing_integration.notify_weapon_fired()

func notify_enemy_hit(damage: int) -> void:
	if healing_integration:
		healing_integration.notify_enemy_hit(damage)

func notify_enemy_killed() -> void:
	if healing_integration:
		healing_integration.notify_enemy_killed()

func notify_reload() -> void:
	if healing_integration:
		healing_integration.notify_reload()

func add_ammo(amount: int, weapon_type: int = -1) -> void:
	"""Añade munición - Si weapon_type es -1, usa el arma actual"""
	print("🔫 add_ammo llamado - Cantidad: ", amount, " Tipo específico: ", weapon_type)
	
	var ammo_type = weapon_type
	
	# CASO 1: Tipo específico (ej: granada tipo 11)
	if ammo_type != -1:
		print("   → Usando tipo específico: ", ammo_type)
		ammo_system.add_reserve_ammo(amount, ammo_type)
		
		# Si el arma actual es de este tipo, actualizar UI
		var current_weapon_type = current_weapon.get("weapon_type", -1)
		if current_weapon_type == ammo_type:
			ammo_updated.emit(ammo, max_ammo)
			var reserve = ammo_system.get_reserve_ammo_for_weapon(ammo_type)
			reserve_ammo_updated.emit(reserve, ammo_type)
		
		print("   ✅ Añadido ", amount, " de munición tipo ", ammo_type)
		return
	
	# CASO 2: Munición genérica - usar arma actual
	ammo_type = current_weapon.get("weapon_type", -1)
	print("   → Munición genérica para arma actual: ", ammo_type)
	
	# Si el arma actual son las manos (tipo -1), buscar primera arma equipada
	if ammo_type == -1 or ammo_type == 6:
		var first_weapon = _get_first_equipped_weapon()
		if first_weapon != -1:
			ammo_type = first_weapon
			print("   → Redirigiendo a primera arma equipada: ", ammo_type)
		else:
			print("   ⚠️ No hay arma equipada - Munición perdida")
			return
	
	if ammo_type == -1 or ammo_type == 6:
		print("   ⚠️ No hay arma válida para recibir munición")
		return
	
	# Añadir a la reserva
	ammo_system.add_reserve_ammo(amount, ammo_type)
	
	# Si es el arma actual, intentar recargar automáticamente
	var current_weapon_type = current_weapon.get("weapon_type", -1)
	if ammo_type == current_weapon_type and current_weapon_type != -1 and current_weapon_type != 6:
		var space_in_magazine = max_ammo - ammo
		if space_in_magazine > 0:
			var to_add_to_magazine = min(amount, space_in_magazine)
			ammo += to_add_to_magazine
			ammo_updated.emit(ammo, max_ammo)
			print("   ✅ Añadido ", to_add_to_magazine, " al cargador. Total: ", ammo, "/", max_ammo)

func _get_first_equipped_weapon() -> int:
	"""Obtiene la primera arma equipada que no sean las manos"""
	for i in range(weapon_slots.size()):
		var weapon_id = weapon_slots[i]
		if weapon_id != null and weapon_id != -1 and weapon_id != 6:
			return weapon_id
	return -1
func get_ammo_info() -> Dictionary:
	return ammo_system.get_ammo_info(current_slot)

func get_current_reserve_ammo() -> int:
	var weapon_type = slot_system.get_weapon_at_slot(current_slot) if current_slot >= 0 else null
	if weapon_type != null and reserve_ammo.has(weapon_type):
		return reserve_ammo[weapon_type]
	return 0

func preserve_weapon_ammo_for_type(weapon_type: int, ammo_count: int) -> void:
	ammo_system.preserve_weapon_ammo(weapon_type, ammo_count)

func _get_preserved_ammo_for_type(weapon_type: int) -> int:
	return ammo_system._get_preserved_ammo(weapon_type)

func update_ammo(new_ammo: int) -> void:
	ammo_system.ammo = new_ammo
	ammo_updated.emit(ammo, max_ammo)
	
	var weapon_type = current_weapon.get("weapon_type", -1) if current_weapon else -1
	if weapon_type != -1 and reserve_ammo.has(weapon_type):
		reserve_ammo_updated.emit(reserve_ammo[weapon_type], weapon_type)

func get_total_damage() -> int:
	return damage_system.get_total_damage(current_weapon)

func _process_enemy_kill(enemy_type: String, experience: int = 25):
	print("🎯 [WeaponManager] _process_enemy_kill - Tipo: ", enemy_type, " EXP: ", experience)
	
	var money_earned = experience * 2
	print("💰 [WeaponManager] Añadiendo dinero: ", money_earned)
	
	if GLOBAL and GLOBAL.has_method("add_money_global"):
		GLOBAL.add_money_global(money_earned, "enemy_kill")
		print("   ✅ Dinero añadido vía GLOBAL")
	else:
		PlayerState.add_money(money_earned)
		print("   ✅ Dinero añadido vía PlayerState")
	
	var weapon_id = _determine_weapon_id_for_exp(enemy_type)
	if weapon_level_system and weapon_id != -1:
		print("   ➕ Añadiendo ", experience, " EXP al arma ", weapon_id)
		weapon_level_system.add_experience(weapon_id, experience)
	else:
		print("   ❌ No se pudo añadir experiencia - weapon_level_system: ", weapon_level_system, " weapon_id: ", weapon_id)
	
func _determine_weapon_id_for_exp(enemy_type: String) -> int:
	if not current_weapon.is_empty():
		var weapon_id = current_weapon.get("weapon_type", -1)
		if weapon_id != -1 and weapon_id != null:
			return weapon_id
	if current_slot >= 0:
		var weapon_id = slot_system.get_weapon_at_slot(current_slot)
		if weapon_id != -1 and weapon_id != null:
			return weapon_id
	return _map_enemy_type_to_weapon_id(enemy_type)

func _map_enemy_type_to_weapon_id(enemy_type: String) -> int:
	match enemy_type:
		"fist", "melee", "basic", "rusher", "fast", "stalker", "berserker":
			return 6
		"sniper":
			return 5
		"tank":
			return 4
		"grenadier":
			return 11
		_:
			if current_slot >= 0:
				return slot_system.get_weapon_at_slot(current_slot)
	return 3

func _on_weapon_level_up(weapon_id: int, new_level: int) -> void:
	weapon_level_up.emit(weapon_id, new_level)
	if current_weapon.get("weapon_type", -1) == weapon_id:
		slot_system._apply_weapon_bonuses(weapon_id, current_weapon)
		weapon_changed.emit(current_slot, current_weapon)
		AudioManager.play_sound("level_up")

func _on_weapon_experience_gained(weapon_id: int, exp_gained: int) -> void:
	weapon_experience_gained.emit(weapon_id, exp_gained)

func _handle_portal_fire(portal_mode: int) -> bool:
	return portal_system.fire_portal(portal_mode)

func _clear_portals() -> void:
	portal_system.clear_portals()

func _handle_grenade_launcher_fire() -> bool:
	return grenade_system.fire_grenade()

func toggle_trajectory() -> void:
	show_trajectory_global = not show_trajectory_global
	grenade_system.set_trajectory_visible(show_trajectory_global)
	trajectory_toggled.emit(show_trajectory_global)

func get_current_weapon() -> Dictionary:
	return current_weapon.duplicate()

func get_weapon_slots() -> Array:
	return slot_system.get_weapon_slots()

func get_equipped_weapons() -> Array:
	return slot_system.get_equipped_weapons()

func get_weapon_ammo_by_slot() -> Array:
	return ammo_system.get_weapon_ammo_by_slot()

func get_reserve_ammo() -> Dictionary:
	return ammo_system.get_reserve_ammo()

func get_max_ammo_for_weapon(weapon_id: int) -> int:
	"""Obtiene la capacidad máxima del cargador para un arma"""
	match weapon_id:
		3: return 12   # Pistola
		4: return 6    # Escopeta
		5: return 30   # Subfusil
		7: return 2    # Portal Gun
		8: return 10   # Generador de armas
		9: return 4    # Lanzacohetes
		10: return 5   # Francotirador
		11: return 5   # Lanzagranadas
		12: return 6   # Lanza torretas
		20: return 30  # Vampire Rifle
		_: return 12   # Valor por defecto
func is_melee_mode() -> bool:
	return current_slot == MELEE_SLOT

func can_fire() -> bool:
	return not is_reloading and not current_weapon.is_empty() and not _is_weapon_switching() and not _is_in_shop()

func _can_shoot() -> bool:
	if not player_node:
		return true
	if player_node.has_method("is_firing_blocked"):
		return not player_node.is_firing_blocked()
	return true

func _is_weapon_switching() -> bool:
	return slot_system.is_switching

func _is_in_shop() -> bool:
	return player_node.has_method("is_in_shop") and player_node.in_shop

func _set_reloading_state(reloading: bool) -> void:
	if player_node.has_method("set_reloading_state"):
		player_node.set_reloading_state(reloading)

func _equip_fists() -> bool:
	print("⚠️ Los puños no son un item equipable")
	return false

func _equip_fists_to_slot(slot: int) -> bool:
	return slot_system.equip_fists_to_slot(slot)

func _activate_fists_mode() -> bool:
	print("👊 Activando modo melee")
	current_slot = MELEE_SLOT
	_set_melee_weapon_data()
	weapon_changed.emit(MELEE_SLOT, current_weapon)
	ammo_updated.emit(0, 0)
	player_damage_updated.emit(10)
	return true

func has_fists_equipped() -> bool:
	return slot_system.has_fists_equipped()

func get_fists_slot() -> int:
	return slot_system.get_fists_slot()

func _swap_weapon_slots_with_ammo_preservation(slot_a: int, slot_b: int) -> bool:
	var weapon_a = weapon_slots[slot_a]
	var weapon_b = weapon_slots[slot_b]
	var ammo_a = weapon_ammo_by_slot[slot_a]
	var ammo_b = weapon_ammo_by_slot[slot_b]
	
	if weapon_a != null:
		preserve_weapon_ammo_for_type(weapon_a, ammo_a)
	if weapon_b != null:
		preserve_weapon_ammo_for_type(weapon_b, ammo_b)
	
	weapon_slots[slot_a] = weapon_b
	weapon_slots[slot_b] = weapon_a
	equipped_weapons[slot_a] = weapon_b if weapon_b != null else -1
	equipped_weapons[slot_b] = weapon_a if weapon_a != null else -1
	
	if weapon_slots[slot_a] != null:
		var preserved_ammo_a = _get_preserved_ammo_for_type(weapon_slots[slot_a])
		if preserved_ammo_a != -1:
			weapon_ammo_by_slot[slot_a] = preserved_ammo_a
	
	if weapon_slots[slot_b] != null:
		var preserved_ammo_b = _get_preserved_ammo_for_type(weapon_slots[slot_b])
		if preserved_ammo_b != -1:
			weapon_ammo_by_slot[slot_b] = preserved_ammo_b
	
	return true

func get_save_data() -> Dictionary:
	return {
		"current_slot": current_slot,
		"weapon_slots": weapon_slots.duplicate(),
		"weapon_ammo_by_slot": weapon_ammo_by_slot.duplicate(),
		"reserve_ammo": reserve_ammo.duplicate(),
		"equipped_weapons": equipped_weapons.duplicate()
	}

func load_save_data(data: Dictionary) -> void:
	print("🔫 WeaponManager - Cargando datos de guardado...")
	
	if data.has("current_slot"):
		current_slot = int(data.current_slot)
	
	if data.has("weapon_slots"):
		weapon_slots = _convert_save_array(data.weapon_slots)
	
	if data.has("weapon_ammo_by_slot"):
		weapon_ammo_by_slot = _convert_save_array(data.weapon_ammo_by_slot, -1)
		if ammo_system:
			ammo_system.weapon_ammo_by_slot = weapon_ammo_by_slot
	
	if data.has("reserve_ammo"):
		reserve_ammo = {}
		for weapon_type in data.reserve_ammo:
			reserve_ammo[int(weapon_type)] = int(data.reserve_ammo[weapon_type])
		if ammo_system:
			ammo_system.reserve_ammo = reserve_ammo
	
	if data.has("equipped_weapons"):
		equipped_weapons = _convert_save_array(data.equipped_weapons, -1)
		if slot_system:
			slot_system.equipped_weapons = equipped_weapons
	
	if current_slot != MELEE_SLOT and current_slot < weapon_slots.size() and weapon_slots[current_slot] != null:
		switch_weapon(current_slot)

func _convert_save_array(arr: Array, default_null_value = null) -> Array:
	var result = []
	for value in arr:
		if value == null:
			result.append(default_null_value)
		else:
			result.append(int(value))
	return result

func verify_ammo_integrity() -> int:
	return ammo_system.verify_ammo_integrity(weapon_slots)

func debug_raycast_info() -> void:
	fire_system.debug_raycast_info()

func debug_status() -> void:
	print("=== 🔫 DEBUG WEAPON MANAGER ===")
	print("Slot actual: ", current_slot)
	print("Arma actual: ", current_weapon.get("name", "Ninguna"))
	print("Tipo acción: ", current_weapon.get("action_type", "SEMI_AUTO"))
	print("Munición: ", ammo, "/", max_ammo)
	print("Recargando: ", is_reloading)
	print("Manual action: ", is_manual_action)
	print("Auto timer: ", auto_fire_timer)
	print("Trigger reset: ", trigger_reset_needed)

func debug_healing_integration() -> void:
	print("\n=== 🔫 DEBUG WEAPON MANAGER HEALING ===")
	var healing_integration = null
	for child in get_children():
		if child is WeaponHealingIntegration:
			healing_integration = child
			break
	
	if not healing_integration:
		print("❌ WeaponHealingIntegration NO encontrado")
		return
	
	if healing_integration.has_method("debug_status"):
		healing_integration.debug_status()
	
	print("\nHealingManager: ", healing_manager if healing_manager else "❌ No disponible")
	print("Arma actual: ", current_weapon.get("name", "Ninguna"))
	print("¿Tiene healing_effects? ", current_weapon.has("healing_effects"))

func play_shoot_animation() -> void:
	if not gun2d:
		return
	
	var shoot_anim = current_weapon_name + "_shoot"
	
	if not gun2d.sprite_frames or not gun2d.sprite_frames.has_animation(shoot_anim):
		print("⚠️ Animación no encontrada: ", shoot_anim, " usando pistol_shoot")
		shoot_anim = "pistol_shoot"
	
	if gun2d.sprite_frames and gun2d.sprite_frames.has_animation(shoot_anim):
		is_animation_playing = true
		gun2d.play(shoot_anim)
		var frame_count = gun2d.sprite_frames.get_frame_count(shoot_anim)
		var fps = gun2d.sprite_frames.get_animation_speed(shoot_anim)
		var duration = frame_count / fps if fps > 0 else 0.1
		
		var timer = get_tree().create_timer(duration)
		timer.timeout.connect(_on_shoot_animation_timer_timeout)
	else:
		print("⚠️ Animación no encontrada: ", shoot_anim)

func _on_shoot_animation_timer_timeout() -> void:
	if not is_reloading and not _is_weapon_switching():
		play_idle_animation()

func play_reload_animation() -> void:
	if not gun2d:
		return
	
	var reload_anim = current_weapon_name + "_reload"
	print("🎬 Buscando animación de recarga: ", reload_anim)
	
	if gun2d.sprite_frames and gun2d.sprite_frames.has_animation(reload_anim):
		gun2d.play(reload_anim)
		print("🎬 Reproduciendo recarga: ", reload_anim)
	else:
		print("⚠️ Animación de recarga no encontrada: ", reload_anim)
		print("   Animaciones disponibles: ", gun2d.sprite_frames.get_animation_names() if gun2d.sprite_frames else "null")

func play_weapon_switch_animation() -> void:
	if not gun2d:
		return
	var switch_anim = current_weapon_name + "_switch"
	if gun2d.sprite_frames and gun2d.sprite_frames.has_animation(switch_anim):
		gun2d.play(switch_anim)
		await get_tree().create_timer(0.2).timeout
		play_idle_animation()

func play_idle_animation() -> void:
	if not gun2d:
		return
	
	var idle_anim = current_weapon_name + "_idle"
	
	if not gun2d.sprite_frames or not gun2d.sprite_frames.has_animation(idle_anim):
		print("⚠️ Animación no encontrada: ", idle_anim, " usando pistol_idle")
		idle_anim = "pistol_idle"
	
	if gun2d.sprite_frames and gun2d.sprite_frames.has_animation(idle_anim):
		gun2d.play(idle_anim)

func stop_weapon_animation() -> void:
	if not gun2d:
		return
	gun2d.stop()

func _input(event: InputEvent):
	"""Maneja inputs globales para el sistema de doble confirmación"""
	
	# Solo procesar si tenemos un fire mode activo
	if not _turret_fire_mode:
		return
	
	# 🔥 SEGUNDO CLICK (Confirmar colocación)
	if event.is_action_pressed("fire") and _turret_fire_mode.is_placement_mode_active():
		print("🖱️ Segundo click - Confirmando colocación de torreta")
		var success = _turret_fire_mode.confirm_placement()
		if success:
			# Reproducir sonido de construcción
			AudioManager.play_sound("turret_place")
		get_viewport().set_input_as_handled()
		return
	
	# 🔥 CLICK DERECHO (Cancelar colocación)
	if event.is_action_pressed("cancel") or event.is_action_pressed("aim"):
		if _turret_fire_mode.is_placement_mode_active():
			print("🖱️ Click derecho - Cancelando colocación de torreta")
			_turret_fire_mode.cancel_placement()
			AudioManager.play_sound("cancel")
			get_viewport().set_input_as_handled()
			return

func _register_turret_fire_mode(mode: TurretLauncherFireMode):
	"""Registra el modo de fuego del lanza torretas para manejar inputs"""
	_turret_fire_mode = mode
	print("✅ Lanza Torretas registrado para sistema de doble confirmación")

func _unregister_turret_fire_mode():
	"""Elimina el registro del modo de fuego"""
	_turret_fire_mode = null

# En WeaponManager.gd, dentro de initialize() o _ready()
func _connect_visuals_signals() -> void:
	"""Conecta señales con WeaponVisuals"""
	if player_node and player_node.has_node("WeaponVisuals"):
		var visuals = player_node.get_node("WeaponVisuals")
		
		# Conectar señales para animaciones manuales
		self.weapon_fired.connect(visuals._on_weapon_fired)
		self.weapon_reloaded.connect(visuals._on_weapon_reloaded)
		self.weapon_changed.connect(visuals._on_weapon_changed)
		
		print("✅ WeaponManager conectado con WeaponVisuals")

# Llama a esta función después de inicializar todo
func notify_manual_action_state(is_active: bool) -> void:
	"""Notifica al WeaponVisuals sobre el estado de acción manual"""
	is_manual_action = is_active
	if player_node and player_node.has_node("WeaponVisuals"):
		var visuals = player_node.get_node("WeaponVisuals")
		visuals.is_manual_action = is_active

func _update_headbob_manager_weapon(weapon_type: int) -> void:
	if not player_node:
		return
	
	var headbob_manager = player_node.get_node_or_null("HeadBobManager")
	if headbob_manager and headbob_manager.has_method("update_weapon_headbob_config"):
		headbob_manager.update_weapon_headbob_config(weapon_type)
		print("🎯 HeadBobManager actualizado con arma tipo: ", weapon_type)

func switch_to_melee() -> bool:
	print("👊 Cambiando a modo melee específicamente")
	
	var old_slot = current_slot
	
	current_slot = MELEE_SLOT
	_set_melee_weapon_data()
	
	var visuals = null
	if player_node and player_node.has_node("WeaponVisuals"):
		visuals = player_node.get_node("WeaponVisuals")
		if visuals and visuals.has_method("set_weapon_switching"):
			visuals.set_weapon_switching(true)
		
		if visuals and visuals.has_method("set_weapon_position"):
			visuals.set_weapon_position("fists")
	
	weapon_changed.emit(MELEE_SLOT, current_weapon)
	ammo_updated.emit(0, 0)
	player_damage_updated.emit(10)
	
	await get_tree().create_timer(0.05).timeout
	
	if visuals and visuals.has_method("set_weapon_switching"):
		visuals.set_weapon_switching(false)
	
	print("✅ Cambio a melee completado")
	return true
# ===== FUNCIONES DE MUNICIÓN POR ARMA =====
func get_ammo_type_for_weapon(weapon_id: int) -> int:
	"""Obtiene el tipo de munición que usa un arma"""
	match weapon_id:
		3: return 3    # Munición de pistola
		4: return 4    # Munición de escopeta
		5: return 5    # Munición de subfusil
		7: return 7    # Munición de portal
		8: return 8    # Munición de generador
		9: return 9    # Munición de cohete
		10: return 10  # Munición de francotirador
		11: return 11  # Munición de granada
		12: return 12  # Munición de torreta
		20: return 20  # Munición de rifle vampiro
		_: return -1   # Sin munición (manos)

func get_max_reserve_for_weapon(weapon_id: int) -> int:
	"""Obtiene la capacidad máxima de reserva para un tipo de arma"""
	if ItemDatabase and ItemDatabase.has_method("get_max_reserve_for_weapon"):
		return ItemDatabase.get_max_reserve_for_weapon(weapon_id)
	# Fallback: calcular basado en max_ammo
	var max_ammo = get_max_ammo_for_weapon(weapon_id)
	return max_ammo * 5

func get_reserve_start_for_weapon(weapon_id: int) -> int:
	"""Obtiene la cantidad inicial de reserva para un arma"""
	if ItemDatabase and ItemDatabase.has_method("get_reserve_start_for_weapon"):
		return ItemDatabase.get_reserve_start_for_weapon(weapon_id)
	return 0

func set_decal_enabled(enabled: bool):
	if decal_system:
		decal_system.decal_enabled = enabled
	print("🔫 Decals: ", "Activados" if enabled else "Desactivados")

func set_max_decals(max: int):
	if decal_system:
		decal_system.MAX_DECALS = max
	print("🔫 Máximo de decals: ", max)

func set_ultra_low_mode(enabled: bool):
	ultra_low_mode = enabled
	if enabled:
		set_decal_enabled(false)
		set_max_decals(3)
		ProjectSettings.set_setting("rendering/particles/collision/decay_time", 0.5)
		print("🔫 Modo Ultra-Low activado en WeaponManager")
	else:
		set_decal_enabled(true)
		set_max_decals(15)
		print("🔫 Modo Ultra-Low desactivado en WeaponManager")
