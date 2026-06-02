# res://addons/player_inspector/debug_config_manager.gd
@tool
extends Node

# CAMBIO: Nombre DIFERENTE para evitar conflictos
class_name DebugSettingsManager

const CONFIG_PATH = "user://debug_settings.json"

var config_data := {
	"graphics": {
		"decals": true,
		"particles": true,
		"blood_effects": true,
		"shadows": true,
		"reflections": true
	},
	"player_cheats": {
		"god_mode": false,
		"infinite_ammo": false,
		"infinite_stamina": false
	},
	"debug": {
		"show_fps": false,
		"show_hitboxes": false,
		"show_paths": false
	}
}

func _ready():
	load_config()

func load_config():
	if FileAccess.file_exists(CONFIG_PATH):
		var file = FileAccess.open(CONFIG_PATH, FileAccess.READ)
		if file:
			var content = file.get_as_text()
			file.close()
			
			var json = JSON.new()
			if json.parse(content) == OK:
				var loaded = json.get_data()
				_merge_config(loaded)
				print("✅ Configuración debug cargada")
				return
	
	save_config()
	print("⚙️ Configuración debug creada por defecto")

func save_config():
	var file = FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(config_data, "\t"))
		file.close()
		print("💾 Configuración debug guardada")

func _merge_config(new_config: Dictionary):
	for category in new_config.keys():
		if config_data.has(category):
			for key in new_config[category].keys():
				if config_data[category].has(key):
					config_data[category][key] = new_config[category][key]

func get_value(category: String, key: String, default = null):
	if config_data.has(category) and config_data[category].has(key):
		return config_data[category][key]
	return default

func set_value(category: String, key: String, value):
	if not config_data.has(category):
		config_data[category] = {}
	
	config_data[category][key] = value
	save_config()
	return true

func toggle_value(category: String, key: String) -> bool:
	var current = get_value(category, key, false)
	var new_value = not current
	set_value(category, key, new_value)
	return new_value

# Métodos de conveniencia para debug
func toggle_decals() -> bool:
	return toggle_value("graphics", "decals")

func toggle_particles() -> bool:
	return toggle_value("graphics", "particles")

func toggle_blood_effects() -> bool:
	return toggle_value("graphics", "blood_effects")

func toggle_god_mode() -> bool:
	return toggle_value("player_cheats", "god_mode")

func toggle_infinite_ammo() -> bool:
	return toggle_value("player_cheats", "infinite_ammo")

func toggle_show_fps() -> bool:
	return toggle_value("debug", "show_fps")

# Aplicar configuración a la escena actual
func apply_graphics_settings():
	print("🎨 Aplicando configuración de gráficos...")
	
	# Decals
	var decal_system = _find_node_by_type("DecalSystem")
	if decal_system and decal_system.has("enabled"):
		decal_system.enabled = get_value("graphics", "decals", true)
	
	# FPS
	if get_value("debug", "show_fps", false):
		_create_fps_counter()
	else:
		_remove_fps_counter()

func _find_node_by_type(type_name: String) -> Node:
	return _find_node_recursive(get_tree().root, type_name)

func _find_node_recursive(node: Node, type_name: String) -> Node:
	if node.get_class() == type_name:
		return node
	
	for child in node.get_children():
		var result = _find_node_recursive(child, type_name)
		if result:
			return result
	
	return null

func _create_fps_counter():
	# Crear o mostrar contador FPS
	var fps_node = get_tree().root.get_node_or_null("FPSCounter")
	if not fps_node:
		fps_node = Label.new()
		fps_node.name = "FPSCounter"
		fps_node.position = Vector2(10, 10)
		fps_node.add_theme_font_size_override("font_size", 20)
		fps_node.add_theme_color_override("font_color", Color(0, 1, 0))
		
		var timer = Timer.new()
		timer.wait_time = 0.1
		timer.timeout.connect(func():
			fps_node.text = "FPS: " + str(Engine.get_frames_per_second())
		)
		timer.autostart = true
		
		fps_node.add_child(timer)
		get_tree().root.add_child(fps_node)
	
	fps_node.visible = true

func _remove_fps_counter():
	var fps_node = get_tree().root.get_node_or_null("FPSCounter")
	if fps_node:
		fps_node.visible = false
