extends CanvasLayer
class_name PauseMenu

static var instance: PauseMenu

@onready var panel: Panel = $Panel
@onready var animation_player: AnimationPlayer = $AnimationPlayer

@onready var resume_button: Button = $Panel/VBoxContainer/ResumeButton
@onready var save_button: Button = $Panel/VBoxContainer/SaveButton
@onready var load_button: Button = $Panel/VBoxContainer/LoadButton
@onready var settings_button: Button = $Panel/VBoxContainer/SettingsButton
@onready var main_menu_button: Button = $Panel/VBoxContainer/MainMenuButton

@onready var perf_button: Button = $Panel/VBoxContainer/PerformanceButton
@onready var ultra_low_toggle: CheckButton = null
var performance_menu = null
var can_toggle: bool = true
var ultra_low_mode: bool = false
var settings_window: Window = null

signal resume_pressed
signal save_pressed
signal load_pressed
signal settings_pressed
signal main_menu_pressed
signal ultra_low_mode_toggled(enabled: bool)

func _ready():
	instance = self
	add_to_group("PauseMenu")
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if panel:
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
	
	set_children_process_mode(self, Node.PROCESS_MODE_ALWAYS)
	layer = 100
	connect_buttons()
	create_performance_menu()
	load_ultra_low_setting()
	hide()

func set_children_process_mode(node: Node, mode: int):
	node.process_mode = mode
	for child in node.get_children():
		set_children_process_mode(child, mode)

func connect_buttons():
	if resume_button:
		resume_button.process_mode = Node.PROCESS_MODE_ALWAYS
		resume_button.mouse_filter = Control.MOUSE_FILTER_STOP
		resume_button.focus_mode = Control.FOCUS_ALL
		if not resume_button.pressed.is_connected(_on_resume_pressed):
			resume_button.pressed.connect(_on_resume_pressed)
	
	if save_button:
		save_button.process_mode = Node.PROCESS_MODE_ALWAYS
		save_button.mouse_filter = Control.MOUSE_FILTER_STOP
		save_button.focus_mode = Control.FOCUS_ALL
		if not save_button.pressed.is_connected(_on_save_pressed):
			save_button.pressed.connect(_on_save_pressed)
	
	if load_button:
		load_button.process_mode = Node.PROCESS_MODE_ALWAYS
		load_button.mouse_filter = Control.MOUSE_FILTER_STOP
		load_button.focus_mode = Control.FOCUS_ALL
		if not load_button.pressed.is_connected(_on_load_pressed):
			load_button.pressed.connect(_on_load_pressed)
	
	if settings_button:
		settings_button.process_mode = Node.PROCESS_MODE_ALWAYS
		settings_button.mouse_filter = Control.MOUSE_FILTER_STOP
		settings_button.focus_mode = Control.FOCUS_ALL
		if not settings_button.pressed.is_connected(_on_settings_pressed):
			settings_button.pressed.connect(_on_settings_pressed)
	
	if main_menu_button:
		main_menu_button.process_mode = Node.PROCESS_MODE_ALWAYS
		main_menu_button.mouse_filter = Control.MOUSE_FILTER_STOP
		main_menu_button.focus_mode = Control.FOCUS_ALL
		if not main_menu_button.pressed.is_connected(_on_main_menu_pressed):
			main_menu_button.pressed.connect(_on_main_menu_pressed)
	
	if perf_button:
		perf_button.process_mode = Node.PROCESS_MODE_ALWAYS
		perf_button.mouse_filter = Control.MOUSE_FILTER_STOP
		if not perf_button.pressed.is_connected(_on_performance_pressed):
			perf_button.pressed.connect(_on_performance_pressed)

func create_performance_menu():
	perf_button = Button.new()
	perf_button.text = "⚡ MODO RENDIMIENTO"
	perf_button.process_mode = Node.PROCESS_MODE_ALWAYS
	
	var vbox = $Panel/VBoxContainer
	vbox.add_child(perf_button)
	
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(0, 5)

func _on_performance_pressed():
	if not performance_menu:
		performance_menu = load("res://Resource/scenes/ui/performance_menu.tscn").instantiate()
		add_child(performance_menu)
	performance_menu.show_menu()

func show_performance_settings():
	if settings_window and is_instance_valid(settings_window):
		settings_window.queue_free()
	
	settings_window = Window.new()
	settings_window.title = "⚡ Configuración de Rendimiento"
	settings_window.size = Vector2(500, 550)
	settings_window.exclusive = true
	
	var main_vbox = VBoxContainer.new()
	main_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_theme_constant_override("separation", 8)
	
	var title = Label.new()
	title.text = "MODO ULTRA-LOW SPEC"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1, 0.7, 0.2))
	main_vbox.add_child(title)
	
	var desc = Label.new()
	desc.text = "Activa este modo para jugar en PCs muy antiguas\n(Core 2 Duo, 2GB RAM, gráficos integrados)"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	main_vbox.add_child(desc)
	
	var separator = HSeparator.new()
	main_vbox.add_child(separator)
	
	var ultra_low_hbox = HBoxContainer.new()
	ultra_low_hbox.add_theme_constant_override("separation", 15)
	
	var ultra_low_label = Label.new()
	ultra_low_label.text = "🎮 Modo Ultra-Low Spec"
	ultra_low_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ultra_low_label.add_theme_font_size_override("font_size", 16)
	
	ultra_low_toggle = CheckButton.new()
	ultra_low_toggle.button_pressed = ultra_low_mode
	ultra_low_toggle.text = "ACTIVADO" if ultra_low_mode else "DESACTIVADO"
	ultra_low_toggle.toggled.connect(_on_ultra_low_toggled)
	
	ultra_low_hbox.add_child(ultra_low_label)
	ultra_low_hbox.add_child(ultra_low_toggle)
	main_vbox.add_child(ultra_low_hbox)
	
	var info_label = Label.new()
	info_label.text = "Al activar este modo:\n• Mapa reducido (mantiene la esencia visual)\n• Calidad de sombras reducida (no desactivada)\n• Menos enemigos simultáneos\n• Texturas de menor calidad\n• Efectos visuales simplificados (no eliminados)"
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	info_label.add_theme_font_size_override("font_size", 11)
	info_label.add_theme_color_override("font_color", Color(0.6, 0.8, 1.0))
	main_vbox.add_child(info_label)
	
	var separator2 = HSeparator.new()
	main_vbox.add_child(separator2)
	
	var options_label = Label.new()
	options_label.text = "Opciones de calidad (ajustables individualmente):"
	options_label.add_theme_font_size_override("font_size", 14)
	main_vbox.add_child(options_label)
	
	var quality_vbox = VBoxContainer.new()
	quality_vbox.add_theme_constant_override("separation", 5)
	
	var shadow_quality = OptionButton.new()
	shadow_quality.add_item("Sombras: Alta calidad")
	shadow_quality.add_item("Sombras: Media calidad")
	shadow_quality.add_item("Sombras: Baja calidad")
	shadow_quality.selected = 2 if ultra_low_mode else 0
	shadow_quality.item_selected.connect(_on_shadow_quality_changed)
	quality_vbox.add_child(shadow_quality)
	
	var texture_quality = OptionButton.new()
	texture_quality.add_item("Texturas: Alta calidad")
	texture_quality.add_item("Texturas: Media calidad")
	texture_quality.add_item("Texturas: Baja calidad")
	texture_quality.selected = 2 if ultra_low_mode else 0
	texture_quality.item_selected.connect(_on_texture_quality_changed)
	quality_vbox.add_child(texture_quality)
	
	var particles_quality = OptionButton.new()
	particles_quality.add_item("Partículas: Completas")
	particles_quality.add_item("Partículas: Reducidas (50%)")
	particles_quality.add_item("Partículas: Mínimas (25%)")
	particles_quality.selected = 2 if ultra_low_mode else 0
	particles_quality.item_selected.connect(_on_particles_quality_changed)
	quality_vbox.add_child(particles_quality)
	
	var decals_quality = OptionButton.new()
	decals_quality.add_item("Decals: Completos")
	decals_quality.add_item("Decals: Reducidos")
	decals_quality.add_item("Decals: Desactivados")
	decals_quality.selected = 2 if ultra_low_mode else 0
	decals_quality.item_selected.connect(_on_decals_quality_changed)
	quality_vbox.add_child(decals_quality)
	
	main_vbox.add_child(quality_vbox)
	
	var separator3 = HSeparator.new()
	main_vbox.add_child(separator3)
	
	var fps_label = Label.new()
	fps_label.text = "📊 FPS actual: --"
	fps_label.add_theme_font_size_override("font_size", 12)
	main_vbox.add_child(fps_label)
	
	var timer = Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(func(): 
		fps_label.text = "📊 FPS actual: " + str(Engine.get_frames_per_second())
	)
	add_child(timer)
	timer.start()
	
	var recommendations = Label.new()
	recommendations.text = "\n📌 Recomendación:\n• PC moderna (2020+): Todo en ALTA\n• PC gama media (2015-2019): Calidad MEDIA\n• PC antigua (pre-2015): Modo Ultra-Low + calidad BAJA"
	recommendations.autowrap_mode = TextServer.AUTOWRAP_WORD
	recommendations.add_theme_font_size_override("font_size", 10)
	recommendations.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	main_vbox.add_child(recommendations)
	
	var button_hbox = HBoxContainer.new()
	button_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	button_hbox.add_theme_constant_override("separation", 20)
	
	var apply_btn = Button.new()
	apply_btn.text = "Aplicar"
	apply_btn.pressed.connect(_apply_settings_and_close)
	
	var restart_btn = Button.new()
	restart_btn.text = "Aplicar y Reiniciar"
	restart_btn.pressed.connect(_apply_ultra_low_and_restart)
	
	var close_btn = Button.new()
	close_btn.text = "Cerrar"
	close_btn.pressed.connect(func(): settings_window.queue_free())
	
	button_hbox.add_child(apply_btn)
	button_hbox.add_child(restart_btn)
	button_hbox.add_child(close_btn)
	main_vbox.add_child(button_hbox)
	
	settings_window.add_child(main_vbox)
	add_child(settings_window)
	settings_window.popup_centered()

func _on_shadow_quality_changed(index: int):
	match index:
		0:  # Alta
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 4096)
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/mode", 1)
		1:  # Media
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 2048)
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/mode", 1)
		2:  # Baja
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 1024)
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/mode", 0)

func _on_texture_quality_changed(index: int):
	match index:
		0:  # Alta
			ProjectSettings.set_setting("rendering/textures/default_filters/texture_mipmap_bias", 0.0)
		1:  # Media
			ProjectSettings.set_setting("rendering/textures/default_filters/texture_mipmap_bias", 0.5)
		2:  # Baja
			ProjectSettings.set_setting("rendering/textures/default_filters/texture_mipmap_bias", 1.0)

func _on_particles_quality_changed(index: int):
	var amount = 1.0
	match index:
		0: amount = 1.0   # Completas
		1: amount = 0.5   # Reducidas
		2: amount = 0.25  # Mínimas
	
	for particle in get_tree().get_nodes_in_group("Particles"):
		if particle is GPUParticles3D or particle is GPUParticles2D:
			particle.amount = int(particle.initial_amount * amount)

func _on_decals_quality_changed(index: int):
	var weapon_manager = get_tree().get_first_node_in_group("WeaponManager")
	if not weapon_manager:
		return
	
	match index:
		0:  # Completos
			if weapon_manager.has_method("set_decal_enabled"):
				weapon_manager.set_decal_enabled(true)
			if weapon_manager.has_method("set_max_decals"):
				weapon_manager.set_max_decals(15)
		1:  # Reducidos
			if weapon_manager.has_method("set_decal_enabled"):
				weapon_manager.set_decal_enabled(true)
			if weapon_manager.has_method("set_max_decals"):
				weapon_manager.set_max_decals(5)
		2:  # Desactivados
			if weapon_manager.has_method("set_decal_enabled"):
				weapon_manager.set_decal_enabled(false)

func _apply_settings_and_close():
	if settings_window:
		settings_window.queue_free()
	
	var subtitle = get_tree().get_first_node_in_group("SubtitleManager")
	if subtitle and subtitle.has_method("display"):
		subtitle.display("Configuración aplicada", 1.5)

func _on_ultra_low_toggled(button_pressed: bool):
	ultra_low_mode = button_pressed
	if ultra_low_toggle:
		ultra_low_toggle.text = "ACTIVADO" if ultra_low_mode else "DESACTIVADO"
	ultra_low_mode_toggled.emit(ultra_low_mode)
	_apply_ultra_low_settings()
	save_ultra_low_setting()

func _apply_ultra_low_settings():
	print("⚡ Aplicando configuraciones Ultra-Low: ", ultra_low_mode)
	
	if ultra_low_mode:
		# REDUCIR calidad, NO DESACTIVAR
		ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/mode", 0)
		ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 1024)
		
		# Reducir distancia de visión (pero mantener efectos visuales)
		for camera in get_tree().get_nodes_in_group("Camera"):
			if camera is Camera3D:
				camera.far = 60
		
		# Calidad de texturas reducida
		ProjectSettings.set_setting("rendering/textures/default_filters/texture_mipmap_bias", 1.0)
		
		# Configurar ObjectSpawner si existe
		var object_spawner = get_tree().get_first_node_in_group("ObjectSpawner")
		if object_spawner and object_spawner.has_method("apply_ultra_low_settings"):
			object_spawner.apply_ultra_low_settings()
		
		# Configurar WaveManager si existe
		var wave_manager = get_tree().get_first_node_in_group("WaveManager")
		if wave_manager and wave_manager.has_method("set_max_concurrent_enemies"):
			wave_manager.set_max_concurrent_enemies(4)
		
		# Reducir partículas (no desactivar)
		for particle in get_tree().get_nodes_in_group("Particles"):
			if particle is GPUParticles3D or particle is GPUParticles2D:
				particle.amount = int(particle.initial_amount * 0.5)
		
		# Reducir calidad 3D
		ProjectSettings.set_setting("rendering/scaling_3d/scale", 0.75)
		
	else:
		# Restaurar configuraciones normales
		ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/mode", 1)
		ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 4096)
		ProjectSettings.set_setting("rendering/textures/default_filters/texture_mipmap_bias", 0.0)
		ProjectSettings.set_setting("rendering/scaling_3d/scale", 1.0)
		
		# Restaurar partículas
		for particle in get_tree().get_nodes_in_group("Particles"):
			if particle is GPUParticles3D or particle is GPUParticles2D and particle.has_meta("initial_amount"):
				particle.amount = particle.get_meta("initial_amount")

func _apply_ultra_low_and_restart():
	save_ultra_low_setting()
	_apply_ultra_low_settings()
	
	if settings_window:
		settings_window.queue_free()
	
	var subtitle = get_tree().get_first_node_in_group("SubtitleManager")
	if subtitle and subtitle.has_method("display"):
		subtitle.display("Reiniciando con nuevas configuraciones...", 2.0)
	
	await get_tree().create_timer(1.0).timeout
	get_tree().reload_current_scene()

func save_ultra_low_setting():
	var config = ConfigFile.new()
	var path = "user://ultra_low.cfg"
	config.set_value("settings", "ultra_low_mode", ultra_low_mode)
	config.save(path)

func load_ultra_low_setting():
	var config = ConfigFile.new()
	var path = "user://ultra_low.cfg"
	if config.load(path) == OK:
		ultra_low_mode = config.get_value("settings", "ultra_low_mode", false)
		if ultra_low_mode:
			_apply_ultra_low_settings()

func _input(event):
	if event.is_action_pressed("pause_menu") and visible:
		_on_resume_pressed()
		get_viewport().set_input_as_handled()

func show_pause_menu():
	show()
	set_buttons_active(true)
	if resume_button: 
		resume_button.grab_focus()

func hide_pause_menu():
	hide()
	set_buttons_active(false)

func set_buttons_active(active: bool):
	if resume_button: 
		resume_button.disabled = not active
	if save_button: 
		save_button.disabled = not active
	if load_button: 
		load_button.disabled = not active
	if settings_button: 
		settings_button.disabled = not active
	if main_menu_button: 
		main_menu_button.disabled = not active
	if perf_button: 
		perf_button.disabled = not active

func _on_resume_pressed():
	resume_pressed.emit()

func _on_save_pressed():
	show_save_slots()

func _on_load_pressed():
	show_load_slots()

func _on_settings_pressed():
	settings_pressed.emit()

func _on_main_menu_pressed():
	main_menu_pressed.emit()

func show_menu():
	show_pause_menu()

func hide_menu():
	hide_pause_menu()

func set_can_toggle(value: bool):
	can_toggle = value

func is_pause_menu_visible() -> bool:
	return visible

func show_save_slots():
	var window = Window.new()
	window.title = "Guardar partida"
	window.size = Vector2(400, 300)
	
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var label = Label.new()
	label.text = "Elige un slot para guardar:"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var hbox = HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	
	var btn1 = Button.new()
	btn1.text = "Slot 1"
	btn1.pressed.connect(_on_slot_1_save_pressed.bind(window))
	
	var btn2 = Button.new()
	btn2.text = "Slot 2"
	btn2.pressed.connect(_on_slot_2_save_pressed.bind(window))
	
	var btn3 = Button.new()
	btn3.text = "Slot 3"
	btn3.pressed.connect(_on_slot_3_save_pressed.bind(window))
	
	var cancel_btn = Button.new()
	cancel_btn.text = "Cancelar"
	cancel_btn.pressed.connect(window.queue_free)
	
	hbox.add_child(btn1)
	hbox.add_child(btn2)
	hbox.add_child(btn3)
	
	vbox.add_child(label)
	vbox.add_child(hbox)
	
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	vbox.add_child(spacer)
	
	var cancel_hbox = HBoxContainer.new()
	cancel_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	cancel_hbox.add_child(cancel_btn)
	vbox.add_child(cancel_hbox)
	
	window.add_child(vbox)
	add_child(window)
	window.popup_centered()

func show_load_slots():
	var window = Window.new()
	window.title = "Cargar partida"
	window.size = Vector2(400, 300)
	
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var label = Label.new()
	label.text = "Elige un slot para cargar:"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var hbox = HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	
	var btn1 = Button.new()
	btn1.text = "Slot 1"
	if SaveSystem.has_saved_game(1):
		var info = SaveSystem.get_save_info(1)
		btn1.text = "Slot 1\n" + _format_timestamp(info.timestamp)
		btn1.pressed.connect(_on_slot_1_load_pressed.bind(window))
	else:
		btn1.text = "Slot 1 (Vacío)"
		btn1.disabled = true
		btn1.modulate = Color(0.5, 0.5, 0.5)
		
	var btn2 = Button.new()
	btn2.text = "Slot 2"
	if SaveSystem.has_saved_game(2):
		var info = SaveSystem.get_save_info(2)
		btn2.text = "Slot 2\n" + _format_timestamp(info.timestamp)
		btn2.pressed.connect(_on_slot_2_load_pressed.bind(window))
	else:
		btn2.text = "Slot 2 (Vacío)"
		btn2.disabled = true
		btn2.modulate = Color(0.5, 0.5, 0.5)
		
	var btn3 = Button.new()
	btn3.text = "Slot 3"
	if SaveSystem.has_saved_game(3):
		var info = SaveSystem.get_save_info(3)
		btn3.text = "Slot 3\n" + _format_timestamp(info.timestamp)
		btn3.pressed.connect(_on_slot_3_load_pressed.bind(window))
	else:
		btn3.text = "Slot 3 (Vacío)"
		btn3.disabled = true
		btn3.modulate = Color(0.5, 0.5, 0.5)
	
	var cancel_btn = Button.new()
	cancel_btn.text = "Cancelar"
	cancel_btn.pressed.connect(window.queue_free)
	
	hbox.add_child(btn1)
	hbox.add_child(btn2)
	hbox.add_child(btn3)
	
	vbox.add_child(label)
	vbox.add_child(hbox)
	
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	vbox.add_child(spacer)
	
	var cancel_hbox = HBoxContainer.new()
	cancel_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	cancel_hbox.add_child(cancel_btn)
	vbox.add_child(cancel_hbox)
	
	window.add_child(vbox)
	add_child(window)
	window.popup_centered()

func _format_timestamp(timestamp: int) -> String:
	if timestamp == 0:
		return ""
	var datetime = Time.get_datetime_dict_from_unix_time(timestamp)
	return "%02d/%02d/%04d %02d:%02d" % [
		datetime["day"], datetime["month"], datetime["year"],
		datetime["hour"], datetime["minute"]
	]

func _on_slot_1_save_pressed(window: Window):
	_save_to_slot(1, window)

func _on_slot_2_save_pressed(window: Window):
	_save_to_slot(2, window)

func _on_slot_3_save_pressed(window: Window):
	_save_to_slot(3, window)

func _save_to_slot(slot: int, window: Window):
	if SaveSystem.save_game_to_slot(slot):
		SaveSystem.set_current_slot(slot)
		
		var subtitle = get_tree().get_first_node_in_group("SubtitleManager")
		if subtitle and subtitle.has_method("display"):
			subtitle.display("Partida guardada en slot " + str(slot), 2.0)
		
		window.queue_free()
		hide_pause_menu()
		resume_pressed.emit()
	else:
		var subtitle = get_tree().get_first_node_in_group("SubtitleManager")
		if subtitle and subtitle.has_method("display"):
			subtitle.display("Error al guardar la partida", 2.0)

func _on_slot_1_load_pressed(window: Window):
	_load_from_slot(1, window)
func _on_slot_2_load_pressed(window: Window):
	_load_from_slot(2, window)

func _on_slot_3_load_pressed(window: Window):
	_load_from_slot(3, window)

func _load_from_slot(slot: int, window: Window):
	if SaveSystem.load_game_into_slot(slot):
		var subtitle = get_tree().get_first_node_in_group("SubtitleManager")
		if subtitle and subtitle.has_method("display"):
			subtitle.display("Cargando partida del slot " + str(slot), 2.0)
		
		window.queue_free()
		hide_pause_menu()
		resume_pressed.emit()
		
		await get_tree().create_timer(0.1).timeout
		get_tree().reload_current_scene()
	else:
		var subtitle = get_tree().get_first_node_in_group("SubtitleManager")
		if subtitle and subtitle.has_method("display"):
			subtitle.display("Error al cargar la partida", 2.0)
