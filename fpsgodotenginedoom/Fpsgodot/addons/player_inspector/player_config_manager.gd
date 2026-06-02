# res://addons/player_inspector/player_config_manager.gd
@tool
extends Node

# CAMBIO: Nombre de clase ÚNICO para evitar conflictos
class_name PlayerConfigManager

const CONFIG_PATH = "user://player_config.json"

var config_data = {}

func _ready():
	load_config()

func save_config(data: Dictionary):
	config_data = data.duplicate()
	
	var file = FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(config_data, "\t"))
		file.close()
		print("💾 Configuración del jugador guardada en: " + CONFIG_PATH)
		return true
	else:
		print("❌ Error al guardar configuración del jugador")
		return false

func load_config():
	if FileAccess.file_exists(CONFIG_PATH):
		var file = FileAccess.open(CONFIG_PATH, FileAccess.READ)
		if file:
			var content = file.get_as_text()
			file.close()
			
			var json = JSON.new()
			var error = json.parse(content)
			
			if error == OK:
				config_data = json.get_data()
				print("📂 Configuración del jugador cargada de: " + CONFIG_PATH)
				return config_data
			else:
				print("❌ Error al parsear configuración del jugador: " + json.get_error_message())
	
	# Configuración por defecto del jugador (ajusta según tu juego)
	config_data = get_default_player_config()
	print("⚙️ Usando configuración por defecto del jugador")
	return config_data

func get_default_player_config() -> Dictionary:
	return {
		"max_health": 100,
		"max_shield": 100,
		"max_stamina": 100,
		"SPEED": 6.0,
		"JUMP_VELOCITY": 13.0,
		"GRAVITY": 30.0,
		"base_damage": 10,
		"critical_chance": 0.05,
		"critical_multiplier": 2.0,
		"dash_speed_multiplier": 5.0,
		"dash_duration": 0.15,
		"mouse_sensitivity": 0.005,
		"inventory_size": 16,
		"starting_money": 0,
		"starting_ammo": {
			"pistol": 60,
			"shotgun": 24,
			"smg": 90
		},
		"starting_weapons": [3, -1, -1, -1],  # IDs de armas iniciales
		"starting_inventory": [0, 1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
	}

func apply_to_player(player: Node):
	if not player:
		return
	
	print("🔧 Aplicando configuración del jugador guardada...")
	
	var applied = 0
	for prop in config_data.keys():
		if player.has(prop):
			player.set(prop, config_data[prop])
			applied += 1
		# Manejar configuraciones especiales
		elif prop == "starting_ammo" and player.has("reserve_ammo"):
			# Aplicar munición inicial
			var ammo_data = config_data[prop]
			for weapon_id in ammo_data.keys():
				var weapon_int_id = int(weapon_id)
				player.reserve_ammo[weapon_int_id] = ammo_data[weapon_id]
				applied += 1
	
	print("✅ " + str(applied) + " propiedades aplicadas al jugador")

func get_config_value(property: String, default_value = null):
	return config_data.get(property, default_value)

func update_config_value(property: String, value):
	config_data[property] = value
	return save_config(config_data)

# Métodos específicos para el Player Inspector
func save_current_player_config(player: Node):
	if not player:
		return false
	
	print("💾 Guardando configuración actual del jugador...")
	
	var current_config = {}
	
	# Propiedades básicas
	var basic_properties = [
		"max_health", "max_shield", "max_stamina",
		"SPEED", "JUMP_VELOCITY", "GRAVITY",
		"base_damage", "critical_chance", "critical_multiplier",
		"dash_speed_multiplier", "dash_duration", "mouse_sensitivity"
	]
	
	for prop in basic_properties:
		if player.has(prop):
			current_config[prop] = player.get(prop)
	
	# Munición
	if player.has("reserve_ammo"):
		current_config["starting_ammo"] = player.reserve_ammo.duplicate()
	
	# Dinero
	if player.has("money"):
		current_config["starting_money"] = player.money
	
	# Guardar
	return save_config(current_config)

func reset_to_defaults():
	print("🔄 Restableciendo configuración del jugador a valores por defecto...")
	config_data = get_default_player_config()
	return save_config(config_data)

# Método para exportar/importar
func export_config(export_path: String = "user://player_config_export.json"):
	var file = FileAccess.open(export_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(config_data, "\t"))
		file.close()
		print("📤 Configuración exportada a: " + export_path)
		return true
	return false

func import_config(import_path: String):
	if FileAccess.file_exists(import_path):
		var file = FileAccess.open(import_path, FileAccess.READ)
		if file:
			var content = file.get_as_text()
			file.close()
			
			var json = JSON.new()
			if json.parse(content) == OK:
				config_data = json.get_data()
				save_config(config_data)
				print("📥 Configuración importada de: " + import_path)
				return true
	
	print("❌ No se pudo importar configuración de: " + import_path)
	return false

# Métodos de conveniencia para el editor
func get_player_stats_summary(player: Node = null) -> Dictionary:
	var summary = {}
	
	if player:
		# Estadísticas actuales del jugador
		var stats = ["health", "max_health", "shield", "max_shield", 
					"stamina", "max_stamina", "money", "SPEED", "GRAVITY"]
		
		for stat in stats:
			if player.has(stat):
				summary[stat] = player.get(stat)
	else:
		# Estadísticas de la configuración guardada
		summary = config_data.duplicate()
	
	return summary

func print_config_summary():
	print("📊 RESUMEN DE CONFIGURACIÓN DEL JUGADOR:")
	#print("=" * 50)
	
	if config_data.is_empty():
		print("   (Configuración vacía)")
		return
	
	for category in ["basic", "combat", "movement"]:
		if config_data.has(category):
			print("\n" + category.to_upper() + ":")
			for key in config_data[category].keys():
				print("   • " + key + ": " + str(config_data[category][key]))
		else:
			# Buscar propiedades relacionadas
			var props = []
			match category:
				"basic":
					props = ["max_health", "max_shield", "max_stamina", "money"]
				"combat":
					props = ["base_damage", "critical_chance", "critical_multiplier"]
				"movement":
					props = ["SPEED", "JUMP_VELOCITY", "GRAVITY", "dash_speed_multiplier"]
			
			var found_any = false
			for prop in props:
				if config_data.has(prop):
					if not found_any:
						print("\n" + category.to_upper() + ":")
						found_any = true
					print("   • " + prop + ": " + str(config_data[prop]))
	
	#print("\n" + "=" * 50)
