extends TextureButton
class_name InventorySlot

signal slot_clicked(slot_index: int, slot_type: String, item_data: Dictionary, button: int)

@export var slot_index: int = 0
@export_enum("inventory", "weapon") var slot_type: String = "inventory"

var item_data: Dictionary = {}
var is_selected: bool = false
var icon_label: Label
var quantity_label: Label
var background: ColorRect
var outline_rect: ReferenceRect
var effects: SlotEffects

func _ready():
	# Configuración para recibir clics
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	# Configuración de tamaño CONSISTENTE
	custom_minimum_size = Vector2(64, 64)
	size = Vector2(64, 64)
	pivot_offset = size / 2
	
	# 1. Crear fondo visible
	background = ColorRect.new()
	background.color = Color(0.15, 0.15, 0.15, 1)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	
	# 2. Configuración del contorno blanco
	outline_rect = ReferenceRect.new()
	outline_rect.name = "Outline"
	outline_rect.border_color = Color(1, 1, 1, 1)
	outline_rect.border_width = 2.0
	outline_rect.editor_only = false
	outline_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outline_rect.visible = false
	add_child(outline_rect)
	
	# 3. Crear label para el icono
	icon_label = Label.new()
	icon_label.name = "IconLabel"
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_label.add_theme_font_size_override("font_size", 32)
	icon_label.add_theme_color_override("font_color", Color(1, 1, 0, 1))
	icon_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(icon_label)
	
	# 4. Crear label para la cantidad
	quantity_label = Label.new()
	quantity_label.name = "QuantityLabel"
	quantity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quantity_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	quantity_label.add_theme_font_size_override("font_size", 14)
	quantity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quantity_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(quantity_label)
	
	# 5. Crear y configurar el nodo de efectos
	effects = SlotEffects.new()
	effects.name = "SlotEffects"
	add_child(effects)
	effects.setup(self, background, outline_rect, icon_label)
	
	# Asegurar orden de renderizado
	move_child(background, 0)
	move_child(outline_rect, 1)
	
	# Conectar señales de mouse
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	button_up.connect(_on_button_up)
	
	# Inicialmente habilitado
	disabled = false
	
	update_appearance()
	print("✅ InventorySlot listo - Index: ", slot_index, " Tipo: ", slot_type)

func set_item_data(new_data: Dictionary):
	print("📦 [InventorySlot] set_item_data - Index: ", slot_index, " Tipo: ", slot_type)
	print("   new_data: ", new_data)
	
	if new_data and not new_data.is_empty():
		item_data = new_data.duplicate()
		print("   ✅ Item data actualizada: ", item_data.get("name", "?"))
	else:
		item_data = {}
		print("   ⚠️ Item data vacía")
	update_appearance()

func set_selected(selected: bool):
	is_selected = selected
	update_appearance()

func update_appearance():
	if not is_inside_tree(): return
	
	var is_empty = item_data.is_empty() or item_data.get("empty", false)
	
	if is_empty:
		texture_normal = null
		icon_label.text = "⚫"
		icon_label.add_theme_color_override("font_color", Color(0.3, 0.3, 0.3, 1))
		quantity_label.text = ""
		tooltip_text = "Slot vacío"
		background.color = Color(0.15, 0.15, 0.15, 1) if not is_selected else Color(1, 0.9, 0.5, 1)
		disabled = false  # IMPORTANTE: No deshabilitar slots vacíos
	else:
		var texture_path = item_data.get("texture", "")
		if texture_path and ResourceLoader.exists(texture_path):
			texture_normal = load(texture_path)
			icon_label.text = ""
			stretch_mode = STRETCH_KEEP_ASPECT_CENTERED
		else:
			texture_normal = null
			icon_label.text = item_data.get("icon", "📦")
			icon_label.add_theme_color_override("font_color", Color(1, 1, 0, 1))
		
		var qty = item_data.get("quantity", 1)
		quantity_label.text = str(qty) if qty > 1 else ""
		
		# Colores según estado
		if is_selected:
			background.color = Color(1, 0.9, 0.5, 1)  # Amarillo seleccionado
		elif slot_type == "weapon":
			background.color = Color(0.3, 0.1, 0.1, 1)  # Rojo oscuro para armas activas
		else:
			background.color = Color(0.25, 0.25, 0.25, 1)  # Gris para inventario
			
		tooltip_text = str(item_data.get("name", "Item")) + "\n" + str(item_data.get("description", ""))
		disabled = false

func _on_mouse_entered():
	if not disabled and effects:
		effects.play_hover_enter()

func _on_mouse_exited():
	if not disabled and effects:
		effects.play_hover_exit()

func _on_button_up():
	if not disabled and effects:
		effects.play_click_up()

func _gui_input(event):
	if disabled:
		return
		
	if event is InputEventMouseButton and event.pressed:
		if item_data.is_empty() or item_data.get("empty", false):
			return
		
		# Efectos visuales
		if effects:
			effects.play_click_down()
			effects.play_click_press()
		
		# Emitir señal de clic
		slot_clicked.emit(slot_index, slot_type, item_data, event.button_index)
		accept_event()

func play_use_animation():
	if effects:
		effects.play_use_animation()

func play_equip_animation():
	if effects:
		effects.play_equip_animation()

func _get_normal_color() -> Color:
	if is_selected:
		return Color(1, 0.9, 0.5, 1)
	elif slot_type == "weapon":
		return Color(0.3, 0.1, 0.1, 1)
	else:
		return Color(0.25, 0.25, 0.25, 1)
