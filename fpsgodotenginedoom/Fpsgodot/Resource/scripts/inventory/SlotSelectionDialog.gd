extends Panel
class_name SlotSelectionDialog

signal slot_selected(slot_index: int)
signal canceled

@onready var weapon_name_label = $VBoxContainer/WeaponNameLabel
@onready var slots_container = $VBoxContainer/SlotsContainer
@onready var cancel_button = $VBoxContainer/CancelButton
@onready var message_label = $VBoxContainer/MessageLabel

var slot_buttons: Array = []
var available_slots: Array = []

func _ready():
	# Configurar el diálogo
	add_to_group("SlotSelectionDialog")
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	
	# Conectar botón de cancelar
	if cancel_button:
		cancel_button.pressed.connect(_on_cancel_pressed)
	
	# Ocultar inicialmente
	hide()

func setup(weapon_name: String, slots: Array):
	weapon_name_label.text = "Selecciona slot para: " + weapon_name
	available_slots = slots
	
	# Limpiar slots anteriores
	for child in slots_container.get_children():
		child.queue_free()
	slot_buttons.clear()
	
	# Crear botones para slots disponibles (0-3)
	for i in range(4):
		var is_available = i in slots
		var button = Button.new()
		button.text = "Slot " + str(i + 1)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(100, 50)
		
		if is_available:
			button.disabled = false
			button.modulate = Color.WHITE
			button.pressed.connect(_on_slot_button_pressed.bind(i))
		else:
			button.disabled = true
			button.modulate = Color(0.5, 0.5, 0.5, 0.5)
			button.text += " (ocupado)"
		
		slots_container.add_child(button)
		slot_buttons.append(button)
	
	# Mostrar mensaje
	if slots.size() == 0:
		message_label.text = "No hay slots disponibles!"
		message_label.show()
	else:
		message_label.hide()
	
	# Centrar el diálogo en la pantalla
	centrar_dialogo()
	
	# Mostrar
	show()

func centrar_dialogo():
	var viewport_size = get_viewport().get_visible_rect().size
	var dialog_size = size
	position = (viewport_size - dialog_size) / 2

func _on_slot_button_pressed(slot_index: int):
	print("🎯 Slot seleccionado: ", slot_index)
	slot_selected.emit(slot_index)
	hide()

func _on_cancel_pressed():
	print("❌ Selección cancelada")
	canceled.emit()
	hide()

func _input(event):
	if not visible:
		return
	
	if event.is_action_pressed("ui_cancel"):
		canceled.emit()
		hide()
		get_viewport().set_input_as_handled()
