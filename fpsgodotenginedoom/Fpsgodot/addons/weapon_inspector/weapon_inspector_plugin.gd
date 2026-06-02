# res://addons/weapon_inspector/weapon_inspector_plugin.gd
@tool
extends EditorInspectorPlugin

const PLAYER_SCRIPT_PATH = "res://Resource/scenes/play.gd"

var current_player = null
var weapon_editor_instance = null
var current_weapon_id: int = -1

# Referencias a los controles
var damage_slider: HSlider = null
var fire_rate_slider: HSlider = null
var ammo_slider: HSlider = null

func _can_handle(object):
	return object.get_script() and object.get_script().resource_path == PLAYER_SCRIPT_PATH

func _parse_begin(object):
	current_player = object
	
	# Limpiar referencias anteriores
	damage_slider = null
	fire_rate_slider = null
	ammo_slider = null
	
	add_custom_control(create_weapon_section())

func create_weapon_section() -> Control:
	var container = VBoxContainer.new()
	container.add_theme_constant_override("separation", 5)
	
	# Encabezado
	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	
	var icon = Label.new()
	icon.text = "🔫"
	header.add_child(icon)
	
	var title = Label.new()
	title.text = "EDITOR DE ARMAS"
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2))
	header.add_child(title)
	
	container.add_child(header)
	container.add_child(HSeparator.new())
	
	# Selector de arma
	var selector_container = HBoxContainer.new()
	selector_container.add_theme_constant_override("separation", 10)
	
	var selector_label = Label.new()
	selector_label.text = "Seleccionar arma:"
	selector_label.custom_minimum_size.x = 120
	selector_container.add_child(selector_label)
	
	var weapon_dropdown = OptionButton.new()
	weapon_dropdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapon_dropdown.item_selected.connect(_on_weapon_selected)
	
	# Agregar armas disponibles
	weapon_dropdown.add_item("Pistola (ID: 3)", 3)
	weapon_dropdown.add_item("Escopeta (ID: 4)", 4)
	weapon_dropdown.add_item("Subfusil (ID: 5)", 5)
	weapon_dropdown.add_item("Puños (ID: 6)", 6)
	weapon_dropdown.add_item("Rifle (ID: 7)", 7)
	
	selector_container.add_child(weapon_dropdown)
	container.add_child(selector_container)
	
	return container

func _on_weapon_selected(index: int):
	# Obtener ID del arma (usamos el ID directamente del ítem)
	var selected_id = index + 3  # Los IDs empiezan en 3
	print("Seleccionada arma ID:", selected_id)
	current_weapon_id = selected_id
	
	# Mostrar propiedades básicas
	_show_basic_properties(selected_id)

func _show_basic_properties(weapon_id: int):
	if not current_player or not current_player.has("ITEM_DATA"):
		return
	
	var item_data = current_player.ITEM_DATA
	if not item_data.has(weapon_id):
		print("❌ No hay datos para arma ID:", weapon_id)
		return
	
	var weapon_data = item_data[weapon_id]
	
	# Crear panel de propiedades
	var properties_panel = VBoxContainer.new()
	properties_panel.add_theme_constant_override("separation", 5)
	
	# Etiqueta del arma
	var weapon_label = Label.new()
	weapon_label.text = "Propiedades de: " + weapon_data.get("name", "Arma %d" % weapon_id)
	weapon_label.add_theme_font_size_override("font_size", 12)
	properties_panel.add_child(weapon_label)
	
	# Daño
	var damage_control = create_property_slider("Daño:", "damage", 
		weapon_data.get("damage", 10), 1, 100)
	damage_slider = damage_control.get_node("damage_slider")
	properties_panel.add_child(damage_control)
	
	# Cadencia
	var fire_rate_control = create_property_slider("Cadencia:", "fire_rate",
		weapon_data.get("fire_rate", 0.3), 0.05, 2.0, 0.05)
	fire_rate_slider = fire_rate_control.get_node("fire_rate_slider")
	properties_panel.add_child(fire_rate_control)
	
	# Munición
	var ammo_control = create_property_slider("Munición:", "max_ammo",
		weapon_data.get("max_ammo", 12), 1, 100)
	ammo_slider = ammo_control.get_node("max_ammo_slider")
	properties_panel.add_child(ammo_control)
	
	# Botón de aplicar
	var apply_btn = Button.new()
	apply_btn.text = "💾 Aplicar Cambios"
	apply_btn.pressed.connect(_apply_changes)
	properties_panel.add_child(apply_btn)
	
	# Botón de restablecer
	var reset_btn = Button.new()
	reset_btn.text = "🔄 Restablecer"
	reset_btn.pressed.connect(_reset_changes)
	properties_panel.add_child(reset_btn)
	
	# Agregar al inspector
	add_custom_control(properties_panel)

func create_property_slider(label_text: String, property_name: String, 
						  value: float, min_val: float, max_val: float, 
						  step: float = 1.0) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 80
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
	
	# Conectar señal para actualizar etiqueta
	slider.value_changed.connect(func(v):
		value_label.text = str(snapped(v, step))
	)
	
	return row

func _apply_changes():
	if not current_player or current_weapon_id == -1:
		print("❌ No hay jugador o arma seleccionada")
		return
	
	if not current_player.has("ITEM_DATA"):
		print("❌ Jugador no tiene ITEM_DATA")
		return
	
	# Obtener valores actuales de los sliders
	var new_damage = int(damage_slider.value) if damage_slider else 10
	var new_fire_rate = fire_rate_slider.value if fire_rate_slider else 0.3
	var new_ammo = int(ammo_slider.value) if ammo_slider else 12
	
	# Actualizar datos del arma
	var weapon_data = current_player.ITEM_DATA[current_weapon_id]
	weapon_data["damage"] = new_damage
	weapon_data["fire_rate"] = new_fire_rate
	weapon_data["max_ammo"] = new_ammo
	
	print("✅ Arma ID %d actualizada:" % current_weapon_id)
	print("   - Daño: %d" % new_damage)
	print("   - Cadencia: %.2f" % new_fire_rate)
	print("   - Munición: %d" % new_ammo)
	
	# Actualizar arma si está equipada
	if not current_player.current_weapon.is_empty():
		if current_player.current_weapon.get("weapon_type", -1) == current_weapon_id:
			current_player.current_weapon = weapon_data.duplicate()
			print("   - Arma equipada actualizada en tiempo real")
	
	# Notificar cambios
	notify_property_list_changed()

func _reset_changes():
	if not current_player or current_weapon_id == -1:
		return
	
	if not current_player.has("ITEM_DATA"):
		return
	
	# Obtener datos originales
	var original_data = current_player.ITEM_DATA[current_weapon_id]
	
	# Restaurar valores en sliders
	if damage_slider:
		damage_slider.value = original_data.get("damage", 10)
	
	if fire_rate_slider:
		fire_rate_slider.value = original_data.get("fire_rate", 0.3)
	
	if ammo_slider:
		ammo_slider.value = original_data.get("max_ammo", 12)
	
	print("🔄 Valores restablecidos para arma ID %d" % current_weapon_id)

# Versión mejorada con más propiedades
func create_extended_weapon_section() -> Control:
	var container = VBoxContainer.new()
	container.add_theme_constant_override("separation", 5)
	
	# Encabezado mejorado
	var header = PanelContainer.new()
	header.add_theme_stylebox_override("panel", create_panel_stylebox(Color(0.1, 0.1, 0.15)))
	
	var header_content = HBoxContainer.new()
	header_content.add_theme_constant_override("separation", 10)
	
	var icon = Label.new()
	icon.text = "🔫"
	icon.add_theme_font_size_override("font_size", 16)
	header_content.add_child(icon)
	
	var title = Label.new()
	title.text = "SISTEMA DE ARMAS"
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.2, 0.8, 0.8))
	header_content.add_child(title)
	
	header.add_child(header_content)
	container.add_child(header)
	
	# Quick actions
	var quick_actions = HBoxContainer.new()
	quick_actions.add_theme_constant_override("separation", 5)
	
	var weapons_btn = Button.new()
	weapons_btn.text = "📋 Lista de Armas"
	weapons_btn.tooltip_text = "Ver todas las armas disponibles"
	weapons_btn.custom_minimum_size.x = 120
	weapons_btn.pressed.connect(_show_weapons_list)
	quick_actions.add_child(weapons_btn)
	
	var edit_btn = Button.new()
	edit_btn.text = "✏️ Editor Avanzado"
	edit_btn.tooltip_text = "Editor completo con todas las propiedades"
	edit_btn.custom_minimum_size.x = 120
	edit_btn.pressed.connect(_open_advanced_editor)
	quick_actions.add_child(edit_btn)
	
	container.add_child(quick_actions)
	
	# Estado actual del arma equipada
	var current_weapon_section = create_current_weapon_section()
	container.add_child(current_weapon_section)
	
	return container

func create_panel_stylebox(color: Color) -> StyleBoxFlat:
	var stylebox = StyleBoxFlat.new()
	stylebox.bg_color = color
	stylebox.border_color = Color(0.3, 0.3, 0.4)
	stylebox.border_width_bottom = 1
	stylebox.border_width_top = 1
	stylebox.border_width_left = 1
	stylebox.border_width_right = 1
	stylebox.content_margin_left = 10
	stylebox.content_margin_right = 10
	stylebox.content_margin_top = 5
	stylebox.content_margin_bottom = 5
	return stylebox

func create_current_weapon_section() -> Control:
	var section = VBoxContainer.new()
	section.add_theme_constant_override("separation", 5)
	
	var title = Label.new()
	title.text = "ARMA ACTUAL"
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(0.8, 0.8, 0.2))
	section.add_child(title)
	
	if current_player and not current_player.current_weapon.is_empty():
		var weapon_data = current_player.current_weapon
		
		var info_grid = GridContainer.new()
		info_grid.columns = 2
		info_grid.add_theme_constant_override("h_separation", 10)
		info_grid.add_theme_constant_override("v_separation", 2)
		
		var info_items = [
			["Nombre:", weapon_data.get("name", "Desconocido")],
			["Daño:", str(weapon_data.get("damage", 0))],
			["Cadencia:", "%.2fs" % weapon_data.get("fire_rate", 0.0)],
			["Munición:", "%d/%d" % [
				weapon_data.get("current_ammo", 0),
				weapon_data.get("max_ammo", 0)
			]]
		]
		
		for item in info_items:
			var label = Label.new()
			label.text = item[0]
			label.custom_minimum_size.x = 70
			info_grid.add_child(label)
			
			var value = Label.new()
			value.text = item[1]
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			info_grid.add_child(value)
		
		section.add_child(info_grid)
	else:
		var no_weapon = Label.new()
		no_weapon.text = "Ninguna arma equipada"
		no_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		section.add_child(no_weapon)
	
	return section

func _show_weapons_list():
	print("Mostrando lista de armas...")
	
	# Crear diálogo con lista de armas
	var dialog = AcceptDialog.new()
	dialog.title = "📋 ARMAS DISPONIBLES"
	dialog.min_size = Vector2(400, 300)
	
	var container = VBoxContainer.new()
	container.add_theme_constant_override("separation", 10)
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var weapons_list = VBoxContainer.new()
	
	if current_player and current_player.has("ITEM_DATA"):
		var item_data = current_player.ITEM_DATA
		
		for weapon_id in item_data.keys():
			var weapon_data = item_data[weapon_id]
			if weapon_data.get("type") == "weapon":
				var weapon_item = create_weapon_list_item(weapon_id, weapon_data)
				weapons_list.add_child(weapon_item)
	
	scroll.add_child(weapons_list)
	container.add_child(scroll)
	
	var close_btn = Button.new()
	close_btn.text = "Cerrar"
	close_btn.pressed.connect(dialog.queue_free)
	container.add_child(close_btn)
	
	dialog.add_child(container)
	
	# Mostrar diálogo
	if Engine.is_editor_hint():
		var editor_interface = EditorPlugin.new().get_editor_interface()
		editor_interface.get_base_control().add_child(dialog)
		dialog.popup_centered()

func create_weapon_list_item(weapon_id: int, weapon_data: Dictionary) -> HBoxContainer:
	var item = HBoxContainer.new()
	item.add_theme_constant_override("separation", 10)
	
	var id_label = Label.new()
	id_label.text = "ID: %d" % weapon_id
	id_label.custom_minimum_size.x = 40
	item.add_child(id_label)
	
	var name_label = Label.new()
	name_label.text = weapon_data.get("name", "Sin nombre")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.add_child(name_label)
	
	var damage_label = Label.new()
	damage_label.text = "Daño: %d" % weapon_data.get("damage", 0)
	damage_label.custom_minimum_size.x = 60
	item.add_child(damage_label)
	
	var select_btn = Button.new()
	select_btn.text = "Seleccionar"
	select_btn.custom_minimum_size.x = 80
	select_btn.pressed.connect(_on_weapon_selected.bind(weapon_id - 3))  # Ajustar índice
	item.add_child(select_btn)
	
	return item

func _open_advanced_editor():
	print("Abriendo editor avanzado de armas...")
	
	# Cargar y crear el editor avanzado
	var advanced_editor_path = "res://addons/weapon_inspector/weapon_advanced_editor.gd"
	if ResourceLoader.exists(advanced_editor_path):
		var script = load(advanced_editor_path)
		if script:
			var editor = script.new()
			if editor.has_method("setup") and current_player:
				editor.setup(current_player)
				
				# Crear ventana para el editor
				var dialog = AcceptDialog.new()
				dialog.title = "🔫 EDITOR AVANZADO DE ARMAS"
				dialog.min_size = Vector2(800, 600)
				
				# Agregar editor como hijo del diálogo
				editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
				dialog.add_child(editor)
				
				# Mostrar diálogo
				if Engine.is_editor_hint():
					var editor_interface = EditorPlugin.new().get_editor_interface()
					editor_interface.get_base_control().add_child(dialog)
					dialog.popup_centered_ratio(0.8)
