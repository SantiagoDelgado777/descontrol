# WeaponSlotSystem.gd
extends Node
class_name WeaponSlotSystem

# ===== SEÑALES =====
signal weapon_changed(slot: int, weapon_data: Dictionary)

# ===== CONSTANTES =====
const MAX_SLOTS: int = 4
const EMPTY_SLOT: int = -1
const MELEE_SLOT: int = -1
const FISTS_WEAPON_ID: int = 6

# ===== VARIABLES =====
var weapon_manager: WeaponManager
var weapon_slots: Array = [null, null, null, null]
var equipped_weapons: Array = [-1, -1, -1, -1]
var is_switching: bool = false

# ===== INICIALIZACIÓN =====
func initialize(manager: WeaponManager) -> void:
	weapon_manager = manager
	print("🔫 WeaponSlotSystem inicializado")

func initialize_default_state() -> void:
	weapon_slots = [null, null, null, null]
	equipped_weapons = [-1, -1, -1, -1]

# ===== GETTERS =====
func get_weapon_at_slot(slot: int):
	if slot >= 0 and slot < weapon_slots.size():
		return weapon_slots[slot]
	return null

func get_weapon_slots() -> Array:
	return weapon_slots.duplicate()

func get_equipped_weapons() -> Array:
	return equipped_weapons.duplicate()

func get_melee_weapon_data() -> Dictionary:
	return {
		"name": "Vacío",
		"damage": 10,
		"is_melee": true,
		"animation_base": "fists",
		"weapon_type": MELEE_SLOT
	}

# ===== CAMBIO DE ARMA =====
func switch_weapon(slot: int) -> Dictionary:
	var result = {
		"success": false,
		"slot": MELEE_SLOT,
		"weapon_data": get_melee_weapon_data()
	}
	
	if slot < 0 or slot >= weapon_slots.size():
		return result
	
	var weapon_type = weapon_slots[slot]
	
	# Si el slot está vacío, buscar el primer arma disponible
	if weapon_type == null or weapon_type == EMPTY_SLOT:
		for i in range(weapon_slots.size()):
			if weapon_slots[i] != null and weapon_slots[i] != EMPTY_SLOT:
				weapon_type = weapon_slots[i]
				slot = i
				break
	
	# Si no hay armas, activar modo melee
	if weapon_type == null or weapon_type == EMPTY_SLOT:
		result.weapon_data = get_melee_weapon_data()
		result.success = true
		return result
	
	# Verificar que el arma existe en la base de datos
	if weapon_type not in ItemDatabase.ITEM_DATA:
		weapon_slots[slot] = null
		equipped_weapons[slot] = EMPTY_SLOT
		return switch_weapon(-1)
	
	# Cambiar al arma
	var weapon_data = ItemDatabase.ITEM_DATA[weapon_type].duplicate()
	
	result.success = true
	result.slot = slot
	result.weapon_data = weapon_data
	
	_apply_weapon_bonuses(weapon_type, weapon_data)
	
	is_switching = true
	weapon_changed.emit(slot, weapon_data)
	
	# Programar fin de animación de cambio
	weapon_manager.get_tree().create_timer(0.5).timeout.connect(_on_switch_completed.bind(slot))
	
	return result

func _on_switch_completed(slot: int) -> void:
	is_switching = false

# ===== EQUIPAR ARMA =====
func equip_weapon_to_slot(weapon_id: int, preferred_slot: int = -1) -> Dictionary:
	var result = {
		"success": false,
		"slot": -1
	}
	
	if weapon_id not in ItemDatabase.ITEM_DATA:
		return result
	
	# Determinar slot objetivo
	var target_slot = _find_target_slot(preferred_slot)
	
	# 🔥 CORREGIDO: Si no hay slots vacíos, fallar
	if target_slot == -1:
		print("❌ WeaponSlotSystem: No hay slots vacíos disponibles")
		return result
	
	print("   ✅ WeaponSlotSystem: Slot seleccionado: ", target_slot)
	
	# Guardar munición del arma actual si existe
	_save_current_weapon_ammo(target_slot)
	
	# Equipar nueva arma
	weapon_slots[target_slot] = weapon_id
	equipped_weapons[target_slot] = weapon_id
	
	result.success = true
	result.slot = target_slot
	
	return result

func _find_target_slot(preferred_slot: int) -> int:
	print("   🔍 WeaponSlotSystem._find_target_slot() - preferred_slot: ", preferred_slot)
	print("      weapon_slots actual: ", weapon_slots)
	
	# Si hay slot preferido y está vacío o tiene puños, usarlo
	if preferred_slot != -1 and preferred_slot >= 0 and preferred_slot < weapon_slots.size():
		var slot_value = weapon_slots[preferred_slot]
		print("      Verificando slot preferido ", preferred_slot, ": ", slot_value)
		# 🔥 TRATAR LOS PUÑOS (6) COMO VACÍO
		if slot_value == null or slot_value == EMPTY_SLOT or slot_value == FISTS_WEAPON_ID:
			print("      ✅ Usando slot preferido: ", preferred_slot)
			return preferred_slot
	
	# Buscar primer slot vacío o con puños
	print("      Buscando primer slot disponible desde 0...")
	for i in range(weapon_slots.size()):
		var slot_value = weapon_slots[i]
		print("         Slot ", i, ": ", slot_value)
		# 🔥 TRATAR LOS PUÑOS (6) COMO VACÍO
		if slot_value == null or slot_value == EMPTY_SLOT or slot_value == FISTS_WEAPON_ID:
			print("      ✅ Primer slot disponible encontrado: ", i)
			return i
	
	print("      ❌ No hay slots disponibles")
	return -1

func _save_current_weapon_ammo(target_slot: int) -> void:
	var current_weapon = weapon_slots[target_slot]
	if current_weapon != null and current_weapon != EMPTY_SLOT:
		var ammo_system = weapon_manager.get_node_or_null("WeaponAmmoSystem")
		if ammo_system:
			var current_ammo = ammo_system.weapon_ammo_by_slot[target_slot]
			if current_ammo > 0:
				ammo_system.preserve_weapon_ammo(current_weapon, current_ammo)

# ===== DESEQUIPAR ARMA =====
func unequip_weapon_from_slot(slot_index: int, inventory: Array) -> bool:
	if slot_index < 0 or slot_index >= weapon_slots.size():
		return false
	
	var weapon_type = weapon_slots[slot_index]
	if weapon_type == null:
		return false
	
	# Buscar slot vacío en inventario
	var empty_inventory_slot = _find_empty_inventory_slot(inventory)
	if empty_inventory_slot == -1:
		print("❌ No hay espacio en el inventario")
		return false
	
	# Preservar munición
	_preserve_weapon_ammo(slot_index, weapon_type)
	
	# Mover al inventario
	inventory[empty_inventory_slot] = weapon_type
	weapon_slots[slot_index] = null
	equipped_weapons[slot_index] = EMPTY_SLOT
	
	_clear_slot_ammo(slot_index)
	
	return true

func _find_empty_inventory_slot(inventory: Array) -> int:
	for i in range(inventory.size()):
		if inventory[i] == EMPTY_SLOT:
			return i
	return -1

func _preserve_weapon_ammo(slot_index: int, weapon_type: int) -> void:
	var ammo_system = weapon_manager.get_node_or_null("WeaponAmmoSystem")
	if ammo_system:
		var current_ammo = ammo_system.weapon_ammo_by_slot[slot_index]
		ammo_system.preserve_weapon_ammo(weapon_type, current_ammo)

func _clear_slot_ammo(slot_index: int) -> void:
	var ammo_system = weapon_manager.get_node_or_null("WeaponAmmoSystem")
	if ammo_system:
		ammo_system.weapon_ammo_by_slot[slot_index] = -1

# ===== APLICAR BONIFICACIONES =====
func _apply_weapon_bonuses(weapon_id: int, weapon_data: Dictionary) -> void:
	var level_system = _get_level_system()
	var upgrade_system = _get_upgrade_system()
	
	if not level_system:
		return
	
	var weapon_level = level_system.get_weapon_level(weapon_id)
	var level_bonus_damage = level_system.get_weapon_damage(weapon_id, weapon_data.get("damage", 10))
	
	var level_scale = 1.0 + (weapon_level * 0.08)
	var damage_scale = 1.0 + (weapon_level * 0.12)
	var fire_rate_scale = 1.0 + (weapon_level * 0.06)
	
	var upgrade_multipliers = {}
	if upgrade_system and upgrade_system.has_method("calculate_weapon_bonuses"):
		upgrade_multipliers = upgrade_system.calculate_weapon_bonuses(weapon_id)
	
	weapon_data["effective_damage"] = int(level_bonus_damage * upgrade_multipliers.get("damage_multiplier", 1.0) * damage_scale)
	weapon_data["effective_fire_rate"] = max(weapon_data.get("fire_rate", 0.3) * upgrade_multipliers.get("fire_rate_multiplier", 1.0) * (1.0 / fire_rate_scale), 0.05)
	weapon_data["effective_ammo"] = int(weapon_data.get("max_ammo", 12) * upgrade_multipliers.get("ammo_multiplier", 1.0) * level_scale)
	weapon_data["effective_reload_time"] = max(weapon_data.get("reload_time", 2.0) * upgrade_multipliers.get("reload_multiplier", 1.0) * (1.0 / level_scale), 0.5)

func _get_level_system():
	return weapon_manager.get_tree().get_first_node_in_group("WeaponLevelSystem")

func _get_upgrade_system():
	return weapon_manager.get_node_or_null("WeaponUpgradeSystem")

# ===== UTILIDADES DE PUÑOS =====
func has_fists_equipped() -> bool:
	for i in range(weapon_slots.size()):
		if weapon_slots[i] == FISTS_WEAPON_ID:
			return true
	return false

func get_fists_slot() -> int:
	for i in range(weapon_slots.size()):
		if weapon_slots[i] == FISTS_WEAPON_ID:
			return i
	return -1

func equip_fists_to_slot(slot: int) -> bool:
	# 🔥 RASTREO DE QUIÉN LLAMA
	print("\n🔥🔥🔥 ALGUIEN ESTÁ PONIENDO PUÑOS EN SLOT ", slot, " - STACK TRACE:")
	var stack = get_stack()
	for i in range(min(stack.size(), 10)):  # Mostrar las primeras 10 llamadas
		var frame = stack[i]
		var source = frame.get("source", "desconocido")
		var function = frame.get("function", "desconocida")
		var line = frame.get("line", 0)
		print("   [", i, "] ", source, ":", line, " en ", function)
	print("====================================\n")
	
	# Verificar si ya hay puños en otro slot
	var existing_fists_slot = get_fists_slot()
	
	if existing_fists_slot != -1:
		if slot != existing_fists_slot:
			# Mover puños al slot solicitado
			weapon_slots[existing_fists_slot] = null
			equipped_weapons[existing_fists_slot] = EMPTY_SLOT
			
			weapon_slots[slot] = FISTS_WEAPON_ID
			equipped_weapons[slot] = FISTS_WEAPON_ID
			return true
		else:
			return false
	
	# No hay puños, equipar nuevos
	weapon_slots[slot] = FISTS_WEAPON_ID
	equipped_weapons[slot] = FISTS_WEAPON_ID
	return true

# ===== GUARDADO/CARGA =====
func get_save_data() -> Dictionary:
	return {
		"weapon_slots": weapon_slots.duplicate(),
		"equipped_weapons": equipped_weapons.duplicate()
	}

func load_save_data(data: Dictionary) -> void:
	if data.has("weapon_slots"):
		weapon_slots = _convert_save_array(data.weapon_slots)
	
	if data.has("equipped_weapons"):
		equipped_weapons = _convert_save_array(data.equipped_weapons, -1)

func _convert_save_array(arr: Array, default_null_value = null) -> Array:
	var result = []
	for value in arr:
		if value == null:
			result.append(default_null_value)
		else:
			result.append(int(value))
	return result

# ===== DEBUG =====
func debug_status() -> void:
	print("   🔫 SLOT SYSTEM:")
	print("      Slots: ", weapon_slots)
	print("      Equipadas: ", equipped_weapons)
	print("      Cambiando: ", is_switching)
