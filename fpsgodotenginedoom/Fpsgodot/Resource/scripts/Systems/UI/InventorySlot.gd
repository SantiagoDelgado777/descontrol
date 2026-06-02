extends TextureButton
#class_name InventorySlot
signal slot_clicked(slot_index: int, slot_type: String, item_data: Dictionary, button: int)
signal slot_dropped(slot_index: int, slot_type: String, item_data: Dictionary)

@export var slot_index: int = 0
@export_enum("inventory", "weapon") var slot_type: String = "inventory"

var item_data: Dictionary = {}
var is_selected: bool = false
var icon_label: Label
var quantity_label: Label
var background: ColorRect
var outline_rect: ReferenceRect

func _ready():
	custom_minimum_size = Vector2(64, 64)
	size = Vector2(64, 64)
	pivot_offset = size / 2
	
	background = ColorRect.new()
	background.color = Color(0.15, 0.15, 0.15, 1)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	
	outline_rect = ReferenceRect.new()
	outline_rect.name = "Outline"
	outline_rect.border_color = Color(1, 1, 1, 1)
	outline_rect.border_width = 2.0
	outline_rect.editor_only = false
	outline_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outline_rect.visible = false
	add_child(outline_rect)
	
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
	
	quantity_label = Label.new()
	quantity_label.name = "QuantityLabel"
	quantity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quantity_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	quantity_label.add_theme_font_size_override("font_size", 14)
	quantity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quantity_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(quantity_label)
	
	move_child(background, 0)
	move_child(outline_rect, 1)
	
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	
	update_appearance()

func set_item_data(new_data: Dictionary):
	if new_data and not new_data.is_empty():
		item_data = new_data.duplicate()
	else:
		item_data = {}
	update_appearance()

func set_selected(selected: bool):
	is_selected = selected
	update_appearance()

func update_appearance():
	if not is_inside_tree(): return
	
	var is_empty = item_data.is_empty() or item_data.get("empty", false)
	
	if is_empty:
		# Slot vacío - usar emoji
		icon_label.text = "⚫"
		icon_label.add_theme_color_override("font_color", Color(0.3, 0.3, 0.3, 1))
		quantity_label.text = ""
		tooltip_text = "Slot vacío"
		background.color = Color(0.15, 0.15, 0.15, 1) if not is_selected else Color(1, 0.9, 0.5, 1)
	else:
		# Slot con item - usar icono emoji
		icon_label.text = item_data.get("icon", "📦")
		icon_label.add_theme_color_override("font_color", Color(1, 1, 0, 1))
		
		# Mostrar cantidad si > 1
		var qty = item_data.get("quantity", 1)
		quantity_label.text = str(qty) if qty > 1 else ""
		
		# Color de fondo según estado
		if is_selected:
			background.color = Color(1, 0.9, 0.5, 1)
		elif slot_type == "weapon":
			background.color = Color(0.3, 0.1, 0.1, 1)
		else:
			background.color = Color(0.25, 0.25, 0.25, 1)
		
		# Tooltip
		tooltip_text = str(item_data.get("name", "Item")) + "\n" + str(item_data.get("description", ""))

func _on_mouse_entered():
	scale = Vector2(1.05, 1.05)
	z_index = 1
	outline_rect.visible = true

func _on_mouse_exited():
	scale = Vector2(1.0, 1.0)
	z_index = 0
	outline_rect.visible = false

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed:
		if item_data.is_empty() or item_data.get("empty", false):
			return
		print("🖱️ Slot clic: ", slot_index, " Botón: ", event.button_index)
		slot_clicked.emit(slot_index, slot_type, item_data, event.button_index)
		accept_event()
