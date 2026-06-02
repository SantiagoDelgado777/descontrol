extends Node

signal game_paused()
signal game_resumed()
signal pause_menu_shown()
signal pause_menu_hidden()

var is_paused: bool = false
var can_pause: bool = true
var pause_menu_instance: CanvasLayer = null
var is_blocked: bool = false
var pause_menu_scene: PackedScene

func _ready():
	pause_menu_scene = preload("res://Resource/scenes/ui/pause_menu.tscn")

func _unhandled_input(event):
	if is_blocked:
		return
	
	if event.is_action_pressed("pause_menu") and can_pause:
		if is_paused:
			resume_game()
		else:
			if not is_any_menu_open():
				pause_game()
		get_viewport().set_input_as_handled()

func set_blocked(blocked: bool):
	is_blocked = blocked
	
	if blocked and is_paused:
		resume_game()

func toggle_pause():
	if is_paused:
		resume_game()
	else:
		pause_game()

func pause_game():
	if is_paused or not can_pause:
		return
	
	is_paused = true
	get_tree().paused = true
	
	if not pause_menu_instance and pause_menu_scene:
		instantiate_pause_menu()
	
	if pause_menu_instance:
		if pause_menu_instance.has_method("show_menu"):
			pause_menu_instance.show_menu()
		else:
			pause_menu_instance.show()
		pause_menu_shown.emit()
	
	GLOBAL.set_mouse_for_ui()
	game_paused.emit()

func resume_game():
	if not is_paused:
		return
	
	is_paused = false
	get_tree().paused = false
	
	if pause_menu_instance and is_instance_valid(pause_menu_instance):
		if pause_menu_instance.has_method("hide_menu"):
			pause_menu_instance.hide_menu()
		else:
			pause_menu_instance.hide()
		pause_menu_hidden.emit()
	
	GLOBAL.set_mouse_for_gameplay()
	game_resumed.emit()

func instantiate_pause_menu():
	if pause_menu_scene:
		pause_menu_instance = pause_menu_scene.instantiate() as CanvasLayer
		get_tree().root.add_child(pause_menu_instance)
		connect_pause_menu_signals()

func connect_pause_menu_signals():
	if not pause_menu_instance:
		return
	
	if pause_menu_instance.has_signal("resume_pressed"):
		if not pause_menu_instance.resume_pressed.is_connected(resume_game):
			pause_menu_instance.resume_pressed.connect(resume_game)
	
	if pause_menu_instance.has_signal("save_pressed"):
		if not pause_menu_instance.save_pressed.is_connected(_on_save_pressed):
			pause_menu_instance.save_pressed.connect(_on_save_pressed)
	
	if pause_menu_instance.has_signal("load_pressed"):
		if not pause_menu_instance.load_pressed.is_connected(_on_load_pressed):
			pause_menu_instance.load_pressed.connect(_on_load_pressed)
	
	if pause_menu_instance.has_signal("settings_pressed"):
		if not pause_menu_instance.settings_pressed.is_connected(_on_settings_pressed):
			pause_menu_instance.settings_pressed.connect(_on_settings_pressed)
	
	if pause_menu_instance.has_signal("main_menu_pressed"):
		if not pause_menu_instance.main_menu_pressed.is_connected(_on_main_menu_pressed):
			pause_menu_instance.main_menu_pressed.connect(_on_main_menu_pressed)

func _on_settings_pressed():
	pass

func _on_main_menu_pressed():
	go_to_main_menu()

func go_to_main_menu():
	if is_paused:
		resume_game()
	
	get_tree().paused = false
	GLOBAL.set_mouse_for_main_menu()
	cleanup()
	
	var possible_paths = [
		"res://Resource/scenes/menu.tscn",
		"res://scenes/menus/MainMenu.tscn",
		"res://menus/MainMenu.tscn", 
        "res://MainMenu.tscn"
	]
	
	var main_menu_scene = null
	var loaded_path = ""
	
	for path in possible_paths:
		if ResourceLoader.exists(path):
			main_menu_scene = load(path)
			if main_menu_scene:
				loaded_path = path
				break
	
	if main_menu_scene:
		get_tree().change_scene_to_packed(main_menu_scene)
		call_deferred("_verify_mouse_after_scene_change")
	else:
		get_tree().reload_current_scene()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _verify_mouse_after_scene_change():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_save_pressed():
	if SaveSystem:
		SaveSystem.quick_save()
		if SubtitleManager:
			SubtitleManager.display("Partida guardada", 2.0)


func _on_load_pressed():
	if not SaveSystem or not SaveSystem.autosave_exists():
		if SubtitleManager:
			SubtitleManager.display("No hay partida guardada", 2.0)
		return
	
	if pause_menu_instance:
		pause_menu_instance.hide_menu()
	
	var save_data = SaveSystem.quick_load()
	if not save_data.is_empty():
		resume_game()
		await get_tree().process_frame
		
		var player = get_tree().get_first_node_in_group("Player")
		if player:
			SaveSystem.apply_save_data_to_player(save_data)
			
			if player.has_method("force_first_ui_update"):
				player.force_first_ui_update()
			
			if SubtitleManager:
				SubtitleManager.display("Partida cargada", 2.0)

func _on_quit_pressed():
	get_tree().quit()

func is_any_menu_open() -> bool:
	var inventory_open = false
	var shop_open = false
	var chest_open = false
	var pause_menu_open = false
	var respawn_menu_open = false
	
	var player = get_tree().get_first_node_in_group("Player")
	if player and player.has_method("get_inventory_open"):
		inventory_open = player.get_inventory_open()
	
	var shop_ui = get_tree().get_first_node_in_group("ShopUI")
	if shop_ui and shop_ui.visible:
		shop_open = true
	
	var chest_ui = get_tree().get_first_node_in_group("ChestUI") 
	if chest_ui and chest_ui.visible:
		chest_open = true
	
	if pause_menu_instance:
		if pause_menu_instance.has_method("is_pause_menu_visible"):
			pause_menu_open = pause_menu_instance.is_pause_menu_visible()
		else:
			pause_menu_open = pause_menu_instance.visible
	
	var player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if player_ui and player_ui.has_method("is_respawn_menu_visible"):
		respawn_menu_open = player_ui.is_respawn_menu_visible()
	
	return inventory_open or shop_open or chest_open or pause_menu_open or respawn_menu_open

func set_can_pause(value: bool):
	can_pause = value

func force_resume():
	if is_paused:
		resume_game()

func cleanup():
	if is_paused:
		get_tree().paused = false
		is_paused = false
	
	if pause_menu_instance:
		if is_instance_valid(pause_menu_instance):
			pause_menu_instance.queue_free()
		pause_menu_instance = null
	
	can_pause = true



func debug_mouse_state():
	var mouse_mode = ""
	match Input.mouse_mode:
		Input.MOUSE_MODE_VISIBLE:
			mouse_mode = "VISIBLE"
		Input.MOUSE_MODE_CAPTURED:
			mouse_mode = "CAPTURED"
		Input.MOUSE_MODE_CONFINED:
			mouse_mode = "CONFINED"
		Input.MOUSE_MODE_CONFINED_HIDDEN:
			mouse_mode = "CONFINED_HIDDEN"
		_:
			mouse_mode = "UNKNOWN"
	
	print("🖱️ DEBUG Mouse State:")
	print("   - Modo: ", mouse_mode)
	print("   - Juego pausado: ", is_paused)
	print("   - Árbol pausado: ", get_tree().paused)
	print("   - Menú pausa instanciado: ", pause_menu_instance != null)
