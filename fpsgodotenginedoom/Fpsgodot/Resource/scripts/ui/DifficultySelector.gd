extends Control

@onready var casual_button = $VBoxContainer/CasualButton
@onready var normal_button = $VBoxContainer/NormalButton
@onready var hardcore_button = $VBoxContainer/HardcoreButton
@onready var peaceful_button = $VBoxContainer/PeacefulButton  # 🕊️ NUEVO BOTÓN
@onready var description_label = $DescriptionLabel
@onready var warning_label = $WarningLabel

var difficulty_manager: DifficultyManager
var Mode

func _ready():
	# 🔥 CRÍTICO: Asegurar que el juego NO está pausado al iniciar
	_ensure_game_unpaused()
	
	difficulty_manager = get_tree().get_first_node_in_group("DifficultyManager")
	if not difficulty_manager:
		difficulty_manager = DifficultyManager.new()
		add_child(difficulty_manager)
	
	Mode = difficulty_manager.DifficultyMode
	
	_setup_buttons()
	_update_description(Mode.NORMAL)

func _ensure_game_unpaused():
	"""Asegura que el juego no está en estado pausado"""
	if get_tree().paused:
		print("⚠️ DifficultySelector: El juego estaba pausado - Reanudando...")
		get_tree().paused = false
	
	if Engine.time_scale != 1.0:
		print("⚠️ DifficultySelector: Time scale no era 1.0 (", Engine.time_scale, ") - Restaurando...")
		Engine.time_scale = 1.0
	
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("✅ DifficultySelector: Estado del juego verificado - time_scale: ", Engine.time_scale)

func _setup_buttons():
	if casual_button:
		casual_button.pressed.connect(func(): _select_mode(Mode.CASUAL))
		casual_button.mouse_entered.connect(func(): _update_description(Mode.CASUAL))
	
	if normal_button:
		normal_button.pressed.connect(func(): _select_mode(Mode.NORMAL))
		normal_button.mouse_entered.connect(func(): _update_description(Mode.NORMAL))
	
	if hardcore_button:
		hardcore_button.pressed.connect(func(): _select_mode(Mode.HARDCORE))
		hardcore_button.mouse_entered.connect(func(): _update_description(Mode.HARDCORE))
	
	# 🕊️ NUEVO: Configurar botón de modo pasivo
	if peaceful_button:
		peaceful_button.pressed.connect(func(): _select_mode(Mode.PEACEFUL))
		peaceful_button.mouse_entered.connect(func(): _update_description(Mode.PEACEFUL))

func _select_mode(mode: int):
	print("🎮 Seleccionado modo: ", mode)
	
	# 🔥 CRÍTICO: Asegurar que el juego NO está pausado antes de cambiar de escena
	get_tree().paused = false
	Engine.time_scale = 1.0
	
	if difficulty_manager:
		difficulty_manager.set_mode(mode)
		
		if GLOBAL:
			GLOBAL.difficulty_mode = mode
	
	# Limpiar SaveSystem antes de cargar Hardcore
	if mode == Mode.HARDCORE:
		print("💀 MODO HARDCORE - Limpiando sistemas de guardado")
		
		if SaveSystem:
			SaveSystem.is_loading = false
			if SaveSystem.has_method("clear_current_slot"):
				SaveSystem.clear_current_slot()
		
		if GLOBAL:
			GLOBAL.is_loading_save = false
			GLOBAL.current_game_mode = GLOBAL.GameMode.NEW_GAME
			if GLOBAL.has_method("clear_pending_load_data"):
				GLOBAL.clear_pending_load_data()
	
	# 🕊️ NUEVO: Configuración especial para modo pasivo
	if mode == Mode.PEACEFUL:
		print("🕊️ MODO PASIVO - Configurando entorno de exploración")
		
		# Limpiar cualquier dato de guardado pendiente
		if SaveSystem:
			SaveSystem.is_loading = false
		
		if GLOBAL:
			GLOBAL.is_loading_save = false
			GLOBAL.current_game_mode = GLOBAL.GameMode.NEW_GAME
			if GLOBAL.has_method("clear_pending_load_data"):
				GLOBAL.clear_pending_load_data()
		
		# ✅ CORREGIDO: Establecer flag global para modo pasivo
		# En lugar de usar has() y set(), simplemente asignamos la propiedad
		if GLOBAL:
			# Opción 1: Si GLOBAL tiene una variable definida
			if "is_peaceful_mode" in GLOBAL:
				GLOBAL.is_peaceful_mode = true
			else:
				# Opción 2: Usar set_meta si no existe la propiedad
				GLOBAL.set_meta("is_peaceful_mode", true)
				print("🕊️ Meta propiedad 'is_peaceful_mode' establecida en GLOBAL")
	
	# Pequeña pausa para asegurar limpieza
	await get_tree().create_timer(0.1).timeout
	
	# Verificar estado antes de cambiar de escena
	print("🔄 Cambiando a nivelnieve - Estado: time_scale=", Engine.time_scale, " paused=", get_tree().paused)
	
	# Cambiar al nivel
	get_tree().change_scene_to_file("res://Resource/Maps/presentacion/nivelnieve.tscn")

func _update_description(mode: int):
	if not difficulty_manager:
		return
	
	var settings = difficulty_manager.mode_settings[mode]
	
	if description_label:
		description_label.text = settings["description"]
	
	if warning_label:
		match mode:
			Mode.CASUAL:
				warning_label.text = "✅ Recomendado para nuevos jugadores"
				warning_label.modulate = Color(0.3, 0.8, 0.3)
			Mode.NORMAL:
				warning_label.text = "⚠️ Desafío moderado"
				warning_label.modulate = Color(0.8, 0.8, 0.3)
			Mode.HARDCORE:
				warning_label.text = "🔥 ¡Sin margen de error! Todo se pierde al morir"
				warning_label.modulate = Color(0.8, 0.3, 0.3)
			Mode.PEACEFUL:  # 🕊️ NUEVO
				warning_label.text = "🕊️ Modo exploración - Sin combate ni peligro"
				warning_label.modulate = Color(0.3, 0.6, 0.9)
