# res://addons/player_inspector/player_dock_panel.gd
@tool
extends Control

class_name PlayerDockPanel

var player_node: Node = null
var weapon_editor_panel = null
var config_editor_panel = null
var property_controls = {}
var applied_changes = {}  # Para rastrear cambios aplicados

func _ready():
	create_ui()
	print("🎮 Player Dock Panel listo")

func setup(player: Node):
	player_node = player
	print("🎮 Player Dock Panel configurado con jugador: ", player.name)
	
	# Limpiar controles anteriores
	property_controls.clear()
	applied_changes.clear()
	
	# Configurar el editor de armas si existe
	if weapon_editor_panel and weapon_editor_panel.has_method("setup"):
		weapon_editor_panel.setup(player)
	
	# Actualizar todos los controles con valores actuales
	_update_all_controls()
	
	# Mostrar información del jugador
	_show_player_info()

func _show_player_info():
	if not player_node:
		return
	
	print("📊 INFORMACIÓN DEL JUGADOR:")
	print("   Nombre: ", player_node.name)
	print("   Salud: ", player_node.health if player_node.has("health") else "N/A")
	print("   Escudo: ", player_node.shield if player_node.has("shield") else "N/A")
	print("   Dinero: ", player_node.money if player_node.has("money") else "N/A")

func create_ui():
	# Limpiar UI existente
	for child in get_children():
		child.queue_free()
	
	var main_container = VBoxContainer.new()
	main_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	# Título
	var title = Label.new()
	title.text = "🎮 PLAYER MANAGER"
	title.add_theme_font_size_override("font_size", 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_container.add_child(title)
	
	main_container.add_child(HSeparator.new())
	
	# Mensaje informativo
	var info_label = Label.new()
	info_label.text = "⚠️ Los cambios requieren reiniciar el juego (F5)"
	info_label.add_theme_font_size_override("font_size", 10)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.add_theme_color_override("font_color", Color(1, 0.8, 0))
	main_container.add_child(info_label)
	
	# Pestañas
	var tab_container = TabContainer.new()
	tab_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	# Tab 1: Editor de Armas
	weapon_editor_panel = create_weapon_editor_tab()
	tab_container.add_child(weapon_editor_panel)
	tab_container.set_tab_title(0, "🔫 Armas")
	
	# Tab 2: Configuración del Jugador
	config_editor_panel = create_config_editor_tab()
	tab_container.add_child(config_editor_panel)
	tab_container.set_tab_title(1, "⚙️ Config")
	
	# Tab 3: Estadísticas en Tiempo Real
	var stats_panel = create_stats_tab()
	tab_container.add_child(stats_panel)
	tab_container.set_tab_title(2, "📊 Stats")
	
	main_container.add_child(tab_container)
	
	# Botones de acción
	var action_buttons = create_action_buttons()
	main_container.add_child(action_buttons)
	
	add_child(main_container)

func create_action_buttons() -> HBoxContainer:
	var container = HBoxContainer.new()
	container.add_theme_constant_override("separation", 10)
	container.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Botón de refrescar
	var refresh_btn = Button.new()
	refresh_btn.text = "🔄 Refrescar"
	refresh_btn.tooltip_text = "Sincronizar valores actuales del jugador"
	refresh_btn.pressed.connect(_refresh_data)
	container.add_child(refresh_btn)
	
	# Botón de aplicar cambios
	var apply_btn = Button.new()
	apply_btn.text = "💾 Aplicar"
	apply_btn.tooltip_text = "Guardar cambios (requiere F5)"
	apply_btn.pressed.connect(_apply_all_changes)
	container.add_child(apply_btn)
	
	# Botón de reset
	var reset_btn = Button.new()
	reset_btn.text = "↩️ Reset"
	reset_btn.tooltip_text = "Restablecer valores por defecto"
	reset_btn.pressed.connect(_reset_all)
	container.add_child(reset_btn)
	
	# Separador
	var separator = VSeparator.new()
	separator.custom_minimum_size.x = 2
	container.add_child(separator)
	
	# Botón de consola debug
	var console_btn = Button.new()
	console_btn.text = "💻 Consola"
	console_btn.tooltip_text = "Abrir consola de comandos (F1 en juego)"
	console_btn.pressed.connect(_open_debug_console)
	container.add_child(console_btn)
	
	# Botón de test en juego
	var test_btn = Button.new()
	test_btn.text = "🎮 Test F5"
	test_btn.tooltip_text = "Reiniciar juego para probar cambios"
	test_btn.pressed.connect(_test_in_game)
	container.add_child(test_btn)
	
	# Botón de exportar configuración
	var export_btn = Button.new()
	export_btn.text = "📤 Exportar"
	export_btn.tooltip_text = "Exportar configuración a archivo"
	export_btn.pressed.connect(_export_config)
	container.add_child(export_btn)
	
	# Botón de importar configuración
	var import_btn = Button.new()
	import_btn.text = "📥 Importar"
	import_btn.tooltip_text = "Importar configuración desde archivo"
	import_btn.pressed.connect(_import_config)
	container.add_child(import_btn)
	
	return container


func _export_config():
	if not player_node:
		print("❌ No hay jugador seleccionado")
		return
	
	print("📤 Exportando configuración...")
	
	# Crear diccionario con la configuración actual
	var config_data = {}
	
	# Propiedades a exportar
	var properties_to_export = [
		"max_health", "max_shield", "max_stamina",
		"SPEED", "JUMP_VELOCITY", "GRAVITY",
		"base_damage", "critical_chance", "critical_multiplier",
		"dash_speed_multiplier", "dash_duration"
	]
	
	for prop in properties_to_export:
		if player_node.has(prop):
			config_data[prop] = player_node.get(prop)
	
	# Crear nombre de archivo con timestamp
	var timestamp = Time.get_datetime_string_from_system()
	timestamp = timestamp.replace(":", "_").replace(" ", "_")
	var filename = "player_config_" + timestamp + ".json"
	var filepath = "user://" + filename
	
	# Guardar archivo
	var file = FileAccess.open(filepath, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(config_data, "\t"))
		file.close()
		print("✅ Configuración exportada a: " + filepath)
		print("   " + str(config_data.size()) + " propiedades guardadas")
	else:
		print("❌ Error al exportar configuración")

func _import_config():
	print("📥 Importar configuración:")
	print("   1. Coloca el archivo .json en la carpeta user://")
	print("   2. Usa el comando 'loadconfig [nombre_archivo]' en la consola")
	print("   3. O reinicia el juego con la configuración en user://player_config.json")
	
	# Mostrar archivos disponibles
	var dir = DirAccess.open("user://")
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		var json_files = []
		
		while file_name != "":
			if file_name.ends_with(".json") and not dir.current_is_dir():
				json_files.append(file_name)
			file_name = dir.get_next()
		
		dir.list_dir_end()
		
		if json_files.size() > 0:
			print("   📁 Archivos disponibles en user://:")
			for file in json_files:
				print("     • " + file)
		else:
			print("   📭 No hay archivos .json en user://")

func _open_debug_console():
	print("💻 Abriendo consola de debug...")
	
	# Verificar si ya existe una consola
	var existing_console = get_tree().root.get_node_or_null("DebugConsole")
	if existing_console:
		print("⚠️ La consola ya está abierta")
		return
	
	# Cargar e instanciar la consola
	var console_scene_path = "res://addons/player_inspector/debug_console.tscn"
	if ResourceLoader.exists(console_scene_path):
		var console_scene = load(console_scene_path)
		if console_scene:
			var console_instance = console_scene.instantiate()
			console_instance.name = "DebugConsole"
			get_tree().root.add_child(console_instance)
			print("✅ Consola de debug instanciada")
			
			# Mover al frente
			console_instance.get_parent().move_child(console_instance, console_instance.get_parent().get_child_count() - 1)
		else:
			print("❌ No se pudo cargar la escena de consola")
	else:
		print("❌ No se encuentra la escena de consola en:", console_scene_path)
		print("   Crea la escena debug_console.tscn según las instrucciones")


func create_weapon_editor_tab() -> Control:
	var container = ScrollContainer.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	
	# Cargar el editor de armas
	var weapon_editor_script = preload("res://addons/player_inspector/weapon_editor_panel.gd")
	if weapon_editor_script:
		var editor = weapon_editor_script.new()
		editor.name = "WeaponEditor"
		content.add_child(editor)
	else:
		var error_label = Label.new()
		error_label.text = "Editor de armas no disponible"
		content.add_child(error_label)
	
	container.add_child(content)
	return container

func create_config_editor_tab() -> Control:
	var container = ScrollContainer.new()
	
	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 15)
	
	# Configuración básica
	var basic_section = create_section("⚙️ CONFIGURACIÓN BÁSICA")
	
	# Salud
	var health_row = create_config_row("❤️ Salud Máxima:", "max_health", 100, 50, 500)
	property_controls["max_health"] = health_row
	basic_section.add_child(health_row)
	
	# Escudo
	var shield_row = create_config_row("🛡️ Escudo Máximo:", "max_shield", 100, 0, 200)
	property_controls["max_shield"] = shield_row
	basic_section.add_child(shield_row)
	
	# Stamina
	var stamina_row = create_config_row("⚡ Stamina Máxima:", "max_stamina", 100, 50, 200)
	property_controls["max_stamina"] = stamina_row
	basic_section.add_child(stamina_row)
	
	content.add_child(basic_section)
	
	# Movimiento
	var movement_section = create_section("🏃‍♂️ MOVIMIENTO")
	
	var speed_row = create_config_row("Velocidad Base:", "SPEED", 6.0, 1.0, 20.0, 0.5)
	property_controls["SPEED"] = speed_row
	movement_section.add_child(speed_row)
	
	var jump_row = create_config_row("Fuerza Salto:", "JUMP_VELOCITY", 13.0, 5.0, 30.0, 0.5)
	property_controls["JUMP_VELOCITY"] = jump_row
	movement_section.add_child(jump_row)
	
	var gravity_row = create_config_row("Gravedad:", "GRAVITY", 30.0, 10.0, 50.0, 1.0)
	property_controls["GRAVITY"] = gravity_row
	movement_section.add_child(gravity_row)
	
	content.add_child(movement_section)
	
	# Sistema de disparo
	var shooting_section = create_section("🎯 DISPARO")
	
	var damage_row = create_config_row("Daño Base:", "base_damage", 10, 5, 50, 1)
	property_controls["base_damage"] = damage_row
	shooting_section.add_child(damage_row)
	
	var crit_chance_row = create_config_row("Crítico %:", "critical_chance", 0.05, 0.0, 1.0, 0.01)
	property_controls["critical_chance"] = crit_chance_row
	shooting_section.add_child(crit_chance_row)
	
	var crit_mult_row = create_config_row("Multi. Crítico:", "critical_multiplier", 2.0, 1.0, 5.0, 0.1)
	property_controls["critical_multiplier"] = crit_mult_row
	shooting_section.add_child(crit_mult_row)
	
	content.add_child(shooting_section)
	
	# Sistema de dash
	var dash_section = create_section("💨 DASH")
	
	var dash_speed_row = create_config_row("Velocidad Dash:", "dash_speed_multiplier", 5.0, 2.0, 10.0, 0.5)
	property_controls["dash_speed_multiplier"] = dash_speed_row
	dash_section.add_child(dash_speed_row)
	
	var dash_duration_row = create_config_row("Duración Dash:", "dash_duration", 0.15, 0.05, 1.0, 0.05)
	property_controls["dash_duration"] = dash_duration_row
	dash_section.add_child(dash_duration_row)
	
	content.add_child(dash_section)
	
	container.add_child(content)
	return container

func _show_notification(message: String, is_error: bool = false):
	# Crear una notificación flotante
	var notification = Label.new()
	notification.text = message
	notification.add_theme_font_size_override("font_size", 12)
	
	if is_error:
		notification.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
	else:
		notification.add_theme_color_override("font_color", Color(0.3, 1, 0.3))
	
	notification.position = Vector2(10, 10)
	notification.name = "Notification"
	
	# Agregar y programar eliminación
	add_child(notification)
	
	var timer = Timer.new()
	timer.wait_time = 3.0
	timer.one_shot = true
	timer.timeout.connect(func():
		notification.queue_free()
	)
	notification.add_child(timer)
	timer.start()

func create_stats_tab() -> Control:
	var container = VBoxContainer.new()
	container.add_theme_constant_override("separation", 10)
	
	var stats_label = Label.new()
	stats_label.text = "📈 ESTADÍSTICAS EN TIEMPO REAL"
	stats_label.add_theme_font_size_override("font_size", 14)
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	container.add_child(stats_label)
	
	container.add_child(HSeparator.new())
	
	# Información actual del jugador
	var current_info = VBoxContainer.new()
	current_info.add_theme_constant_override("separation", 5)
	
	var info_title = Label.new()
	info_title.text = "Estado Actual:"
	info_title.add_theme_font_size_override("font_size", 12)
	current_info.add_child(info_title)
	
	# Labels dinámicos para estadísticas
	var health_label = Label.new()
	health_label.name = "current_health"
	current_info.add_child(health_label)
	
	var shield_label = Label.new()
	shield_label.name = "current_shield"
	current_info.add_child(shield_label)
	
	var stamina_label = Label.new()
	stamina_label.name = "current_stamina"
	current_info.add_child(stamina_label)
	
	var money_label = Label.new()
	money_label.name = "current_money"
	current_info.add_child(money_label)
	
	container.add_child(current_info)
	
	container.add_child(HSeparator.new())
	
	# Cambios pendientes
	var pending_changes = VBoxContainer.new()
	pending_changes.add_theme_constant_override("separation", 5)
	
	var changes_title = Label.new()
	changes_title.text = "Cambios Pendientes:"
	changes_title.add_theme_font_size_override("font_size", 12)
	pending_changes.add_child(changes_title)
	
	var changes_label = Label.new()
	changes_label.name = "pending_changes"
	changes_label.text = "Ninguno"
	pending_changes.add_child(changes_label)
	
	container.add_child(pending_changes)
	
	# Timer para actualizar estadísticas
	var timer = Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_update_stats_display)
	timer.autostart = true
	container.add_child(timer)
	
	return container

func _update_stats_display():
	if not player_node:
		return
	
	# Actualizar información actual
	var health_label = get_node_or_null("current_health")
	if health_label and player_node.has("health") and player_node.has("max_health"):
		health_label.text = "❤️ Salud: %d/%d" % [player_node.health, player_node.max_health]
	
	var shield_label = get_node_or_null("current_shield")
	if shield_label and player_node.has("shield") and player_node.has("max_shield"):
		shield_label.text = "🛡️ Escudo: %d/%d" % [player_node.shield, player_node.max_shield]
	
	var stamina_label = get_node_or_null("current_stamina")
	if stamina_label and player_node.has("stamina") and player_node.has("max_stamina"):
		stamina_label.text = "⚡ Stamina: %.1f/%.1f" % [player_node.stamina, player_node.max_stamina]
	
	var money_label = get_node_or_null("current_money")
	if money_label and player_node.has("money"):
		money_label.text = "💰 Dinero: $%d" % player_node.money
	
	# Actualizar cambios pendientes
	var changes_label = get_node_or_null("pending_changes")
	if changes_label:
		if applied_changes.is_empty():
			changes_label.text = "Ninguno"
		else:
			var changes_text = ""
			for prop in applied_changes.keys():
				changes_text += "• %s: %s\n" % [prop, str(applied_changes[prop])]
			changes_label.text = changes_text

func create_section(title: String) -> VBoxContainer:
	var section = VBoxContainer.new()
	section.add_theme_constant_override("separation", 5)
	
	var label = Label.new()
	label.text = "   " + title
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(0.2, 0.8, 0.8))
	
	section.add_child(label)
	section.add_child(HSeparator.new())
	return section

func create_config_row(label_text: String, property_name: String, 
					  default_value: float, min_val: float, max_val: float,
					  step: float = 1.0) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.name = "row_" + property_name
	
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 150
	row.add_child(label)
	
	var slider = HSlider.new()
	slider.name = property_name + "_slider"
	slider.min_value = min_val
	slider.max_value = max_val
	slider.value = default_value
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	row.add_child(slider)
	
	var value_label = Label.new()
	value_label.name = property_name + "_value"
	value_label.custom_minimum_size.x = 50
	value_label.text = str(default_value)
	
	row.add_child(value_label)
	
	# Conectar señal para actualizar etiqueta
	slider.value_changed.connect(func(value):
		value_label.text = str(snapped(value, step))
	)
	
	return row

func _update_all_controls():
	if not player_node:
		return
	
	print("🔄 Actualizando controles con valores del jugador...")
	
	# Propiedades a actualizar
	var properties = [
		"max_health", "max_shield", "max_stamina",
		"SPEED", "JUMP_VELOCITY", "GRAVITY",
		"base_damage", "critical_chance", "critical_multiplier",
		"dash_speed_multiplier", "dash_duration"
	]
	
	for prop in properties:
		if player_node.has(prop):
			var value = player_node.get(prop)
			var row = property_controls.get(prop)
			
			if row:
				var slider = row.get_node(prop + "_slider")
				var label = row.get_node(prop + "_value")
				
				if slider:
					slider.value = value
				if label:
					label.text = str(value)
			
			print("   📝 " + prop + ": " + str(value))

func _refresh_data():
	print("🔄 Refrescando datos del jugador...")
	if player_node:
		_update_all_controls()
		_update_stats_display()
		print("✅ Datos refrescados")

func _apply_all_changes():
	if not player_node:
		print("❌ No hay jugador seleccionado")
		_show_notification("❌ No hay jugador seleccionado", true)
		return
	
	print("💾 APLICANDO CAMBIOS AL JUGADOR...")
	#print("=" * 50)
	
	applied_changes.clear()
	var changes_made = 0
	var errors = 0
	
	# Propiedades principales (siempre intentar)
	var main_properties = [
		"max_health", "max_shield", "max_stamina",
		"SPEED", "JUMP_VELOCITY", "GRAVITY"
	]
	
	for prop_name in main_properties:
		if player_node.has(prop_name):
			var row = property_controls.get(prop_name)
			if row:
				var slider = row.get_node(prop_name + "_slider")
				if slider:
					var new_value = slider.value
					var old_value = player_node.get(prop_name)
					
					if new_value != old_value:
						player_node.set(prop_name, new_value)
						applied_changes[prop_name] = new_value
						changes_made += 1
						
						print("   ✅ " + prop_name + ": " + str(old_value) + " → " + str(new_value))
	
	# Propiedades opcionales (solo si existen)
	var optional_properties = [
		"base_damage", "critical_chance", "critical_multiplier",
		"dash_speed_multiplier", "dash_duration", "mouse_sensitivity"
	]
	
	for prop_name in optional_properties:
		var row = property_controls.get(prop_name)
		if row and player_node.has(prop_name):
			var slider = row.get_node(prop_name + "_slider")
			if slider:
				var new_value = slider.value
				var old_value = player_node.get(prop_name)
				
				if new_value != old_value:
					player_node.set(prop_name, new_value)
					applied_changes[prop_name] = new_value
					changes_made += 1
					
					print("   ✅ " + prop_name + ": " + str(old_value) + " → " + str(new_value))
	
	#print("=" * 50)
	
	if changes_made == 0:
		print("⚠️ No se hicieron cambios (los valores ya están actualizados)")
		_show_notification("⚠️ No hay cambios para aplicar")
	else:
		print("✅ " + str(changes_made) + " cambios aplicados")
		_show_notification("✅ " + str(changes_made) + " cambios aplicados")
		
		# Guardar configuración automáticamente
		_auto_save_config()
		
		print("🎮 Presiona F5 para probar los cambios en el juego")
		print("💻 O usa F1 para abrir la consola y probar comandos")

func _auto_save_config():
	# Guardar configuración automáticamente
	if applied_changes.size() > 0:
		var filepath = "user://player_config_auto.json"
		if save_json_to_file(applied_changes, filepath):
			print("💾 Configuración guardada automáticamente en: " + filepath)

func _apply_immediate_effect(property: String, value):
	# Intentar aplicar efectos inmediatos si el jugador tiene los métodos
	match property:
		"max_health":
			if player_node.has_method("set_max_health"):
				player_node.set_max_health(value)
		
		"max_shield":
			if player_node.has_method("set_max_shield"):
				player_node.set_max_shield(value)
		
		"max_stamina":
			if player_node.has_method("set_max_stamina"):
				player_node.set_max_stamina(value)
		
		"SPEED":
			if player_node.has_method("update_speed"):
				player_node.update_speed()

func _reset_all():
	if not player_node:
		return
	
	print("🔄 Restableciendo todos los valores por defecto...")
	
	# Valores por defecto (ajusta según tu configuración)
	var defaults = {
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
		"dash_duration": 0.15
	}
	
	for prop in defaults.keys():
		if player_node.has(prop):
			player_node.set(prop, defaults[prop])
		
		var row = property_controls.get(prop)
		if row:
			var slider = row.get_node(prop + "_slider")
			var label = row.get_node(prop + "_value")
			
			if slider:
				slider.value = defaults[prop]
			if label:
				label.text = str(defaults[prop])
	
	applied_changes.clear()
	print("✅ Valores restablecidos por defecto")



func _test_in_game():
	print("🎮 PARA PROBAR CAMBIOS EN EL JUEGO:")
	print("   1. Presiona F5 para ejecutar el juego")
	print("   2. Los cambios aplicados se cargarán automáticamente")
	print("   3. Presiona F1 para abrir la consola de comandos")
	print("   4. Usa comandos como 'health 200', 'god', 'decals', etc.")

# Funciones adicionales para manejar archivos JSON
func save_json_to_file(data: Dictionary, filepath: String) -> bool:
	var file = FileAccess.open(filepath, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()
		return true
	return false

func load_json_from_file(filepath: String) -> Dictionary:
	if FileAccess.file_exists(filepath):
		var file = FileAccess.open(filepath, FileAccess.READ)
		if file:
			var content = file.get_as_text()
			file.close()
			
			var json = JSON.new()
			if json.parse(content) == OK:
				return json.get_data()
	
	return {}

func apply_config_from_file(filepath: String):
	if not player_node:
		return false
	
	var config = load_json_from_file(filepath)
	if config.is_empty():
		print("❌ No se pudo cargar configuración desde: " + filepath)
		return false
	
	var applied = 0
	for prop in config.keys():
		if player_node.has(prop):
			player_node.set(prop, config[prop])
			applied += 1
	
	print("✅ " + str(applied) + " propiedades aplicadas desde: " + filepath)
	
	# Actualizar controles
	_update_all_controls()
	
	return true
