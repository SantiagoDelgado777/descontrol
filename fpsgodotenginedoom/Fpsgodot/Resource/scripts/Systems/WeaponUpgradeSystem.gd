extends Node
class_name WeaponUpgradeSystem

# Tipos de mejoras con IDs consistentes
enum UpgradeType {
	MAGAZINE = 0,    # +Munición
	SIGHT = 1,       # +Precisión  
	BARREL = 2,      # +Daño
	GRIP = 3,        # -Retroceso
	STOCK = 4,       # +Estabilidad
	TRIGGER = 5      # +Cadencia
}

# Configuración de mejoras balanceada
const UPGRADE_DATA = {
	UpgradeType.MAGAZINE: {
		"name": "Cargador Extendido",
		"description": "Aumenta la capacidad de munición en 25%",
		"max_level": 5,
		"bonus_per_level": {"ammo_multiplier": 0.25},
		"icon": "📦",
		"cost_multiplier": 1.0
	},
	UpgradeType.SIGHT: {
		"name": "Mira de Precisión", 
		"description": "Mejora la precisión en 15%",
		"max_level": 4,
		"bonus_per_level": {"accuracy_bonus": 0.15},
		"icon": "🎯",
		"cost_multiplier": 1.2
	},
	UpgradeType.BARREL: {
		"name": "Cañón Mejorado",
		"description": "Aumenta el daño en 10%",
		"max_level": 6,
		"bonus_per_level": {"damage_multiplier": 0.10},
		"icon": "🔧",
		"cost_multiplier": 1.5
	},
	UpgradeType.GRIP: {
		"name": "Empuñadura Estabilizadora",
		"description": "Reduce el retroceso en 20%",
		"max_level": 3,
		"bonus_per_level": {"recoil_reduction": 0.20},
		"icon": "🔄",
		"cost_multiplier": 1.3
	},
	UpgradeType.STOCK: {
		"name": "Culata Reforzada", 
		"description": "Mejora la estabilidad en 25%",
		"max_level": 3,
		"bonus_per_level": {"stability_bonus": 0.25},
		"icon": "⚡",
		"cost_multiplier": 1.4
	},
	UpgradeType.TRIGGER: {
		"name": "Gatillo Mejorado",
		"description": "Aumenta la cadencia en 8%",
		"max_level": 4,
		"bonus_per_level": {"fire_rate_multiplier": -0.08}, # Menos tiempo entre disparos
		"icon": "💥",
		"cost_multiplier": 1.6
	}
}

# Estructura de datos optimizada
var weapon_upgrades: Dictionary = {}  # weapon_id -> Dictionary de upgrades

class WeaponUpgrade:
	var type: int
	var level: int = 1
	var applied_date: int
	
	func _init(upgrade_type: int):
		type = upgrade_type
		applied_date = Time.get_unix_time_from_system()
	
	func get_bonuses() -> Dictionary:
		var upgrade_info = UPGRADE_DATA[type]
		var bonuses = {}
		
		for bonus_type in upgrade_info.bonus_per_level:
			bonuses[bonus_type] = upgrade_info.bonus_per_level[bonus_type] * level
		
		return bonuses
	
	func can_upgrade() -> bool:
		return level < UPGRADE_DATA[type].max_level
	
	func get_next_level_cost(base_cost: int) -> int:
		var upgrade_info = UPGRADE_DATA[type]
		return int(base_cost * upgrade_info.cost_multiplier * level)

func _ready():
	print("✅ WeaponUpgradeSystem inicializado")
	print("   Mejoras disponibles: ", UPGRADE_DATA.size())

# Gestión principal de mejoras
func add_upgrade(weapon_id: int, upgrade_type: int) -> Dictionary:
	if upgrade_type not in UPGRADE_DATA:
		print("❌ Tipo de mejora no válido: ", upgrade_type)
		return {"success": false, "reason": "invalid_type"}
	
	# Inicializar arma si no existe
	if not weapon_upgrades.has(weapon_id):
		weapon_upgrades[weapon_id] = {}
	
	var weapon_upgrade_list = weapon_upgrades[weapon_id]
	
	# Verificar si ya tiene esta mejora
	if weapon_upgrade_list.has(upgrade_type):
		var existing_upgrade = weapon_upgrade_list[upgrade_type]
		
		if existing_upgrade.can_upgrade():
			existing_upgrade.level += 1
			print("⬆️ Mejora de nivel: ", UPGRADE_DATA[upgrade_type].name, " -> Nivel ", existing_upgrade.level)
			return {"success": true, "action": "upgraded", "new_level": existing_upgrade.level}
		else:
			print("❌ Mejora al máximo nivel: ", UPGRADE_DATA[upgrade_type].name)
			return {"success": false, "reason": "max_level"}
	else:
		# Nueva mejora
		var new_upgrade = WeaponUpgrade.new(upgrade_type)
		weapon_upgrade_list[upgrade_type] = new_upgrade
		print("✅ Nueva mejora aplicada: ", UPGRADE_DATA[upgrade_type].name, " a arma ", weapon_id)
		return {"success": true, "action": "added", "new_level": 1}

func remove_upgrade(weapon_id: int, upgrade_type: int) -> bool:
	if weapon_upgrades.has(weapon_id) and weapon_upgrades[weapon_id].has(upgrade_type):
		weapon_upgrades[weapon_id].erase(upgrade_type)
		print("➖ Mejora removida: ", UPGRADE_DATA[upgrade_type].name, " de arma ", weapon_id)
		return true
	return false

# Cálculo de bonificaciones
func calculate_weapon_bonuses(weapon_id: int) -> Dictionary:
	var bonuses = {
		"damage_multiplier": 1.0,
		"ammo_multiplier": 1.0,
		"accuracy_bonus": 0.0,
		"recoil_reduction": 0.0,
		"stability_bonus": 0.0,
		"fire_rate_multiplier": 1.0,
		"total_upgrades": 0
	}
	
	if not weapon_upgrades.has(weapon_id):
		return bonuses
	
	var weapon_upgrade_list = weapon_upgrades[weapon_id]
	bonuses.total_upgrades = weapon_upgrade_list.size()
	
	for upgrade_type in weapon_upgrade_list:
		var upgrade = weapon_upgrade_list[upgrade_type]
		var upgrade_bonuses = upgrade.get_bonuses()
		
		# Aplicar bonificaciones acumulativas
		for bonus_type in upgrade_bonuses:
			match bonus_type:
				"damage_multiplier":
					bonuses.damage_multiplier += upgrade_bonuses[bonus_type]
				"ammo_multiplier":
					bonuses.ammo_multiplier += upgrade_bonuses[bonus_type]
				"accuracy_bonus":
					bonuses.accuracy_bonus += upgrade_bonuses[bonus_type]
				"recoil_reduction":
					bonuses.recoil_reduction += upgrade_bonuses[bonus_type]
				"stability_bonus":
					bonuses.stability_bonus += upgrade_bonuses[bonus_type]
				"fire_rate_multiplier":
					bonuses.fire_rate_multiplier += upgrade_bonuses[bonus_type]
	
	# Asegurar valores mínimos
	bonuses.damage_multiplier = max(bonuses.damage_multiplier, 1.0)
	bonuses.ammo_multiplier = max(bonuses.ammo_multiplier, 1.0)
	bonuses.fire_rate_multiplier = max(bonuses.fire_rate_multiplier, 0.5) # Máximo 2x cadencia
	
	return bonuses

# Consultas del sistema
func get_weapon_upgrades(weapon_id: int) -> Array:
	var upgrades_list = []
	
	if weapon_upgrades.has(weapon_id):
		for upgrade_type in weapon_upgrades[weapon_id]:
			var upgrade = weapon_upgrades[weapon_id][upgrade_type]
			var upgrade_info = UPGRADE_DATA[upgrade_type]
			
			upgrades_list.append({
				"type": upgrade_type,
				"name": upgrade_info.name,
				"level": upgrade.level,
				"max_level": upgrade_info.max_level,
				"description": upgrade_info.description,
				"icon": upgrade_info.icon,
				"can_upgrade": upgrade.can_upgrade(),
				"applied_date": upgrade.applied_date
			})
	
	return upgrades_list

func has_upgrade(weapon_id: int, upgrade_type: int) -> bool:
	return (weapon_upgrades.has(weapon_id) and 
			weapon_upgrades[weapon_id].has(upgrade_type))

func get_upgrade_level(weapon_id: int, upgrade_type: int) -> int:
	if has_upgrade(weapon_id, upgrade_type):
		return weapon_upgrades[weapon_id][upgrade_type].level
	return 0

func get_total_upgrades_count() -> int:
	var total = 0
	for weapon_id in weapon_upgrades:
		total += weapon_upgrades[weapon_id].size()
	return total

# Información de mejoras disponibles
func get_upgrade_info(upgrade_type: int) -> Dictionary:
	if upgrade_type in UPGRADE_DATA:
		return UPGRADE_DATA[upgrade_type].duplicate()
	return {}

func get_available_upgrades() -> Array:
	var available = []
	for upgrade_type in UPGRADE_DATA:
		available.append({
			"type": upgrade_type,
			"name": UPGRADE_DATA[upgrade_type].name,
			"description": UPGRADE_DATA[upgrade_type].description,
			"max_level": UPGRADE_DATA[upgrade_type].max_level,
			"icon": UPGRADE_DATA[upgrade_type].icon
		})
	return available

# Persistencia
func save_data() -> Dictionary:
	var save_dict = {}
	
	for weapon_id in weapon_upgrades:
		var weapon_data = {}
		for upgrade_type in weapon_upgrades[weapon_id]:
			var upgrade = weapon_upgrades[weapon_id][upgrade_type]
			weapon_data[str(upgrade_type)] = {
				"level": upgrade.level,
				"applied_date": upgrade.applied_date
			}
		save_dict[str(weapon_id)] = weapon_data
	
	return save_dict

func load_data(data: Dictionary):
	weapon_upgrades.clear()
	
	for weapon_id_str in data:
		var weapon_id = int(weapon_id_str)
		var weapon_data = data[weapon_id_str]
		
		weapon_upgrades[weapon_id] = {}
		
		for upgrade_type_str in weapon_data:
			var upgrade_type = int(upgrade_type_str)
			var upgrade_data = weapon_data[upgrade_type_str]
			
			var upgrade = WeaponUpgrade.new(upgrade_type)
			upgrade.level = upgrade_data.get("level", 1)
			upgrade.applied_date = upgrade_data.get("applied_date", Time.get_unix_time_from_system())
			
			weapon_upgrades[weapon_id][upgrade_type] = upgrade

# Debug y utilidades
func print_weapon_upgrades(weapon_id: int):
	print("=== MEJORAS DEL ARMA ", weapon_id, " ===")
	
	var upgrades = get_weapon_upgrades(weapon_id)
	if upgrades.is_empty():
		print("  Sin mejoras")
	else:
		for upgrade in upgrades:
			print("  ", upgrade.name, " - Nivel ", upgrade.level, "/", upgrade.max_level)
	
	var bonuses = calculate_weapon_bonuses(weapon_id)
	print("  Bonificaciones totales:")
	print("    Daño: x", bonuses.damage_multiplier)
	print("    Munición: x", bonuses.ammo_multiplier)
	print("    Precisión: +", bonuses.accuracy_bonus)
	print("    Retroceso: -", bonuses.recoil_reduction)
	print("    Total mejoras: ", bonuses.total_upgrades)
	print("==========================")

func validate_upgrade_data() -> bool:
	for weapon_id in weapon_upgrades:
		for upgrade_type in weapon_upgrades[weapon_id]:
			var upgrade = weapon_upgrades[weapon_id][upgrade_type]
			var upgrade_info = UPGRADE_DATA[upgrade_type]
			
			if upgrade.level < 1 or upgrade.level > upgrade_info.max_level:
				print("❌ Nivel de mejora inválido para arma ", weapon_id, ", tipo ", upgrade_type)
				return false
	
	return true
