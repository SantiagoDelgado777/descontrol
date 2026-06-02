# res://addons/player_inspector/weapon_editor_panel.gd
@tool
extends VBoxContainer

var player_node: Node = null
var weapon_data_cache: Dictionary = {}
var current_weapon_id: int = -1

# Referencias a controles
var damage_slider: HSlider = null
var fire_rate_slider: HSlider = null
var ammo_slider: HSlider = null
var accuracy_slider: HSlider = null
var reload_slider: HSlider = null

func setup(player: Node):
	player_node = player
	load_weapon_data()
	create_ui()
	print("🔫 Weapon Editor Panel listo")

func load_weapon_data():
	if not player_node or not player_node.has("ITEM_DATA"):
		print("⚠️ Player no tiene ITEM_DATA")
		return
	
	weapon_data_cache = player_node.ITEM_DATA.duplicate(true)
	print("📂 Cargados datos de %d armas" % weapon_data_cache.size())

func create_ui():
	# Limpiar UI existente
	for child in get_children():
		child.queue_free()
	
	var container = VBoxContainer.new()
	container.add_theme_constant_override("separation", 10)
	
	# Título
	var title = Label.new()
	title.text = "🔫 EDITOR DE ARMAS"
	title.add_theme_font_size_override("font_size", 16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	container.add_child(title)
	
	container.add_child(HSeparator.new())
	
	# Selector de arma
	var selector_section = create_section("🎯 SELECCIONAR ARMA")
	container.add_child(selector_section)
	
	var weapons_grid = create_weapons_grid()
	selector_section.add_child(weapons_grid)
	
	# Panel de propiedades (inicialmente oculto)
	var properties_panel = VBoxContainer.new()
	properties_panel.name = "PropertiesPanel"
	properties_panel.visible = false
	container.add_child(properties_panel)
	
	# Botones globales
	var global_buttons = HBoxContainer.new()
	global_buttons.add_theme_constant_override("separation", 10)
	global_buttons.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var refresh_btn = Button.new()
	refresh_btn.text = "🔄 Recargar"
	refresh_btn.pressed.connect(_reload_weapons)
	global_buttons.add_child(refresh_btn)
	
	var save_all_btn = Button.new()
	save_all_btn.text = "💾 Guardar Todo"
	save_all_btn.pressed.connect(_save_all_weapons)
	global_buttons.add_child(save_all_btn)
	
	container.add_child(global_buttons)
	
	add_child(container)

func create_section(title: String) -> VBoxContainer:
	var section = VBoxContainer.new()
	section.add_theme_constant_override("separation", 5)
	
	var label = Label.new()
	label.text = "   " + title
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.2))
	
	section.add_child(label)
	return section

func create_weapons_grid() -> GridContainer:
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	
	# Botones para cada arma en el cache
	for weapon_id in weapon_data_cache.keys():
		var weapon_data = weapon_data_cache[weapon_id]
		if weapon_data.get("type") != "weapon":
			continue
		
		var btn = Button.new()
		btn.text = weapon_data.get("name", "Arma %d" % weapon_id)
		btn.custom_minimum_size.x = 100
		btn.tooltip_text = "ID: %d\nDaño: %d" % [weapon_id, weapon_data.get("damage", 0)]
		btn.pressed.connect(_on_weapon_selected.bind(weapon_id))
		
		# Resaltar si está equipada
		if player_node and not player_node.current_weapon.is_empty():
			if player_node.current_weapon.get("weapon_type", -1) == weapon_id:
				btn.add_theme_color_override("font_color", Color(0.2, 0.8, 0.2))
		
		grid.add_child(btn)
	
	return grid

func _on_weapon_selected(weapon_id: int):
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
	
	# Encabezado
	var header = Label.new()
	header.text = "Editando: " + weapon_data.get("name", "Arma %d" % weapon_id)
	header.add_theme_font_size_override("font_size", 14)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	properties_panel.add_child(header)
	
	properties_panel.add_child(HSeparator.new())
	
	# Propiedades básicas
	var basic_section = create_section("⚙️ PROPIEDADES BÁSICAS")
	
	# Daño
	var damage_row = create_property_row("Daño:", "damage", 
		weapon_data.get("damage", 10), 1, 100)
	damage_slider = damage_row.get_node("damage_slider")
	basic_section.add_child(damage_row)
	
	# Cadencia
	var fire_rate_row = create_property_row("Cadencia:", "fire_rate",
		weapon_data.get("fire_rate", 0.3), 0.05, 2.0, 0.05)
	fire_rate_slider = fire_rate_row.get_node("fire_rate_slider")
	basic_section.add_child(fire_rate_row)
	
	# Munición
	var ammo_row = create_property_row("Munición:", "max_ammo",
		weapon_data.get("max_ammo", 12), 1, 100)
	ammo_slider = ammo_row.get_node("max_ammo_slider")
	basic_section.add_child(ammo_row)
	
	# Precisión
	var accuracy_row = create_property_row("Precisión:", "accuracy",
		weapon_data.get("accuracy", 1.0), 0.1, 2.0, 0.1)
	accuracy_slider = accuracy_row.get_node("accuracy_slider")
	basic_section.add_child(accuracy_row)
	
	# Tiempo de recarga
	var reload_row = create_property_row("Recarga:", "reload_time",
		weapon_data.get("reload_time", 2.0), 0.5, 5.0, 0.1)
	reload_slider = reload_row.get_node("reload_time_slider")
	basic_section.add_child(reload_row)
	
	properties_panel.add_child(basic_section)
	
	# Propiedades avanzadas (solo para armas ranged)
	if not weapon_data.get("is_melee", false):
		var advanced_section = create_section("↩️ PROPIEDADES AVANZADAS")
		
		# Retroceso horizontal
		var recoil_h_row = create_property_row("Retroceso H:", "recoil_horizontal",
			weapon_data.get("recoil_horizontal", 1.0), 0.0, 5.0, 0.1)
		advanced_section.add_child(recoil_h_row)
		
		# Retroceso vertical
		var recoil_v_row = create_property_row("Retroceso V:", "recoil_vertical",
			weapon_data.get("recoil_vertical", 2.0), 0.0, 5.0, 0.1)
		advanced_section.add_child(recoil_v_row)
		
		properties_panel.add_child(advanced_section)
	
	# Botones de acción
	var action_buttons = HBoxContainer.new()
	action_buttons.add_theme_constant_override("separation", 10)
	action_buttons.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var apply_btn = Button.new()
	apply_btn.text = "💾 Aplicar"
	apply_btn.pressed.connect(_apply_changes)
	action_buttons.add_child(apply_btn)
	
	var reset_btn = Button.new()
	reset_btn.text = "🔄 Restablecer"
	reset_btn.pressed.connect(_reset_changes)
	action_buttons.add_child(reset_btn)
	
	var save_preset_btn = Button.new()
	save_preset_btn.text = "💾 Guardar Preset"
	save_preset_btn.pressed.connect(_save_preset)
	action_buttons.add_child(save_preset_btn)
	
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
	slider.name = property_name + "_slider"
	slider.min_value = min_val
	slider.max_value = max_val
	slider.value = value
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	
	var value_label = Label.new()
	value_label.name = property_name + "_value"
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

func _apply_changes():
	if not player_node or current_weapon_id == -1:
		print("❌ No hay jugador o arma seleccionada")
		return
	
	if not weapon_data_cache.has(current_weapon_id):
		print("❌ No hay datos para arma ID:", current_weapon_id)
		return
	
	# Actualizar ITEM_DATA del jugador
	var updated_data = weapon_data_cache[current_weapon_id].duplicate()
	player_node.ITEM_DATA[current_weapon_id] = updated_data
	
	# Actualizar arma si está equipada
	if not player_node.current_weapon.is_empty():
		if player_node.current_weapon.get("weapon_type", -1) == current_weapon_id:
			player_node.current_weapon = updated_data.duplicate()
			print("✅ Arma equipada actualizada en tiempo real")
	
	print("✅ Cambios aplicados a arma ID:", current_weapon_id)

func _reset_changes():
	if not player_node or current_weapon_id == -1:
		return
	
	if not player_node.has("ITEM_DATA"):
		return
	
	# Recargar datos originales
	weapon_data_cache[current_weapon_id] = player_node.ITEM_DATA[current_weapon_id].duplicate(true)
	
	# Actualizar UI
	show_weapon_properties(current_weapon_id)
	
	print("🔄 Valores restablecidos para arma ID:", current_weapon_id)

func _reload_weapons():
	if player_node:
		load_weapon_data()
		create_ui()
		print("🔄 Datos de armas recargados")

func _save_all_weapons():
	if not player_node:
		return
	
	# Crear exportación
	var export_data = {}
	for weapon_id in weapon_data_cache.keys():
		var weapon_data = weapon_data_cache[weapon_id]
		if weapon_data.get("type") == "weapon":
			export_data[weapon_id] = weapon_data
	
	print("💾 Exportando %d armas..." % export_data.size())
	# Aquí podrías guardar a un archivo JSON

func _save_preset():
	if current_weapon_id == -1 or not weapon_data_cache.has(current_weapon_id):
		return
	
	var weapon_data = weapon_data_cache[current_weapon_id]
	var weapon_name = weapon_data.get("name", "arma_%d" % current_weapon_id)
	
	print("💾 Guardando preset para:", weapon_name)
	# Implementar guardado de preset
