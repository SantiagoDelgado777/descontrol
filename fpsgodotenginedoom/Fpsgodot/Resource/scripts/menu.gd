extends Control

@onready var main_container = $MarginContainer/Main
@onready var load_container = $MarginContainer/LoadGame
@onready var settings_container = $MarginContainer/Settings
@onready var save_slots_container = $MarginContainer/LoadGame/ScrollContainer/SaveSlots

@onready var start_button = $MarginContainer/Main/StartButton
@onready var load_button = $MarginContainer/Main/LoadButton
@onready var settings_button = $MarginContainer/Main/SettingsButton
@onready var exit_button = $MarginContainer/Main/ExitButton
@onready var back_button_load = $MarginContainer/LoadGame/HBoxContainer/BackButton
@onready var back_button_settings = $MarginContainer/Settings/BackButton
@onready var no_saves_label = $MarginContainer/LoadGame/NoSavesLabel
@onready var music_player = $MusicPlayer
var save_slot_scene = preload("res://Resource/scripts/Systems/SaveSlot.tscn")
var confirmation_scene = preload("res://Resource/scripts/Systems/ConfirmationDialog.tscn")

func _ready():
	show_main_menu()
	connect_buttons()
	refresh_save_slots()
	play_menu_music()

func play_menu_music():
	if music_player and not music_player.playing:
		music_player.play()

func connect_buttons():
	if start_button: start_button.pressed.connect(_on_start_pressed)
	if load_button: load_button.pressed.connect(_on_load_pressed)
	if settings_button: settings_button.pressed.connect(_on_settings_pressed)
	if exit_button: exit_button.pressed.connect(_on_exit_pressed)
	if back_button_load: back_button_load.pressed.connect(_on_back_pressed)
	if back_button_settings: back_button_settings.pressed.connect(_on_back_pressed)

func show_main_menu():
	main_container.visible = true
	load_container.visible = false
	settings_container.visible = false

func show_load_menu():
	main_container.visible = false
	load_container.visible = true
	settings_container.visible = false
	refresh_save_slots()

func show_settings():
	main_container.visible = false
	load_container.visible = false
	settings_container.visible = true

func refresh_save_slots():
	# Limpiar slots existentes
	for child in save_slots_container.get_children():
		child.queue_free()
	
	var any_save_exists = false
	
	# Crear slots del 1 al 3
	for i in range(1, 4):
		# ✅ CORREGIDO: Usar has_saved_game() en lugar de save_exists()
		var has_save = SaveSystem.has_saved_game(i) if SaveSystem else false
		
		if has_save:
			any_save_exists = true
		
		var slot_instance = save_slot_scene.instantiate()
		slot_instance.setup_slot(i, has_save)
		slot_instance.save_slot_selected.connect(_on_save_slot_selected)
		slot_instance.delete_slot_requested.connect(_on_delete_slot_requested)
		
		save_slots_container.add_child(slot_instance)
	
	# Mostrar mensaje si no hay partidas
	if no_saves_label:
		no_saves_label.visible = not any_save_exists

func _on_start_pressed():
	if not GLOBAL or not SaveSystem:
		return
	
	GLOBAL.reset_game_state()
	GLOBAL.current_game_mode = GLOBAL.GameMode.NEW_GAME
	GLOBAL.is_game_over = false
	
	SaveSystem.set_current_slot(0)
	
	# IR AL SELECTOR DE DIFICULTAD
	get_tree().change_scene_to_file("res://Resource/scenes/ui/DifficultySelector.tscn")
#("res://Resource/scenes/maps/city/MAP_CITY.tscn")
func _on_load_pressed():
	show_load_menu()

func _on_save_slot_selected(slot_number: int):
	if not SaveSystem or not GLOBAL:
		return
	
	# ✅ CORREGIDO: Usar has_saved_game() en lugar de save_exists()
	if not SaveSystem.has_saved_game(slot_number):
		var confirmation = confirmation_scene.instantiate()
		confirmation.setup("Slot vacío", "Este slot no tiene partida guardada.", "Aceptar")
		add_child(confirmation)
		return
	
	if SaveSystem.load_game_into_slot(slot_number):
		get_tree().change_scene_to_file(GLOBAL.current_level_path)
	else:
		var confirmation = confirmation_scene.instantiate()
		confirmation.setup("Error", "No se pudo cargar la partida.", "Aceptar")
		add_child(confirmation)

func _on_delete_slot_requested(slot_number: int):
	var confirmation = confirmation_scene.instantiate()
	confirmation.setup(
		"Eliminar partida",
		"¿Estás seguro de que quieres eliminar la partida del slot " + str(slot_number) + "?",
		"Sí, eliminar",
		"No, cancelar"
	)
	confirmation.confirmed.connect(_on_delete_confirmed.bind(slot_number))
	add_child(confirmation)

func _on_delete_confirmed(slot_number: int):
	# ✅ CORREGIDO: Usar delete_save_complete() para eliminar también los cofres
	if SaveSystem:
		SaveSystem.delete_save_complete(slot_number)
	refresh_save_slots()

func _on_settings_pressed():
	show_settings()

func _on_exit_pressed():
	get_tree().quit()

func _on_back_pressed():
	show_main_menu()
