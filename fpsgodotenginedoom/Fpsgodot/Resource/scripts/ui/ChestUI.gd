extends CanvasLayer
class_name ChestUI

# Señales
signal chest_closed
signal item_deposited(item_slot: int, item_data: Dictionary)
signal item_withdrawn(chest_slot: int, item_data: Dictionary)

# Referencias UI
@onready var chest_panel: Panel = $ChestPanel
@onready var chest_title: Label = $ChestPanel/MarginContainer/VBoxContainer/ChestTitle
@onready var player_title: Label = $ChestPanel/MarginContainer/VBoxContainer/HBoxContainer/PlayerPanel/VBoxContainer/PlayerTitle
@onready var chest_panel_title: Label = $ChestPanel/MarginContainer/VBoxContainer/HBoxContainer/ChestPanel/VBoxContainer/ChestTitle
@onready var player_slots_grid: GridContainer = $ChestPanel/MarginContainer/VBoxContainer/HBoxContainer/PlayerPanel/VBoxContainer/ScrollContainer/PlayerSlotsGrid
@onready var chest_slots_grid: GridContainer = $ChestPanel/MarginContainer/VBoxContainer/HBoxContainer/ChestPanel/VBoxContainer/ScrollContainer/ChestSlotsGrid
@onready var player_info: Label = $ChestPanel/MarginContainer/VBoxContainer/HBoxContainer/PlayerPanel/VBoxContainer/PlayerInfo
@onready var chest_info: Label = $ChestPanel/MarginContainer/VBoxContainer/HBoxContainer/ChestPanel/VBoxContainer/ChestInfo
@onready var instructions: Label = $ChestPanel/MarginContainer/VBoxContainer/HBoxContainer2/Instructions
@onready var close_button: Button = $ChestPanel/MarginContainer/VBoxContainer/HBoxContainer2/CloseButton

# Datos
var chest_inventory: Array = []
var player_inventory: Array = []
var chest_id: String = ""
var player_node: Node = null
var ITEM_DATA: Dictionary = {}

const EMPTY_SLOT = {
	"name": "Vacío", 
	"description": "Slot vacío", 
	"icon": "⚫", 
	"type": "empty", 
	"value": 0, 
	"damage": 0, 
	"empty": true
}

func _ready():
	# Añadir al grupo para fácil acceso
	add_to_group("ChestUI")
	
	# Centrar el panel en la pantalla
	await center_panel_simple()
	
	# Verificar que todas las referencias se cargaron correctamente
	verify_references()
	
	# Conectar botones
	if close_button:
		if not close_button.pressed.is_connected(_on_close_button_pressed):
			close_button.pressed.connect(_on_close_button_pressed)
	
	print("✅ ChestUI inicializado y centrado")

func center_panel_simple():
	# Esperar un frame para que todo esté listo
	await get_tree().process_frame
	
	var viewport_size = get_viewport().get_visible_rect().size
	
	if chest_panel:
		# Tamaño deseado del panel
		var panel_size = Vector2(900, 650)
		
		# Calcular posición centrada
		var centered_position = (viewport_size - panel_size) / 2
		
		# Aplicar posición y tamaño
		chest_panel.position = centered_position
		chest_panel.size = panel_size
		chest_panel.custom_minimum_size = panel_size
		
		# Añadir estilo visual mejorado
		chest_panel.add_theme_stylebox_override("panel", create_panel_style())
		
		print("🎯 Panel centrado en: ", centered_position, " - Tamaño: ", panel_size)

func create_panel_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.1, 0.95)
	style.border_color = Color(0.3, 0.6, 0.9)
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.corner_radius_top_left = 15
	style.corner_radius_top_right = 15
	style.corner_radius_bottom_right = 15
	style.corner_radius_bottom_left = 15
	style.shadow_color = Color(0, 0, 0, 0.7)
	style.shadow_size = 15
	style.shadow_offset = Vector2(5, 5)
	return style

func verify_references():
	print("🔍 Verificando referencias de ChestUI...")
	
	var references = {
		"chest_panel": chest_panel,
		"chest_title": chest_title,
		"player_title": player_title,
		"chest_panel_title": chest_panel_title,
		"player_slots_grid": player_slots_grid,
		"chest_slots_grid": chest_slots_grid,
		"player_info": player_info,
		"chest_info": chest_info,
		"instructions": instructions,
		"close_button": close_button
	}
	
	for ref_name in references:
		if references[ref_name] == null:
			print("❌ Referencia nula: ", ref_name)
		else:
			print("✅ Referencia OK: ", ref_name)

func _input(event):
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("inventory"):
		_on_close_button_pressed()
		get_viewport().set_input_as_handled()

func load_chest_inventory(inventory_data: Array, chest_identifier: String, player_reference: Node):
	print("📦 Cargando inventario del cofre...")
	
	# FORZAR ACTUALIZACIÓN de datos antes de cargar
	if player_reference and player_reference.has_method("get_player_inventory"):
		var current_player_data = player_reference.get_player_inventory().duplicate()
		player_inventory = current_player_data
		print("   Inventario ACTUAL del jugador cargado: %d items" % get_item_count(player_inventory))
	else:
		player_inventory = inventory_data.duplicate()
	
	chest_inventory = inventory_data.duplicate()
	chest_id = chest_identifier
	player_node = player_reference
	
	print("   Chest ID: %s" % chest_id)
	print("   Items en cofre ACTUALES: %d" % get_item_count(chest_inventory))
	
	# Obtener datos del player ACTUALES
	if player_node:
		if player_node.has_method("get_item_data"):
			ITEM_DATA = player_node.get_item_data()
			print("   ITEM_DATA cargado: %d items" % ITEM_DATA.size())
		else:
			print("❌ Player no tiene método get_item_data")
			ITEM_DATA = {}
		
		# Obtener inventario ACTUAL del jugador
		if player_node.has_method("get_player_inventory"):
			var current_inv = player_node.get_player_inventory()
			player_inventory = current_inv.duplicate()
			print("   Inventario ACTUAL del jugador: %d items" % get_item_count(player_inventory))
		else:
			print("❌ Player no tiene método get_player_inventory")
	else:
		print("❌ Referencia al jugador no disponible")
		ITEM_DATA = {}
		player_inventory = []
		for i in range(16):
			player_inventory.append(-1)
	
	# Conectar botones
	if close_button:
		if not close_button.pressed.is_connected(_on_close_button_pressed):
			close_button.pressed.connect(_on_close_button_pressed)
		print("✅ Botón cerrar conectado")
	else:
		print("❌ close_button no disponible")
	
	# Actualizar títulos e información
	update_titles()
	update_slots()
	
	# Configurar instrucciones
	if instructions:
		instructions.text = "Haz clic en un item para transferirlo entre inventarios"
		instructions.add_theme_color_override("font_color", Color.LIGHT_BLUE)
	else:
		print("❌ instructions label no disponible")
	
	# Mostrar datos para debug
	debug_show_data()
	
	print("📦 ChestUI completamente cargado:")
	print("   - Items en cofre: %d/%d" % [get_item_count(chest_inventory), chest_inventory.size()])
	print("   - Items del jugador: %d/%d" % [get_item_count(player_inventory), player_inventory.size()])
	print("   - ITEM_DATA disponible: %d items" % ITEM_DATA.size())

func update_titles():
	# Título principal
	if chest_title:
		chest_title.text = "Cofre de Almacenamiento - %s" % chest_id
	
	# Información de items
	var player_item_count = get_item_count(player_inventory)
	var chest_item_count = get_item_count(chest_inventory)
	
	if player_info:
		player_info.text = "Tus Items: %d/%d" % [player_item_count, player_inventory.size()]
	if chest_info:
		chest_info.text = "Cofre: %d/%d" % [chest_item_count, chest_inventory.size()]

func update_slots():
	print("🔄 Actualizando slots...")
	
	# Limpiar grids
	if player_slots_grid:
		for child in player_slots_grid.get_children():
			child.queue_free()
	else:
		print("❌ player_slots_grid no disponible")
	
	if chest_slots_grid:
		for child in chest_slots_grid.get_children():
			child.queue_free()
	else:
		print("❌ chest_slots_grid no disponible")
	
	# Crear slots del jugador
	if player_slots_grid:
		print("🎯 Creando %d slots del jugador" % player_inventory.size())
		for i in range(player_inventory.size()):
			var slot = create_slot(i, "player")
			if slot:
				player_slots_grid.add_child(slot)
	else:
		print("❌ No se pueden crear slots del jugador - grid no disponible")
	
	# Crear slots del cofre
	if chest_slots_grid:
		print("🎯 Creando %d slots del cofre" % chest_inventory.size())
		for i in range(chest_inventory.size()):
			var slot = create_slot(i, "chest")
			if slot:
				chest_slots_grid.add_child(slot)
	else:
		print("❌ No se pueden crear slots del cofre - grid no disponible")

func create_slot(slot_index: int, slot_type: String) -> Control:
	var slot = TextureRect.new()
	slot.custom_minimum_size = Vector2(80, 80)
	slot.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	slot.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	
	# Configurar según el tipo de slot
	var item_data = get_slot_data(slot_index, slot_type)
	setup_slot_appearance(slot, item_data, slot_type)
	
	# Tooltip
	if not item_data.get("empty", true):
		slot.tooltip_text = "%s\n%s" % [item_data.get("name", ""), item_data.get("description", "")]
	
	# Señal para click
	slot.gui_input.connect(_on_slot_gui_input.bind(slot_index, slot_type))
	
	return slot

func setup_slot_appearance(slot: TextureRect, item_data: Dictionary, slot_type: String):
	# Limpiar hijos anteriores
	for child in slot.get_children():
		child.queue_free()
	
	if item_data.get("empty", true) or item_data.get("name") == "Vacío":
		# Slot vacío
		slot.modulate = Color(0.3, 0.3, 0.3, 0.5)
		slot.texture = null
		
		# Agregar label de "Vacío"
		var empty_label = Label.new()
		empty_label.text = "Vacío"
		empty_label.add_theme_color_override("font_color", Color.GRAY)
		empty_label.add_theme_font_size_override("font_size", 10)
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_label.size = Vector2(80, 80)
		slot.add_child(empty_label)
	else:
		# Slot con item
		slot.modulate = Color.WHITE
		
		# Cargar textura del item
		var texture_path = item_data.get("texture", "")
		if texture_path and ResourceLoader.exists(texture_path):
			slot.texture = load(texture_path)
		else:
			# Fallback: color según tipo
			match item_data.get("type"):
				"weapon":
					slot.modulate = Color.RED
				"consumable":
					slot.modulate = Color.GREEN
				"weapon_upgrade":
					slot.modulate = Color.BLUE
				_:
					slot.modulate = Color.YELLOW
		
		# Agregar label con el nombre
		var name_label = Label.new()
		name_label.text = item_data.get("name", "Item")
		name_label.add_theme_color_override("font_color", Color.WHITE)
		name_label.add_theme_font_size_override("font_size", 10)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		name_label.offset_bottom = -5
		name_label.size = Vector2(80, 20)
		slot.add_child(name_label)
		
		# Agregar icono si no hay textura
		if not texture_path or not ResourceLoader.exists(texture_path):
			var icon_label = Label.new()
			icon_label.text = item_data.get("icon", "?")
			icon_label.add_theme_font_size_override("font_size", 20)
			icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			icon_label.size = Vector2(80, 80)
			slot.add_child(icon_label)

func _on_slot_gui_input(event: InputEvent, slot_index: int, slot_type: String):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			print("🎯 Click en slot %s:%d" % [slot_type, slot_index])
			
			# ACTUALIZAR DATOS ANTES de procesar
			refresh_inventory_data()
			debug_show_data()
			
			var item_data = get_slot_data(slot_index, slot_type)
			
			var is_empty = item_data.get("empty", true) or item_data.get("name") == "Vacío"
			if is_empty:
				print("📭 Slot vacío - ignorando click")
				return
			
			print("🔄 Intentando transferir: %s" % item_data.get("name"))
			
			# Transferir item
			match slot_type:
				"player":
					# Depositar en cofre
					if has_empty_chest_slot():
						print("📥 Depositando item del jugador al cofre")
						item_deposited.emit(slot_index, item_data)
					else:
						print("❌ Cofre lleno")
						show_message("¡Cofre lleno!")
						
				"chest":
					# Retirar del cofre
					if player_node and player_node.has_method("has_inventory_space"):
						if player_node.has_inventory_space():
							print("📤 Retirando item del cofre al jugador")
							item_withdrawn.emit(slot_index, item_data)
						else:
							print("❌ Inventario del jugador lleno")
							show_message("¡Inventario lleno!")
					else:
						print("❌ Jugador no disponible")

func refresh_inventory_data():
	print("🔄 Actualizando datos locales...")
	
	# Obtener datos ACTUALES del jugador
	if player_node and player_node.has_method("get_player_inventory"):
		var current_player_data = player_node.get_player_inventory()
		player_inventory = current_player_data.duplicate()
		print("   Jugador: %d items" % get_item_count(player_inventory))
	else:
		print("❌ No se pudieron obtener datos del jugador")
	
	# Los datos del cofre se actualizan a través de señales
	print("   Cofre: %d items" % get_item_count(chest_inventory))

func get_slot_data(slot_index: int, slot_type: String) -> Dictionary:
	var item_type = -1
	
	match slot_type:
		"chest":
			if slot_index < chest_inventory.size():
				item_type = chest_inventory[slot_index]
				# Convertir float a int si es necesario
				if item_type is float:
					item_type = int(item_type)
		"player":
			if slot_index < player_inventory.size():
				item_type = player_inventory[slot_index]
				# Convertir float a int si es necesario
				if item_type is float:
					item_type = int(item_type)
	
	# VERIFICACIÓN MÁS ROBUSTA - CORREGIDA
	if item_type != -1:
		if item_type in ITEM_DATA:
			var item_data = ITEM_DATA[item_type].duplicate()
			# Asegurar que no se marque como empty
			item_data["empty"] = false
			print("✅ Item encontrado: %s (tipo: %d, slot: %s:%d)" % [item_data.get("name"), item_type, slot_type, slot_index])
			return item_data
		else:
			print("❌ Item type no encontrado en ITEM_DATA: %d (slot: %s:%d)" % [item_type, slot_type, slot_index])
	
	print("📭 Slot vacío: %s:%d (tipo: %d)" % [slot_type, slot_index, item_type])
	return EMPTY_SLOT

func has_empty_chest_slot() -> bool:
	for i in range(chest_inventory.size()):
		if chest_inventory[i] == -1:
			return true
	return false

func get_item_count(inventory: Array) -> int:
	var count = 0
	for item in inventory:
		if item != -1:
			count += 1
	return count

func update_ui():
	print("🔄 Actualizando UI completa...")
	update_titles()
	update_slots()

func _on_close_button_pressed():
	print("🎯 Botón cerrar presionado")
	chest_closed.emit()
	queue_free()

func show_message(text: String):
	print("💬 Mensaje: %s" % text)
	
	# Mensaje temporal
	var message = Label.new()
	message.text = text
	message.add_theme_color_override("font_color", Color.YELLOW)
	message.add_theme_font_size_override("font_size", 14)
	
	# Centrar el mensaje en el panel
	if chest_panel:
		var panel_center = chest_panel.size / 2
		message.position = Vector2(panel_center.x - 100, 50)
	
	message.z_index = 100
	add_child(message)
	
	# Timer para eliminar mensaje
	var timer = Timer.new()
	timer.wait_time = 2.0
	timer.one_shot = true
	timer.timeout.connect(func(): 
		if is_instance_valid(message):
			message.queue_free()
		if is_instance_valid(timer):
			timer.queue_free()
	)
	add_child(timer)
	timer.start()

# Función para obtener información de debug
func get_ui_info() -> Dictionary:
	return {
		"player_slots": player_slots_grid.get_child_count() if player_slots_grid else 0,
		"chest_slots": chest_slots_grid.get_child_count() if chest_slots_grid else 0,
		"player_items": get_item_count(player_inventory),
		"chest_items": get_item_count(chest_inventory),
		"chest_id": chest_id,
		"close_button_exists": close_button != null
	}

# FUNCIÓN CORREGIDA: Actualizar ambos lados
func update_ui_data(new_chest_data: Array, new_player_data: Array = []):
	print("🔄 ChestUI: Actualizando datos de ambos inventarios")
	
	# Actualizar datos del cofre
	chest_inventory = new_chest_data.duplicate()
	
	# Actualizar datos del jugador si se proporcionan
	if not new_player_data.is_empty():
		player_inventory = new_player_data.duplicate()
	else:
		# Si no se proporcionan, obtener del jugador
		update_player_data()
	
	update_ui()
	print("✅ ChestUI actualizado - Cofre: %d items, Jugador: %d items" % [get_item_count(chest_inventory), get_item_count(player_inventory)])

# Función para actualizar datos del jugador
func update_player_data():
	if player_node and player_node.has_method("get_player_inventory"):
		player_inventory = player_node.get_player_inventory().duplicate()
		print("🔄 ChestUI: Datos del jugador actualizados")

func debug_show_data():
	"""Muestra datos actuales para debug"""
	print("=== DEBUG CHESTUI DATA ===")
	print("Chest Inventory (%d): %s" % [chest_inventory.size(), chest_inventory])
	print("Player Inventory (%d): %s" % [player_inventory.size(), player_inventory])
	
	var chest_count = get_item_count(chest_inventory)
	var player_count = get_item_count(player_inventory)
	print("Items - Cofre: %d, Jugador: %d" % [chest_count, player_count])
	print("==========================")

# Función de refresh forzado
func refresh_ui_data():
	"""Refresca la UI con datos actuales del jugador y cofre"""
	print("🔄 Refrescando UI con datos actuales...")
	
	# Obtener datos ACTUALES del jugador
	if player_node and player_node.has_method("get_player_inventory"):
		var current_player_data = player_node.get_player_inventory().duplicate()
		player_inventory = current_player_data
		print("   Jugador actual: %d items" % get_item_count(player_inventory))
	
	# Obtener datos ACTUALES del cofre (a través del padre)
	var chest = get_parent()
	if chest and chest.has_method("get_chest_info"):
		var chest_info = chest.get_chest_info()
		chest_inventory = chest_info.get("inventory_data", []).duplicate()
		print("   Cofre actual: %d items" % get_item_count(chest_inventory))
	
	update_ui()
