# res://addons/weapon_inspector/weapon_advanced_editor.gd
@tool
extends Control

class_name WeaponAdvancedEditor

var player_node: Node = null
var current_weapon_id: int = -1
var weapon_data_cache: Dictionary = {}

func setup(player: Node):
	player_node = player
	if player_node and player_node.has("ITEM_DATA"):
		weapon_data_cache = player_node.ITEM_DATA.duplicate(true)
		print("📂 Cargados datos de armas:", weapon_data_cache.size())
		create_ui()

func create_ui():
	# Limpiar UI existente
	for child in get_children():
		child.queue_free()
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var container = VBoxContainer.new()
	container.add_theme_constant_override("separation", 10)
	
	# Título
	var title = Label.new()
	title.text = "🔫 EDITOR AVANZADO DE ARMAS"
	title.add_theme_font_size_override("font_size", 16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	container.add_child(title)
	
	container.add_child(HSeparator.new())
	
	# Grid de selección de armas
	var weapons_grid = create_weapons_grid()
	container.add_child(weapons_grid)
	
	# Panel de propiedades (se mostrará al seleccionar arma)
	var properties_panel = VBoxContainer.new()
	properties_panel.name = "PropertiesPanel"
	properties_panel.visible = false
	container.add_child(properties_panel)
	
	scroll.add_child(container)
	add_child(scroll)

func create_weapons_grid() -> GridContainer:
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	
	# Crear botones para cada arma
	for weapon_id in [3, 4, 5, 6, 7]:  # IDs de armas comunes
		var weapon_data = weapon_data_cache.get(weapon_id, {})
		var weapon_name = weapon_data.get("name", "Arma %d" % weapon_id)
		
		var btn = Button.new()
		btn.text = weapon_name
		btn.custom_minimum_size.x = 100
		btn.pressed.connect(_on_weapon_button_pressed.bind(weapon_id))
		grid.add_child(btn)
	
	return grid

func _on_weapon_button_pressed(weapon_id: int):
	current_weapon_id = weapon_id
	show_weapon_properties(weapon_id)

func show_weapon_properties(weapon_id: int):
	var properties_panel = get_node_or_null("PropertiesPanel")
	if not properties_panel:
		return
	
	# Limpiar panel anterior
	for child in properties_panel.get_children():
		child.queue_free()
	
	var weapon_data = weapon_data_cache.get(weapon_id, {})
	if weapon_data.is_empty():
		print("❌ No hay datos para arma ID:", weapon_id)
		return
	
	properties_panel.visible = true
	
	# Título de la arma
	var title = Label.new()
	title.text = "Editando: " + weapon_data.get("name", "Arma %d" % weapon_id)
	title.add_theme_font_size_override("font_size", 14)
	properties_panel.add_child(title)
	
	properties_panel.add_child(HSeparator.new())
	
	# Sección de propiedades
	var properties_section = VBoxContainer.new()
	properties_section.add_theme_constant_override("separation", 5)
	
	# Daño
	properties_section.add_child(create_property_row("Daño:", "damage", 
		weapon_data.get("damage", 10), 1, 100))
	
	# Cadencia
	properties_section.add_child(create_property_row("Cadencia:", "fire_rate",
		weapon_data.get("fire_rate", 0.3), 0.05, 2.0, 0.05))
	
	# Munición
	properties_section.add_child(create_property_row("Munición:", "max_ammo",
		weapon_data.get("max_ammo", 12), 1, 100))
	
	# Precisión
	properties_section.add_child(create_property_row("Precisión:", "accuracy",
		weapon_data.get("accuracy", 1.0), 0.1, 2.0, 0.1))
	
	properties_panel.add_child(properties_section)
	
	# Botones de acción
	var action_buttons = HBoxContainer.new()
	action_buttons.add_theme_constant_override("separation", 10)
	
	var apply_btn = Button.new()
	apply_btn.text = "💾 Aplicar"
	apply_btn.pressed.connect(_apply_weapon_changes)
	action_buttons.add_child(apply_btn)
	
	var reset_btn = Button.new()
	reset_btn.text = "🔄 Restablecer"
	reset_btn.pressed.connect(_reset_weapon_changes)
	action_buttons.add_child(reset_btn)
	
	properties_panel.add_child(action_buttons)

func create_property_row(label_text: String, property_name: String, 
						value: float, min_val: float, max_val: float, 
						step: float = 1.0) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 100
	row.add_child(label)
	
	var slider = HSlider.new()
	slider.name = "prop_%s_%d" % [property_name, current_weapon_id]
	slider.min_value = min_val
	slider.max_value = max_val
	slider.value = value
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	
	var value_label = Label.new()
	value_label.name = "value_%s_%d" % [property_name, current_weapon_id]
	value_label.custom_minimum_size.x = 40
	value_label.text = str(value)
	row.add_child(value_label)
	
	# Conectar señal
	slider.value_changed.connect(func(v):
		value_label.text = str(snapped(v, step))
		# Actualizar cache
		if weapon_data_cache.has(current_weapon_id):
			weapon_data_cache[current_weapon_id][property_name] = snapped(v, step)
	)
	
	return row

func _apply_weapon_changes():
	if not player_node or not weapon_data_cache.has(current_weapon_id):
		return
	
	# Actualizar datos del jugador
	player_node.ITEM_DATA[current_weapon_id] = weapon_data_cache[current_weapon_id].duplicate()
	print("✅ Cambios aplicados a arma ID:", current_weapon_id)

func _reset_weapon_changes():
	if not player_node or not player_node.has("ITEM_DATA"):
		return
	
	# Restaurar datos originales
	weapon_data_cache[current_weapon_id] = player_node.ITEM_DATA[current_weapon_id].duplicate(true)
	show_weapon_properties(current_weapon_id)
	print("🔄 Valores restablecidos para arma ID:", current_weapon_id)
