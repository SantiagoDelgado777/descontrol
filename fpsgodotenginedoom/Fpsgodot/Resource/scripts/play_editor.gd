@tool
extends EditorScript

# Esta clase manejará la UI del inspector personalizado
class_name PlayerEditorInspector

const PlayerConfig = preload("res://Resource/scripts/PlayerConfig.gd")

var player_config: PlayerConfig
var editor_interface: EditorInterface


func _run():
	# CORRECCIÓN: Obtener EditorInterface de forma correcta
	if Engine.is_editor_hint():
		editor_interface = get_editor_interface()
	else:
		print("❌ Este script solo funciona en el editor")
		return
	
	setup_custom_inspector()

func setup_custom_inspector():
	print("🔧 Configurando inspector personalizado para Player...")
	
	# Crear ventana flotante para el inspector personalizado
	var dialog = AcceptDialog.new()
	dialog.title = "🎮 Player Manager - Sistema de Gestión"
	dialog.min_size = Vector2(800, 600)
	
	# Crear contenedor principal con pestañas
	var main_container = VBoxContainer.new()
	dialog.add_child(main_container)
	
	# Pestañas
	var tab_container = TabContainer.new()
	tab_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_container.add_child(tab_container)
	
	# Tab 1: Estadísticas Básicas
	var stats_tab = create_stats_tab()
	tab_container.add_child(stats_tab)
	tab_container.set_tab_title(0, "📊 Estadísticas")
	
	# Tab 2: Armas y Equipo
	var weapons_tab = create_weapons_tab()
	tab_container.add_child(weapons_tab)
	tab_container.set_tab_title(1, "🔫 Armas")
	
	# Tab 3: Inventario
	var inventory_tab = create_inventory_tab()
	tab_container.add_child(inventory_tab)
	tab_container.set_tab_title(2, "🎒 Inventario")
	
	# Tab 4: Movimiento
	var movement_tab = create_movement_tab()
	tab_container.add_child(movement_tab)
	tab_container.set_tab_title(3, "🏃‍♂️ Movimiento")
	
	# Tab 5: Gráficos y Sonido
	var graphics_tab = create_graphics_tab()
	tab_container.add_child(graphics_tab)
	tab_container.set_tab_title(4, "🎬 Gráficos")
	
	# Tab 6: Sistema
	var system_tab = create_system_tab()
	tab_container.add_child(system_tab)
	tab_container.set_tab_title(5, "⚙️ Sistema")
	
	# Botones de acción
	var button_container = HBoxContainer.new()
	main_container.add_child(button_container)
	
	var save_button = Button.new()
	save_button.text = "💾 Guardar Cambios"
	save_button.pressed.connect(_on_save_pressed)
	button_container.add_child(save_button)
	
	var load_button = Button.new()
	load_button.text = "📂 Cargar Configuración"
	load_button.pressed.connect(_on_load_pressed)
	button_container.add_child(load_button)
	
	var reset_button = Button.new()
	reset_button.text = "🔄 Restablecer"
	reset_button.pressed.connect(_on_reset_pressed)
	button_container.add_child(reset_button)
	
	# Mostrar diálogo
	if editor_interface:
		editor_interface.get_base_control().add_child(dialog)
		dialog.popup_centered()
	else:
		print("❌ No se pudo obtener editor_interface")
func create_stats_tab() -> Control:
	var container = VBoxContainer.new()
	
	# Salud
	var health_section = create_section("❤️ Salud")
	health_section.add_child(create_labeled_slider("Salud Máxima:", 50, 500, 100))
	health_section.add_child(create_labeled_slider("Regeneración:", 0.0, 10.0, 0.5))
	container.add_child(health_section)
	
	# Escudo
	var shield_section = create_section("🛡️ Escudo")
	shield_section.add_child(create_labeled_slider("Escudo Máximo:", 0, 200, 100))
	shield_section.add_child(create_labeled_slider("Regeneración:", 0.0, 5.0, 0.3))
	container.add_child(shield_section)
	
	# Stamina
	var stamina_section = create_section("⚡ Stamina")
	stamina_section.add_child(create_labeled_slider("Stamina Máxima:", 50, 200, 100))
	stamina_section.add_child(create_labeled_slider("Drenaje:", 10.0, 50.0, 25.0))
	stamina_section.add_child(create_labeled_slider("Regeneración:", 10.0, 50.0, 20.0))
	container.add_child(stamina_section)
	
	return container

func create_weapons_tab() -> Control:
	var container = VBoxContainer.new()
	
	# Configuración General
	var general_section = create_section("🎯 Configuración General")
	general_section.add_child(create_labeled_slider("Sensibilidad Mouse:", 0.001, 0.01, 0.005))
	general_section.add_child(create_labeled_slider("Daño Base:", 5, 50, 10))
	general_section.add_child(create_labeled_slider("Probabilidad Crítico:", 0.0, 1.0, 0.05))
	general_section.add_child(create_labeled_slider("Multiplicador Crítico:", 1.0, 5.0, 2.0))
	container.add_child(general_section)
	
	# Munición por Tipo de Arma
	var ammo_section = create_section("📦 Munición por Tipo")
	
	var ammo_grid = GridContainer.new()
	ammo_grid.columns = 2
	
	# Pistola
	ammo_grid.add_child(create_label("🔫 Pistola:"))
	ammo_grid.add_child(create_spin_box(0, 999, 60))
	
	# Escopeta
	ammo_grid.add_child(create_label("💥 Escopeta:"))
	ammo_grid.add_child(create_spin_box(0, 999, 24))
	
	# Subfusil
	ammo_grid.add_child(create_label("🔹 Subfusil:"))
	ammo_grid.add_child(create_spin_box(0, 999, 90))
	
	ammo_section.add_child(ammo_grid)
	container.add_child(ammo_section)
	
	return container

func create_inventory_tab() -> Control:
	var container = VBoxContainer.new()
	
	var inventory_section = create_section("🎒 Gestión de Inventario")
	
	# Tamaño del inventario
	inventory_section.add_child(create_labeled_slider("Tamaño Inventario:", 8, 32, 16))
	
	# Slots de arma
	var weapon_slots_section = create_subsection("🔫 Slots de Arma")
	
	var slots_grid = GridContainer.new()
	slots_grid.columns = 4
	
	for i in range(4):
		var slot_label = create_label("Slot %d:" % (i + 1))
		slots_grid.add_child(slot_label)
		
		var slot_combo = OptionButton.new()
		slot_combo.add_item("Vacío", -1)
		slot_combo.add_item("Pistola", 3)
		slot_combo.add_item("Escopeta", 4)
		slot_combo.add_item("Subfusil", 5)
		slot_combo.add_item("Puños", 6)
		slots_grid.add_child(slot_combo)
	
	weapon_slots_section.add_child(slots_grid)
	inventory_section.add_child(weapon_slots_section)
	
	# Items iniciales
	var initial_items_section = create_subsection("📦 Items Iniciales")
	
	var items_check_grid = GridContainer.new()
	items_check_grid.columns = 2
	
	var initial_items = [
		["Poción de Vida", 0],
		["Poción de Escudo", 1],
		["Paquete de Munición", 2]
	]
	
	for item in initial_items:
		var check = CheckBox.new()
		check.text = item[0]
		check.button_pressed = true
		items_check_grid.add_child(check)
	
	initial_items_section.add_child(items_check_grid)
	inventory_section.add_child(initial_items_section)
	
	container.add_child(inventory_section)
	
	return container

func create_movement_tab() -> Control:
	var container = VBoxContainer.new()
	
	# Velocidades
	var speed_section = create_section("🏃‍♂️ Velocidades")
	speed_section.add_child(create_labeled_slider("Velocidad Base:", 1.0, 20.0, 6.0))
	speed_section.add_child(create_labeled_slider("Multiplicador Sprint:", 1.1, 3.0, 1.5))
	speed_section.add_child(create_labeled_slider("Multiplicador Agachado:", 0.3, 0.9, 0.6))
	container.add_child(speed_section)
	
	# Dash
	var dash_section = create_section("💨 Dash")
	dash_section.add_child(create_labeled_slider("Multiplicador Dash:", 2.0, 10.0, 5.0))
	dash_section.add_child(create_labeled_slider("Duración Dash:", 0.05, 1.0, 0.15))
	dash_section.add_child(create_labeled_slider("Cooldown Dash:", 0.5, 5.0, 1.0))
	container.add_child(dash_section)
	
	# Gravedad y Salto
	var physics_section = create_section("🌍 Física")
	physics_section.add_child(create_labeled_slider("Gravedad:", 10.0, 50.0, 30.0))
	physics_section.add_child(create_labeled_slider("Fuerza Salto:", 5.0, 30.0, 13.0))
	container.add_child(physics_section)
	
	return container

func create_graphics_tab() -> Control:
	var container = VBoxContainer.new()
	
	# Head Bobbing
	var headbob_section = create_section("👀 Head Bobbing")
	headbob_section.add_child(create_checkbox("Activar Head Bobbing", true))
	headbob_section.add_child(create_labeled_slider("Intensidad Caminar:", 0.0, 0.2, 0.05))
	headbob_section.add_child(create_labeled_slider("Velocidad Caminar:", 5.0, 20.0, 10.0))
	headbob_section.add_child(create_labeled_slider("Intensidad Correr:", 0.0, 0.3, 0.08))
	headbob_section.add_child(create_labeled_slider("Velocidad Correr:", 5.0, 20.0, 14.0))
	container.add_child(headbob_section)
	
	# Movimientos de Arma
	var weapon_movement_section = create_section("🔫 Movimientos de Arma")
	weapon_movement_section.add_child(create_checkbox("Activar Movimientos", true))
	weapon_movement_section.add_child(create_labeled_slider("Intensidad Bobbing:", 0.0, 0.1, 0.05))
	weapon_movement_section.add_child(create_labeled_slider("Velocidad Bobbing:", 5.0, 20.0, 10.0))
	weapon_movement_section.add_child(create_labeled_slider("Intensidad Sway:", 0.0, 0.1, 0.03))
	container.add_child(weapon_movement_section)
	
	# Camera Shake
	var shake_section = create_section("📷 Camera Shake")
	shake_section.add_child(create_labeled_slider("Intensidad Máxima:", 0.1, 1.0, 0.5))
	shake_section.add_child(create_labeled_slider("Decaimiento:", 1.0, 5.0, 2.0))
	container.add_child(shake_section)
	
	return container

func create_system_tab() -> Control:
	var container = VBoxContainer.new()
	
	# Guardado
	var save_section = create_section("💾 Sistema de Guardado")
	save_section.add_child(create_checkbox("Autoguardado Habilitado", true))
	save_section.add_child(create_labeled_slider("Intervalo Autoguardado (s):", 30.0, 300.0, 60.0))
	container.add_child(save_section)
	
	# Debug
	var debug_section = create_section("🐛 Debug")
	debug_section.add_child(create_checkbox("Modo Debug", false))
	debug_section.add_child(create_checkbox("God Mode", false))
	debug_section.add_child(create_checkbox("Munición Infinita", false))
	container.add_child(debug_section)
	
	# Estadísticas
	var stats_section = create_section("📈 Estadísticas del Juego")
	
	var stats_grid = GridContainer.new()
	stats_grid.columns = 2
	
	var stats = [
		["💰 Dinero Actual:", "spin_box", 0, 999999, 0],
		["🎯 Enemigos Eliminados:", "spin_box", 0, 9999, 0],
		["⏱️ Tiempo de Juego (min):", "spin_box", 0, 9999, 0],
		["🔫 Armas Descubiertas:", "spin_box", 0, 20, 0]
	]
	
	for stat in stats:
		stats_grid.add_child(create_label(stat[0]))
		if stat[1] == "spin_box":
			stats_grid.add_child(create_spin_box(stat[2], stat[3], stat[4]))
	
	stats_section.add_child(stats_grid)
	container.add_child(stats_section)
	
	return container

# ========== FUNCIONES AUXILIARES ==========

func create_section(title: String) -> VBoxContainer:
	var section = VBoxContainer.new()
	section.add_child(create_label(title, true))
	return section

func create_subsection(title: String) -> VBoxContainer:
	var subsection = VBoxContainer.new()
	subsection.add_child(create_label(title, false, true))
	return subsection

func create_label(text: String, is_section_title: bool = false, is_subsection: bool = false) -> Label:
	var label = Label.new()
	label.text = text
	
	if is_section_title:
		label.add_theme_font_size_override("font_size", 18)
		label.add_theme_color_override("font_color", Color(0.2, 0.6, 1.0))
	elif is_subsection:
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.2))
	else:
		label.add_theme_font_size_override("font_size", 12)
	
	return label

func create_labeled_slider(label_text: String, min_value: float, max_value: float, default_value: float) -> HBoxContainer:
	var container = HBoxContainer.new()
	
	var label = Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.add_child(label)
	
	var slider = HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.value = default_value
	# CORRECCIÓN: Cambiar slizer por slider y usar snapped en lugar de stepify
	slider.step = 0.01 if (max_value - min_value) < 1.0 else 1.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.add_child(slider)
	
	var value_label = Label.new()
	value_label.text = str(default_value)
	value_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	
	# CORRECCIÓN: Usar snapped en lugar de stepify
	slider.value_changed.connect(func(value):
		if (max_value - min_value) < 1.0:
			value_label.text = str(snapped(value, 0.01))
		else:
			value_label.text = str(int(value))
	)
	container.add_child(value_label)
	
	return container

func create_spin_box(min_value: float, max_value: float, default_value: float) -> SpinBox:
	var spin_box = SpinBox.new()
	spin_box.min_value = min_value
	spin_box.max_value = max_value
	spin_box.value = default_value
	spin_box.step = 1.0
	return spin_box

func create_checkbox(text: String, default: bool = false) -> CheckBox:
	var checkbox = CheckBox.new()
	checkbox.text = text
	checkbox.button_pressed = default
	return checkbox

func _on_save_pressed():
	print("💾 Guardando configuración del jugador...")
	# Aquí implementarías la lógica para guardar todos los cambios
	
func _on_load_pressed():
	print("📂 Cargando configuración...")
	# Lógica para cargar configuración guardada
	
func _on_reset_pressed():
	print("🔄 Restableciendo a valores por defecto...")
