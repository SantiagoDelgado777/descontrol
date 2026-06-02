extends Node

# Señales
signal weapon_changed(slot, weapon_data)
signal weapon_fired(slot, current_ammo, max_ammo)
signal weapon_reloaded(slot)
signal ammo_updated(current_ammo, max_ammo)
signal player_damage_updated(total_damage)

# Tipos de armas
var WeaponType = {
	"PISTOL": 0,
	"SHOTGUN": 1,
	"RIFLE": 2,
	"SNIPER": 3,
	"SWORD": 4,
	"AXE": 5
}

# Configuración de armas
var WEAPON_DATA = {
	WeaponType.PISTOL: {
		"name": "Pistola",
		"damage": 15,
		"fire_rate": 0.3,
		"max_ammo": 12,
		"reload_time": 1.5,
		"sprite_path": "res://Resource/assets/Sprites/Items/pistol.png",
		"animation_base": "pistol",
		"icon": "🔫",
		"color": Color(0.8, 0.8, 0.8),
		"type": "ranged",
		"weapon_type": WeaponType.PISTOL  # AÑADIDO: weapon_type explícito
	},
	WeaponType.SHOTGUN: {
		"name": "Escopeta", 
		"damage": 40,
		"fire_rate": 1.0,
		"max_ammo": 6,
		"reload_time": 2.5,
		"sprite_path": "res://Resource/assets/Sprites/Items/shotgun.png",
		"animation_base": "shotgun",
		"icon": "💥",
		"color": Color(0.5, 0.3, 0.1),
		"type": "ranged",
		"weapon_type": WeaponType.SHOTGUN  # AÑADIDO: weapon_type explícito
	},
	WeaponType.RIFLE: {
		"name": "Subfusil",
		"damage": 25,
		"fire_rate": 0.1,
		"max_ammo": 30,
		"reload_time": 2.0,
		"sprite_path": "res://Resource/assets/Sprites/Items/rifle.png",
		"animation_base": "rifle",
		"icon": "🔹",
		"color": Color(0.2, 0.6, 0.2),
		"type": "ranged",
		"weapon_type": WeaponType.RIFLE  # AÑADIDO: weapon_type explícito
	},
	WeaponType.SNIPER: {
		"name": "Francotirador",
		"damage": 80,
		"fire_rate": 1.5,
		"max_ammo": 5,
		"reload_time": 3.0,
		"sprite_path": "res://Resource/assets/Sprites/Items/sniper.png",
		"animation_base": "sniper",
		"icon": "🎯",
		"color": Color(0.1, 0.1, 0.5),
		"type": "ranged",
		"weapon_type": WeaponType.SNIPER  # AÑADIDO: weapon_type explícito
	},
	WeaponType.SWORD: {
		"name": "Espada",
		"damage": 20,
		"fire_rate": 0.8,
		"max_ammo": 0,
		"reload_time": 0.5,
		"sprite_path": "res://Resource/assets/Sprites/Items/sword.png",
		"animation_base": "sword",
		"icon": "⚔️",
		"color": Color(0.7, 0.7, 0.9),
		"type": "melee",
		"weapon_type": WeaponType.SWORD  # AÑADIDO: weapon_type explícito
	},
	WeaponType.AXE: {
		"name": "Hacha",
		"damage": 25,
		"fire_rate": 1.2,
		"max_ammo": 0,
		"reload_time": 0.7,
		"sprite_path": "res://Resource/assets/Sprites/Items/axe.png",
		"animation_base": "axe",
		"icon": "🪓",
		"color": Color(0.5, 0.2, 0.1),
		"type": "melee",
		"weapon_type": WeaponType.AXE  # AÑADIDO: weapon_type explícito
	}
}

# Clase para instancias de armas con progresión
class WeaponInstance:
	var weapon_type: int
	var level: int = 1
	var experience: int = 0
	var required_exp: int = 100
	var base_data: Dictionary
	var upgrades: Array = []
	
	func _init(type: int, data: Dictionary):
		weapon_type = type
		base_data = data
	
	func add_experience(exp_amount: int) -> bool:
		experience += exp_amount
		if experience >= required_exp and level < 100:
			level_up()
			return true
		return false
	
	func level_up():
		level += 1
		experience = 0
		required_exp = int(required_exp * 1.2)  # 20% más cada nivel
		print("🎉 ¡Arma subió de nivel! ", base_data.name, " Nivel ", level)
	
	func get_total_damage(base_player_damage: int) -> int:
		var weapon_damage = base_data.damage + (level - 1)  # +1 daño por nivel
		# Aplicar mejoras de daño
		var damage_multiplier = 1.0
		for upgrade in upgrades:
			if upgrade.has("damage_boost"):
				damage_multiplier += upgrade.damage_boost
		return base_player_damage + int(weapon_damage * damage_multiplier)
	
	func get_effective_ammo() -> int:
		var ammo_multiplier = 1.0
		for upgrade in upgrades:
			if upgrade.has("ammo_multiplier"):
				ammo_multiplier = upgrade.ammo_multiplier
		return int(base_data.max_ammo * ammo_multiplier)
	
	func add_upgrade(upgrade_data: Dictionary):
		upgrades.append(upgrade_data)
	
	func get_weapon_data() -> Dictionary:
		var data = base_data.duplicate()
		data["level"] = level
		data["experience"] = experience
		data["required_exp"] = required_exp
		data["total_damage"] = get_total_damage(0)  # Daño base del arma sin bonus del jugador
		data["effective_ammo"] = get_effective_ammo()
		data["upgrades_count"] = upgrades.size()
		data["weapon_type"] = weapon_type  # AÑADIDO: asegurar que weapon_type esté incluido
		return data

# Variables del sistema
var current_weapon: Dictionary = {}
var current_slot: int = 0
var weapon_instances: Array = [null, null, null, null]  # 4 slots con instancias de WeaponInstance
var ammo: int = 0
var max_ammo: int = 0
var base_player_damage: int = 10
var is_reloading: bool = false

func _ready():
	print("WeaponSystem inicializado - 4 slots rápidos con sistema de progresión")
	# Iniciar con pistola en slot 1
	equip_weapon_to_slot(0, WeaponType.PISTOL)
	switch_weapon(0)

func initialize(player):
	if player and "base_damage" in player:
		base_player_damage = player.base_damage
	else:
		base_player_damage = 10
	
	update_player_damage()
	print("✅ WeaponSystem inicializado con daño base: ", base_player_damage)

# EQUIPAR ARMA EN SLOT RÁPIDO
func equip_weapon_to_slot(slot: int, weapon_type: int) -> bool:
	if slot < 0 or slot >= weapon_instances.size():
		print("❌ Slot inválido: ", slot)
		return false
	
	if weapon_type in WEAPON_DATA:
		var weapon_instance = WeaponInstance.new(weapon_type, WEAPON_DATA[weapon_type])
		weapon_instances[slot] = weapon_instance
		
		print("✅ Arma equipada en slot rápido ", slot + 1, ": ", weapon_instance.base_data.name)
		
		# Si es el slot actual, actualizar
		if slot == current_slot:
			switch_weapon(slot)
		
		return true
	
	print("❌ Tipo de arma no válido: ", weapon_type)
	return false

# QUITAR ARMA DE SLOT RÁPIDO
func unequip_weapon_from_slot(slot: int) -> Dictionary:
	if slot < 0 or slot >= weapon_instances.size():
		print("❌ Slot inválido: ", slot)
		return {}
	
	var weapon_instance = weapon_instances[slot]
	weapon_instances[slot] = null
	
	print("❌ Arma quitada del slot rápido ", slot + 1)
	
	# Si era el arma actual, cambiar a otro slot
	if slot == current_slot:
		# Buscar otro slot con arma
		for i in range(weapon_instances.size()):
			if weapon_instances[i] != null:
				switch_weapon(i)
				break
		
		# Si no hay más armas, limpiar
		if current_slot < weapon_instances.size() and weapon_instances[current_slot] == null:
			current_weapon = {}
			ammo = 0
			max_ammo = 0
			weapon_changed.emit(slot, {})
			ammo_updated.emit(0, 0)
			print("⚠️ No hay armas equipadas")
	
	return weapon_instance.get_weapon_data() if weapon_instance else {}

# CAMBIAR ENTRE SLOTS RÁPIDOS (1-4)
func switch_weapon(slot: int) -> bool:
	if slot < 0 or slot >= weapon_instances.size():
		print("❌ Slot inválido: ", slot)
		return false
	
	var weapon_instance = weapon_instances[slot]
	if weapon_instance != null:
		current_slot = slot
		current_weapon = weapon_instance.get_weapon_data()
		ammo = current_weapon.current_ammo if current_weapon.has("current_ammo") else current_weapon.effective_ammo
		max_ammo = current_weapon.effective_ammo
		
		weapon_changed.emit(slot, current_weapon)
		ammo_updated.emit(ammo, max_ammo)
		update_player_damage()
		
		print("🔫 Cambiado a slot ", slot + 1, ": ", current_weapon.get("name", "Desconocido"))
		print("   Nivel: ", current_weapon.get("level", 1))
		print("   EXP: ", current_weapon.get("experience", 0), "/", current_weapon.get("required_exp", 100))
		print("   Munición: ", ammo, "/", max_ammo)
		print("   Daño: ", get_total_damage())
		print("   Weapon Type: ", current_weapon.get("weapon_type", "N/A"))  # DEBUG
		return true
	else:
		print("❌ Slot rápido ", slot + 1, " vacío")
		return false

# AÑADIR EXPERIENCIA AL ARMA
func add_weapon_experience(slot: int, exp_amount: int):
	if slot < 0 or slot >= weapon_instances.size():
		return
	
	var weapon_instance = weapon_instances[slot]
	if weapon_instance:
		if weapon_instance.add_experience(exp_amount):
			print("🎉 ¡Arma subió de nivel! ", weapon_instance.base_data.name, " Nivel ", weapon_instance.level)
			if slot == current_slot:
				update_player_damage()

# AÑADIR MEJORA AL ARMA
func add_weapon_upgrade(slot: int, upgrade_data: Dictionary):
	if slot < 0 or slot >= weapon_instances.size():
		return false
	
	var weapon_instance = weapon_instances[slot]
	if weapon_instance:
		weapon_instance.add_upgrade(upgrade_data)
		print("🔧 Mejora aplicada a ", weapon_instance.base_data.name, ": ", upgrade_data.get("name", "Desconocida"))
		if slot == current_slot:
			update_player_damage()
		return true
	return false

# VERIFICAR SLOT VACÍO
func has_empty_slot() -> bool:
	for weapon_instance in weapon_instances:
		if weapon_instance == null:
			return true
	return false

# OBTENER SLOT VACÍO
func get_empty_slot() -> int:
	for i in range(weapon_instances.size()):
		if weapon_instances[i] == null:
			return i
	return -1

# OBTENER INFORMACIÓN DE SLOTS
func get_weapon_slots_info() -> Array:
	var slots_info = []
	for i in range(weapon_instances.size()):
		var weapon_instance = weapon_instances[i]
		var slot_info = {
			"slot": i,
			"weapon_instance": weapon_instance,
			"is_current": (i == current_slot),
			"has_weapon": (weapon_instance != null)
		}
		
		if weapon_instance:
			var weapon_data = weapon_instance.get_weapon_data()
			slot_info["name"] = weapon_data.name
			slot_info["level"] = weapon_data.level
			slot_info["experience"] = "%d/%d" % [weapon_data.experience, weapon_data.required_exp]
			slot_info["ammo"] = "%d/%d" % [weapon_data.current_ammo if weapon_data.has("current_ammo") else weapon_data.effective_ammo, weapon_data.effective_ammo]
			slot_info["damage"] = weapon_data.total_damage
			slot_info["icon"] = weapon_data.get("icon", "?")
			slot_info["upgrades"] = weapon_data.upgrades_count
			slot_info["weapon_type"] = weapon_data.weapon_type  # AÑADIDO
		
		slots_info.append(slot_info)
	
	return slots_info

# ========== SISTEMA DE COMBATE ==========

# INTENTAR DISPARAR
func try_fire() -> bool:
	if is_reloading:
		print("⏳ No se puede disparar mientras se recarga")
		return false
	
	if current_weapon.is_empty():
		print("❌ No hay arma equipada")
		return false
	
	if ammo > 0:
		ammo -= 1
		
		# Actualizar el arma en la instancia
		var weapon_instance = weapon_instances[current_slot]
		if weapon_instance:
			var weapon_data = weapon_instance.get_weapon_data()
			weapon_data["current_ammo"] = ammo
			current_weapon = weapon_data
		
		weapon_fired.emit(current_slot, ammo, max_ammo)
		ammo_updated.emit(ammo, max_ammo)
		
		print("🔫 Disparo - Balas: ", ammo, "/", max_ammo)
		return true
	
	print("💥 ¡SIN BALAS! Presiona R para recargar")
	return false

# INICIAR RECARGA
func start_reload() -> bool:
	if is_reloading:
		print("⏳ Ya se está recargando...")
		return false
	
	if current_weapon.is_empty():
		print("❌ No hay arma equipada para recargar")
		return false
	
	if ammo == max_ammo:
		print("✅ El cargador ya está lleno")
		return false
	
	is_reloading = true
	print("🔄 Recargando ", current_weapon.get("name", "Arma"), "... (", current_weapon.get("reload_time", 2.0), "s)")
	
	# Usar el tiempo de recarga del arma
	var reload_time = current_weapon.get("reload_time", 2.0)
	await get_tree().create_timer(reload_time).timeout
	
	if current_weapon and not current_weapon.is_empty():
		ammo = max_ammo
		
		# Actualizar el arma en la instancia
		var weapon_instance = weapon_instances[current_slot]
		if weapon_instance:
			var weapon_data = weapon_instance.get_weapon_data()
			weapon_data["current_ammo"] = ammo
			current_weapon = weapon_data
		
		is_reloading = false
		weapon_reloaded.emit(current_slot)
		ammo_updated.emit(ammo, max_ammo)
		
		print("✅ ¡Recarga completada! Balas: ", ammo, "/", max_ammo)
		return true
	else:
		is_reloading = false
		print("❌ Recarga cancelada - arma no disponible")
		return false

# AÑADIR MUNICIÓN
func add_ammo(amount: int, weapon_type: int = -1):
	if amount <= 0:
		print("❌ Cantidad de munición no válida: ", amount)
		return
	
	var ammo_added = false
	
	# Si no se especifica tipo de arma (-1), añadir a todas
	if weapon_type == -1:
		for weapon_instance in weapon_instances:
			if weapon_instance:
				var weapon_data = weapon_instance.get_weapon_data()
				var old_ammo = weapon_data.current_ammo if weapon_data.has("current_ammo") else weapon_data.effective_ammo
				var new_ammo = min(old_ammo + amount, weapon_data.effective_ammo)
				weapon_data["current_ammo"] = new_ammo
				if new_ammo != old_ammo:
					ammo_added = true
					print("➕ Munición añadida a ", weapon_data.name, ": +", amount, " (Total: ", new_ammo, ")")
	else:
		# Añadir a un tipo específico de arma
		for weapon_instance in weapon_instances:
			if weapon_instance and weapon_instance.weapon_type == weapon_type:
				var weapon_data = weapon_instance.get_weapon_data()
				var old_ammo = weapon_data.current_ammo if weapon_data.has("current_ammo") else weapon_data.effective_ammo
				var new_ammo = min(old_ammo + amount, weapon_data.effective_ammo)
				weapon_data["current_ammo"] = new_ammo
				if new_ammo != old_ammo:
					ammo_added = true
					print("➕ Munición añadida a ", weapon_data.name, ": +", amount, " (Total: ", new_ammo, ")")
	
	# Actualizar arma actual si es afectada
	if not current_weapon.is_empty():
		var current_instance = weapon_instances[current_slot]
		if current_instance and (weapon_type == -1 or current_instance.weapon_type == weapon_type):
			var weapon_data = current_instance.get_weapon_data()
			ammo = weapon_data.current_ammo if weapon_data.has("current_ammo") else weapon_data.effective_ammo
			ammo_updated.emit(ammo, max_ammo)
			print("🔫 Munición actual actualizada: ", ammo, "/", max_ammo)
	
	if not ammo_added:
		print("ℹ️ No se pudo añadir munición - verifica los tipos de armas")

# ========== GETTERS Y CONSULTAS ==========

# OBTENER ARMA ACTUAL
func get_current_weapon() -> Dictionary:
	return current_weapon

# OBTENER ARMA EN SLOT ESPECÍFICO
func get_weapon_in_slot(slot: int) -> Dictionary:
	if slot >= 0 and slot < weapon_instances.size() and weapon_instances[slot]:
		return weapon_instances[slot].get_weapon_data()
	return {}

# OBTENER TODOS LOS SLOTS DE ARMAS
func get_weapon_slots() -> Array:
	return weapon_instances.duplicate()

# CALCULAR DAÑO TOTAL
func get_total_damage() -> int:
	if not current_weapon.is_empty():
		var weapon_instance = weapon_instances[current_slot]
		if weapon_instance:
			return weapon_instance.get_total_damage(base_player_damage)
	return base_player_damage

# ACTUALIZAR DAÑO DEL JUGADOR
func update_player_damage():
	player_damage_updated.emit(get_total_damage())

# VERIFICAR SI SE ESTÁ RECARGANDO
func is_weapon_reloading() -> bool:
	return is_reloading

# OBTENER CADENCIA DE DISPARO
func get_fire_rate() -> float:
	if not current_weapon.is_empty():
		return current_weapon.fire_rate
	return 0.3

# ESTABLECER DAÑO BASE
func set_base_damage(damage: int):
	base_player_damage = damage
	update_player_damage()
	print("⚔️ Daño base actualizado: ", base_player_damage)

# ========== FUNCIONES DE UTILIDAD ==========

# OBTENER NOMBRE DEL TIPO DE ARMA
func get_weapon_type_name(weapon_type: int) -> String:
	for key in WeaponType:
		if WeaponType[key] == weapon_type:
			return key
	return "Desconocida"

# VERIFICAR SI UN SLOT TIENE ARMA
func has_weapon_in_slot(slot: int) -> bool:
	return slot >= 0 and slot < weapon_instances.size() and weapon_instances[slot] != null

# OBTENER INFORMACIÓN DEL ARMA ACTUAL
func get_current_weapon_info() -> String:
	if current_weapon and not current_weapon.is_empty():
		return "%s (Nivel %d, Daño: %d, Cadencia: %.1fs, Munición: %d/%d, Tipo: %d)" % [
			current_weapon.get("name", "Desconocido"),
			current_weapon.get("level", 1),
			current_weapon.get("total_damage", 0),
			current_weapon.get("fire_rate", 0.3),
			ammo,
			max_ammo,
			current_weapon.get("weapon_type", -1)
		]
	return "Ninguna arma equipada"

# ========== DEBUG Y ESTADO ==========

# MOSTRAR ESTADO COMPLETO DEL SISTEMA
func print_weapon_status():
	print("=== ESTADO DEL SISTEMA DE ARMAS ===")
	print("Arma actual: ", get_current_weapon_info())
	print("Daño total: ", get_total_damage())
	print("Recargando: ", is_reloading)
	
	print("--- Slots de armas ---")
	for i in range(weapon_instances.size()):
		var weapon_instance = weapon_instances[i]
		var slot_indicator = "▶ " if i == current_slot else "  "
		if weapon_instance:
			var weapon_data = weapon_instance.get_weapon_data()
			print("%sSlot %d: %s (Nivel %d) - %d/%d balas - %d mejoras - Tipo: %d" % [
				slot_indicator, i + 1, 
				weapon_data.name, weapon_data.level,
				weapon_data.current_ammo if weapon_data.has("current_ammo") else weapon_data.effective_ammo,
				weapon_data.effective_ammo,
				weapon_data.upgrades_count,
				weapon_data.weapon_type
			])
		else:
			print("%sSlot %d: Vacío" % [slot_indicator, i + 1])
	
	print("========================")

# OBTENER ESTADÍSTICAS DE TODAS LAS ARMAS
func get_weapon_stats() -> Dictionary:
	var stats = {
		"current_weapon": get_current_weapon_info(),
		"total_damage": get_total_damage(),
		"is_reloading": is_reloading,
		"weapon_slots": []
	}
	
	for i in range(weapon_instances.size()):
		var weapon_instance = weapon_instances[i]
		var slot_info = {
			"slot": i,
			"is_current": (i == current_slot),
			"has_weapon": (weapon_instance != null)
		}
		
		if weapon_instance:
			var weapon_data = weapon_instance.get_weapon_data()
			slot_info["name"] = weapon_data.name
			slot_info["level"] = weapon_data.level
			slot_info["experience"] = "%d/%d" % [weapon_data.experience, weapon_data.required_exp]
			slot_info["damage"] = weapon_data.total_damage
			slot_info["type"] = get_weapon_type_name(weapon_instance.weapon_type)
			slot_info["upgrades"] = weapon_data.upgrades_count
			slot_info["weapon_type"] = weapon_data.weapon_type
		
		stats.weapon_slots.append(slot_info)
	
	return stats

# ========== COMPATIBILIDAD ==========

func equip_weapon(slot: int, weapon_type: int) -> bool:
	return equip_weapon_to_slot(slot, weapon_type)

func get_ammo() -> int:
	return ammo

func get_max_ammo() -> int:
	return max_ammo

func _exit_tree():
	print("WeaponSystem: Cerrando sistema de armas")
	current_weapon = {}
	weapon_instances = [null, null, null, null]
