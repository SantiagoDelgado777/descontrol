extends CanvasLayer
class_name GameObjectMenu

signal respawn_selected
signal quit_selected

@onready var animation_player = $AnimationPlayer if has_node("AnimationPlayer") else null
@onready var title = $MarginContainer/Main/Title/Title
@onready var respawn_button = $"MarginContainer/Main/Buttoms/2D"
@onready var quit_button = $MarginContainer/Main/Buttoms/Exit
@onready var money_lost_label = $MarginContainer/Main/Label3
@onready var background = $TextureRect
@onready var margin_container = $MarginContainer
@onready var mode_info_label = $MarginContainer/Main/ModeInfoLabel

var money_lost: int = 0
var current_difficulty: int = 1

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	
	var difficulty_manager = get_tree().get_first_node_in_group("DifficultyManager")
	if difficulty_manager:
		current_difficulty = difficulty_manager.current_mode
	elif GLOBAL and "difficulty_mode" in GLOBAL:
		current_difficulty = GLOBAL.difficulty_mode
	
	if respawn_button:
		respawn_button.pressed.connect(_on_respawn_pressed)
		respawn_button.process_mode = Node.PROCESS_MODE_ALWAYS
	
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)
		quit_button.process_mode = Node.PROCESS_MODE_ALWAYS
	
	if title:
		_update_title_by_difficulty()
	
	if money_lost_label:
		money_lost_label.hide()
	
	if mode_info_label:
		mode_info_label.hide()
	
	hide()

func _update_title_by_difficulty():
	if not title:
		return
	
	match current_difficulty:
		0:
			title.text = "HAS MUERTO - MODO CASUAL"
			title.modulate = Color(0.3, 0.8, 0.3)
		1:
			title.text = "HAS MUERTO - MODO NORMAL"
			title.modulate = Color(0.8, 0.8, 0.3)
		2:
			title.text = "💀 GAME OVER - MODO HARDCORE 💀"
			title.modulate = Color(0.8, 0.3, 0.3)

func show_menu():
	print("      📍 GameOverMenu.show_menu() INICIO")
	print("         visible antes: ", visible)
	show()
	print("         visible después: ", visible)
	
	_update_title_by_difficulty()
	
	if money_lost_label:
		if money_lost > 0:
			money_lost_label.text = "Has perdido $" + str(money_lost) + " monedas"
			money_lost_label.show()
			print("         money_lost_label mostrado")
		else:
			money_lost_label.hide()
			print("         money_lost_label ocultado")
	
	if mode_info_label:
		var info_text = _get_mode_info_text()
		mode_info_label.text = info_text
		mode_info_label.show()
		print("         mode_info_label mostrado: ", info_text)
	
	if animation_player and animation_player.has_animation("show"):
		animation_player.play("show")
		print("         Animación show reproducida")
	else:
		if margin_container:
			margin_container.modulate = Color.WHITE
			print("         margin_container.modulate = WHITE")
	
	if respawn_button:
		_update_respawn_button_text()
		respawn_button.grab_focus()
		print("         Focus en respawn_button")
	
	# 🔥 NUEVO: Pausar el juego de forma segura SIN romper get_tree()
	_pause_game_safe()
	
	print("      📍 GameOverMenu.show_menu() FIN\n")

func _pause_game_safe():
	"""Pausa el juego de forma segura - NO usar time_scale = 0"""
	# 🔥 IMPORTANTE: No usar Engine.time_scale = 0 porque rompe los awaits
	# Simplemente pausamos el árbol de escenas
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("         Juego pausado - get_tree().paused = true")

func _resume_game():
	"""Reanuda el juego completamente"""
	# Primero reanudar el árbol
	get_tree().paused = false
	
	# Esperar un frame para que todo se estabilice
	await get_tree().process_frame
	
	# Asegurar que time_scale sea 1 (por si alguien lo cambió)
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	print("         Juego reanudado")

func _get_mode_info_text() -> String:
	match current_difficulty:
		0:
			return "🛡️ MODO CASUAL 🛡️\nHas perdido 30% de tu dinero\nConservas tus mejoras permanentes\nPuedes continuar desde el checkpoint"
		1:
			return "⚔️ MODO NORMAL ⚔️\nHas perdido 50% de tu dinero\nVuelves al checkpoint del ciclo actual"
		2:
			return "💀 MODO HARDCORE 💀\n¡HAS PERDIDO TODO!\nReinicio completo del juego"
	return ""

func _update_respawn_button_text():
	if not respawn_button:
		return
	
	match current_difficulty:
		0:
			respawn_button.text = "CONTINUAR"
		1:
			respawn_button.text = "REINTENTAR"
		2:
			respawn_button.text = "NUEVA PARTIDA"

func hide_menu():
	if animation_player and animation_player.has_animation("hide"):
		animation_player.play("hide")
		await animation_player.animation_finished
	else:
		if margin_container:
			margin_container.modulate = Color(1, 1, 1, 0)
		hide()

func set_money_lost(amount: int):
	money_lost = amount
	if money_lost_label and amount > 0:
		money_lost_label.text = "Has perdido $" + str(amount) + " monedas"

func _on_respawn_pressed():
	print("🔄 Botón RESPAWN presionado - Dificultad: ", current_difficulty)
	
	match current_difficulty:
		0, 1:  # CASUAL o NORMAL
			# Reanudar juego ANTES de cualquier acción
			await _resume_game()
			
			if AudioManager and AudioManager.has_method("play_sound"):
				AudioManager.play_sound("respawn")
			
			await hide_menu()
			respawn_selected.emit()
			
		2:  # HARDCORE
			# Reanudar juego ANTES de cambiar de escena
			await _resume_game()
			
			if AudioManager and AudioManager.has_method("play_sound"):
				AudioManager.play_sound("menu_click")
			
			await hide_menu()
			
			# Limpiar sistemas antes de cambiar de escena
			_cleanup_before_hardcore_restart()
			
			# Cambiar al selector de dificultad
			get_tree().change_scene_to_file("res://Resource/scenes/ui/DifficultySelector.tscn")

func _cleanup_before_hardcore_restart():
	"""Limpia todos los sistemas antes de reiniciar en Hardcore"""
	print("🧹 Limpiando sistemas para Hardcore...")
	
	# Limpiar SaveSystem
	if SaveSystem:
		SaveSystem.is_loading = false
		if SaveSystem.has_method("clear_current_slot"):
			SaveSystem.clear_current_slot()
	
	# Limpiar GLOBAL
	if GLOBAL:
		GLOBAL.is_loading_save = false
		GLOBAL.current_game_mode = GLOBAL.GameMode.NEW_GAME
		if GLOBAL.has_method("clear_pending_load_data"):
			GLOBAL.clear_pending_load_data()
	
	# Asegurar que no hay pausa residual
	get_tree().paused = false
	Engine.time_scale = 1.0
	
	print("✅ Limpieza completada")

func _on_quit_pressed():
	print("🚪 Botón QUIT presionado")
	
	# Reanudar juego antes de salir
	await _resume_game()
	
	if AudioManager and AudioManager.has_method("play_sound"):
		AudioManager.play_sound("menu_click")
	
	await hide_menu()
	quit_selected.emit()

func _input(event):
	if not visible:
		return
	
	if event.is_action_pressed("ui_accept") and respawn_button and respawn_button.has_focus():
		_on_respawn_pressed()
	elif event.is_action_pressed("ui_cancel"):
		_on_quit_pressed()
