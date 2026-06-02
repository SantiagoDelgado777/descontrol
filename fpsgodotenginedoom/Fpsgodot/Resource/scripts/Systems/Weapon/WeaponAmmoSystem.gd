extends Node
class_name WeaponAmmoSystem

signal ammo_updated(ammo_value: int, max_ammo_value: int)
signal reserve_ammo_updated(reserve_ammo_value: int, weapon_type: int)

const DEFAULT_AMMO_MULTIPLIER: int = 5
const EMPTY_SLOT: int = -1

var weapon_manager
var current_weapon: Dictionary = {}
var ammo: int = 0
var max_ammo: int = 0
var reserve_ammo: Dictionary = {}
var weapon_ammo_by_slot: Array = [-1, -1, -1, -1]
var weapon_ammo_preservation: Dictionary = {}

func initialize(manager) -> void:
	weapon_manager = manager
	print("🔫 WeaponAmmoSystem inicializado")

func set_current_weapon(weapon_data: Dictionary) -> void:
	current_weapon = weapon_data
	max_ammo = weapon_data.get("effective_ammo", weapon_data.get("max_ammo", 0))
	if max_ammo <= 0:
		max_ammo = weapon_data.get("max_ammo", 12)

func load_ammo_for_slot(slot: int) -> void:
	if slot < 0 or slot >= weapon_ammo_by_slot.size():
		ammo = 0
		return
	
	var saved_ammo = weapon_ammo_by_slot[slot]
	if saved_ammo >= 0:
		ammo = saved_ammo
		print("💾 Munición cargada del slot: ", ammo, "/", max_ammo)
	else:
		ammo = max_ammo
		print("🔫 Munición inicial: ", ammo, "/", max_ammo)
		weapon_ammo_by_slot[slot] = ammo
	
	ammo_updated.emit(ammo, max_ammo)

func use_ammo(amount: int) -> void:
	if amount <= 0:
		return
	
	ammo -= amount
	if ammo < 0:
		ammo = 0
	
	if weapon_manager and weapon_manager.current_slot >= 0:
		weapon_ammo_by_slot[weapon_manager.current_slot] = ammo
	
	ammo_updated.emit(ammo, max_ammo)

func can_reload() -> bool:
	if ammo == max_ammo:
		return false
	
	var weapon_type = _get_current_weapon_type()
	if weapon_type == null:
		return false
	
	return reserve_ammo.has(weapon_type) and reserve_ammo[weapon_type] > 0

func apply_reload(ammo_added: int) -> void:
	if ammo_added <= 0:
		return
	
	ammo += ammo_added
	if ammo > max_ammo:
		ammo = max_ammo
	
	if weapon_manager and weapon_manager.current_slot >= 0:
		weapon_ammo_by_slot[weapon_manager.current_slot] = ammo
	
	ammo_updated.emit(ammo, max_ammo)

func _get_current_weapon_type():
	if not weapon_manager:
		return null
	
	if weapon_manager.current_slot >= 0:
		var slot_system = weapon_manager.get_node_or_null("WeaponSlotSystem")
		if slot_system:
			return slot_system.get_weapon_at_slot(weapon_manager.current_slot)
	return null

func initialize_weapon_ammo(weapon_id: int, slot: int) -> void:
	"""Inicializa la munición para un arma recién equipada
	
	Args:
		weapon_id: ID del arma (ej: 3=pistola, 4=escopeta, 11=lanzagranadas)
		slot: Slot donde se equipa el arma (0-3)
	"""
	
	# Obtener configuración base del arma
	var max_ammo_value = weapon_manager.get_max_ammo_for_weapon(weapon_id)
	var ammo_type_id = weapon_manager.get_ammo_type_for_weapon(weapon_id)
	
	# ===== ARMAS SIN MUNICIÓN (manos, melee) =====
	if ammo_type_id == -1 or max_ammo_value == 0:
		if slot >= 0 and slot < weapon_ammo_by_slot.size():
			weapon_ammo_by_slot[slot] = 0
		print("👊 Arma sin munición (ID: ", weapon_id, ") en slot ", slot)
		return
	
	# ===== VERIFICAR SI HAY MUNICIÓN PRESERVADA (al intercambiar armas) =====
	if weapon_ammo_preservation.has(weapon_id):
		var preserved_ammo = weapon_ammo_preservation[weapon_id]
		if slot >= 0 and slot < weapon_ammo_by_slot.size():
			weapon_ammo_by_slot[slot] = min(preserved_ammo, max_ammo_value)
		weapon_ammo_preservation.erase(weapon_id)
		print("   ♻️ Restaurando munición preservada: ", weapon_ammo_by_slot[slot], "/", max_ammo_value)
		_emit_ammo_if_current_slot(slot, max_ammo_value)
		return
	
	# ===== INICIALIZAR NUEVA MUNICIÓN =====
	var reserve_available = _get_reserve_ammo_for_weapon(ammo_type_id)
	
	# 🔥 CASO ESPECIAL: LANZAGRANADAS (ID 11)
	if weapon_id == 11:
		print("   💣 Inicializando LANZAGRANADAS (ID: 11)")
		print("      → Máximo cargador: ", max_ammo_value)
		print("      → Reserva disponible: ", reserve_available)
		
		# Verificar si hay reserva
		if reserve_available > 0:
			# Cargar desde reserva
			var ammo_to_load = min(max_ammo_value, reserve_available)
			if slot >= 0 and slot < weapon_ammo_by_slot.size():
				weapon_ammo_by_slot[slot] = ammo_to_load
				_use_reserve_ammo(ammo_type_id, ammo_to_load)
				print("      📦 Cargado DESDE RESERVA: ", ammo_to_load, "/", max_ammo_value)
				print("      📦 Reserva restante: ", _get_reserve_ammo_for_weapon(ammo_type_id))
		else:
			# Sin reserva, cargador vacío
			if slot >= 0 and slot < weapon_ammo_by_slot.size():
				weapon_ammo_by_slot[slot] = 0
				print("      ⚠️ SIN RESERVA - Cargador vacío: 0/", max_ammo_value)
		
		_emit_ammo_if_current_slot(slot, max_ammo_value)
		return
	
	# ===== ARMAS NORMALES (pistola, escopeta, etc.) =====
	if reserve_available >= max_ammo_value:
		# Suficiente reserva → cargador lleno
		if slot >= 0 and slot < weapon_ammo_by_slot.size():
			weapon_ammo_by_slot[slot] = max_ammo_value
			_use_reserve_ammo(ammo_type_id, max_ammo_value)
			print("   📦 Cargador lleno desde reserva: ", max_ammo_value)
	else:
		# Reserva insuficiente → cargar lo que haya
		if slot >= 0 and slot < weapon_ammo_by_slot.size():
			weapon_ammo_by_slot[slot] = reserve_available
			_use_reserve_ammo(ammo_type_id, reserve_available)
			print("   📦 Cargador parcial desde reserva: ", reserve_available, "/", max_ammo_value)
	
	_emit_ammo_if_current_slot(slot, max_ammo_value)
	
	print("🔫 Munición inicializada para arma ", weapon_id, 
		  " (tipo ", ammo_type_id, ") en slot ", slot, 
		  ": ", weapon_ammo_by_slot[slot], "/", max_ammo_value)

# ===== FUNCIÓN AUXILIAR PARA EMITIR SEÑAL SI ES EL ARMA ACTUAL =====
func _emit_ammo_if_current_slot(slot: int, max_ammo_value: int) -> void:
	"""Si el slot es el arma actual, actualizar ammo actual y emitir señal"""
	if weapon_manager and weapon_manager.current_slot == slot:
		ammo = weapon_ammo_by_slot[slot]
		max_ammo = max_ammo_value
		ammo_updated.emit(ammo, max_ammo)
func add_reserve_ammo(amount: int, weapon_type: int) -> void:
	if not reserve_ammo.has(weapon_type):
		reserve_ammo[weapon_type] = 0
	
	var max_reserve = 999
	if weapon_manager and weapon_manager.has_method("get_max_reserve_for_weapon"):
		max_reserve = weapon_manager.get_max_reserve_for_weapon(weapon_type)
	
	var old_value = reserve_ammo[weapon_type]
	reserve_ammo[weapon_type] = min(old_value + amount, max_reserve)
	var added = reserve_ammo[weapon_type] - old_value
	
	reserve_ammo_updated.emit(reserve_ammo[weapon_type], weapon_type)
	print("📦 +", added, "/", amount, " munición para arma tipo ", weapon_type, 
		  " → Total: ", reserve_ammo[weapon_type], "/", max_reserve)

func _use_reserve_ammo(weapon_type: int, amount: int) -> bool:
	if not reserve_ammo.has(weapon_type) or reserve_ammo[weapon_type] < amount:
		return false
	
	reserve_ammo[weapon_type] -= amount
	reserve_ammo_updated.emit(reserve_ammo[weapon_type], weapon_type)
	return true

func use_reserve_ammo(weapon_type: int, amount: int) -> bool:
	return _use_reserve_ammo(weapon_type, amount)

func _get_reserve_ammo_for_weapon(weapon_type: int) -> int:
	return reserve_ammo.get(weapon_type, 0)

func get_reserve_ammo_for_weapon(weapon_type: int) -> int:
	return _get_reserve_ammo_for_weapon(weapon_type)

func preserve_weapon_ammo(weapon_type: int, ammo_count: int) -> void:
	weapon_ammo_preservation[weapon_type] = ammo_count

func _get_preserved_ammo(weapon_type: int) -> int:
	return weapon_ammo_preservation.get(weapon_type, -1)

func clear_preserved_ammo(weapon_type: int) -> void:
	if weapon_ammo_preservation.has(weapon_type):
		weapon_ammo_preservation.erase(weapon_type)

func get_ammo_info(current_slot: int) -> Dictionary:
	var weapon_type = null
	if current_slot >= 0 and weapon_manager:
		var slot_system = weapon_manager.get_node_or_null("WeaponSlotSystem")
		if slot_system:
			weapon_type = slot_system.get_weapon_at_slot(current_slot)
	
	var reserve = reserve_ammo.get(weapon_type, 0) if weapon_type != null else 0
	
	return {
		"current_ammo": ammo,
		"max_ammo": max_ammo,
		"reserve_ammo": reserve,
		"total_ammo": ammo + reserve,
		"weapon_type": weapon_type
	}

func get_reserve_ammo() -> Dictionary:
	return reserve_ammo.duplicate()

func get_weapon_ammo_by_slot() -> Array:
	return weapon_ammo_by_slot.duplicate()

func verify_ammo_integrity(weapon_slots: Array) -> int:
	var problemas_corregidos = 0
	
	for i in range(weapon_ammo_by_slot.size()):
		var weapon_type = weapon_slots[i] if i < weapon_slots.size() else null
		var current_ammo = weapon_ammo_by_slot[i]
		
		if weapon_type != null and weapon_type != -1:
			var max_ammo_for_weapon = _get_max_ammo_for_weapon(weapon_type)
			
			if current_ammo < 0:
				weapon_ammo_by_slot[i] = 0
				problemas_corregidos += 1
			elif current_ammo > max_ammo_for_weapon:
				weapon_ammo_by_slot[i] = max_ammo_for_weapon
				problemas_corregidos += 1
		else:
			if weapon_ammo_by_slot[i] != -1:
				weapon_ammo_by_slot[i] = -1
				problemas_corregidos += 1
	
	return problemas_corregidos

func _get_max_ammo_for_weapon(weapon_id: int) -> int:
	match weapon_id:
		3: return 12
		4: return 6
		5: return 30
		7: return 2
		8: return 10
		11: return 5
		_: return 12

func get_save_data() -> Dictionary:
	return {
		"weapon_ammo_by_slot": weapon_ammo_by_slot.duplicate(),
		"reserve_ammo": reserve_ammo.duplicate()
	}

func load_save_data(data: Dictionary) -> void:
	if data.has("weapon_ammo_by_slot"):
		weapon_ammo_by_slot = _convert_save_array(data.weapon_ammo_by_slot, -1)
	
	if data.has("reserve_ammo"):
		reserve_ammo = {}
		for weapon_type in data.reserve_ammo:
			var weapon_type_int = int(weapon_type)
			var ammo_count = int(data.reserve_ammo[weapon_type])
			reserve_ammo[weapon_type_int] = ammo_count

func _convert_save_array(arr: Array, default_value = -1) -> Array:
	var result = []
	for value in arr:
		if value == null:
			result.append(default_value)
		else:
			result.append(int(value))
	return result

func debug_status() -> void:
	print("   📦 AMMO SYSTEM:")
	print("      Munición actual: ", ammo, "/", max_ammo)
	print("      Reserva: ", reserve_ammo)
	print("      Ammo por slot: ", weapon_ammo_by_slot)
