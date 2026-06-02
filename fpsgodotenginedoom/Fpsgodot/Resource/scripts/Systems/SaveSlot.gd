extends PanelContainer
#class_name SaveSlot

@onready var slot_label = $MarginContainer/VBoxContainer/SlotInfo/SlotLabel
@onready var time_label = $MarginContainer/VBoxContainer/SlotInfo/TimeLabel
@onready var scene_label = $MarginContainer/VBoxContainer/GameInfo/SceneLabel
@onready var health_label = $MarginContainer/VBoxContainer/GameInfo/HealthLabel
@onready var money_label = $MarginContainer/VBoxContainer/GameInfo/MoneyLabel
@onready var load_button = $MarginContainer/VBoxContainer/HBoxContainer/LoadButton
@onready var delete_button = $MarginContainer/VBoxContainer/HBoxContainer/DeleteButton

var slot_number: int = 1
var has_save: bool = false

signal save_slot_selected(slot: int)
signal delete_slot_requested(slot: int)

func setup_slot(slot: int, exists: bool):
	slot_number = slot
	has_save = exists
	
	# Configurar label del slot
	if slot_label:
		slot_label.text = "SLOT " + str(slot)
	
	if exists:
		# Habilitar botones
		if load_button:
			load_button.disabled = false
		if delete_button:
			delete_button.disabled = false
		
		# Obtener metadatos del slot
		var metadata = {}
		if SaveSystem and SaveSystem.has_method("get_slot_metadata"):
			metadata = SaveSystem.get_slot_metadata(slot)
		
		# Formatear fecha/hora
		if time_label and metadata.has("timestamp") and metadata.timestamp > 0:
			var datetime = Time.get_datetime_dict_from_unix_time(metadata.timestamp)
			time_label.text = "%02d/%02d/%d %02d:%02d" % [
				datetime.day, datetime.month, datetime.year,
				datetime.hour, datetime.minute
			]
		elif time_label:
			time_label.text = "--/--/---- --:--"
		
		# Escena/Nivel
		if scene_label:
			if metadata.has("level") and metadata.level != "":
				scene_label.text = metadata.level
			else:
				scene_label.text = "Nivel Desconocido"
		
		# Salud
		if health_label:
			if metadata.has("health"):
				health_label.text = "❤️ " + str(metadata.health) + "%"
			else:
				health_label.text = "❤️ --"
		
		# Dinero
		if money_label:
			if metadata.has("money"):
				money_label.text = "💰 $" + str(metadata.money)
			else:
				money_label.text = "💰 $0"
	else:
		# Slot vacío
		if load_button:
			load_button.disabled = true
		if delete_button:
			delete_button.disabled = true
		if time_label:
			time_label.text = "Vacío"
		if scene_label:
			scene_label.text = "Sin partida"
		if health_label:
			health_label.text = "❤️ --"
		if money_label:
			money_label.text = "💰 $0"
	
	# Conectar señales (evitar duplicados)
	if load_button and not load_button.pressed.is_connected(_on_load_pressed):
		load_button.pressed.connect(_on_load_pressed)
	
	if delete_button and not delete_button.pressed.is_connected(_on_delete_pressed):
		delete_button.pressed.connect(_on_delete_pressed)

func _on_load_pressed():
	save_slot_selected.emit(slot_number)

func _on_delete_pressed():
	delete_slot_requested.emit(slot_number)
