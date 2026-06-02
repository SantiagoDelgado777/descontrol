extends Control
class_name PerformanceMenu

# Rutas corregidas según tu estructura real
@onready var ultra_low_toggle: CheckButton = $Panel2/VBoxContainer/HSeparator/UltraLowContainer/UltraLowToggle
@onready var shadow_option: OptionButton = $Panel2/VBoxContainer/ShadowOption
@onready var texture_option: OptionButton = $Panel2/VBoxContainer/TextureOption
@onready var particles_option: OptionButton = $Panel2/VBoxContainer/ParticlesOption
@onready var decals_option: OptionButton = $Panel2/VBoxContainer/DecalsOption
@onready var fps_label: Label = $Panel2/VBoxContainer/FPSLabel
@onready var apply_button: Button = $Panel2/VBoxContainer/ButtonsContainer/ApplyButton
@onready var apply_restart_button: Button = $Panel2/VBoxContainer/ButtonsContainer/ApplyRestartButton
@onready var close_button: Button = $Panel2/VBoxContainer/ButtonsContainer/CloseButton

var ultra_low_mode: bool = false
var fps_timer: Timer

func _ready():
	# Verificar que los nodos existen (debug)
	_validate_nodes()
	
	# Configurar opciones de calidad
	_setup_options()
	
	# Conectar señales
	if ultra_low_toggle:
		ultra_low_toggle.toggled.connect(_on_ultra_low_toggled)
	if shadow_option:
		shadow_option.item_selected.connect(_on_shadow_quality_changed)
	if texture_option:
		texture_option.item_selected.connect(_on_texture_quality_changed)
	if particles_option:
		particles_option.item_selected.connect(_on_particles_quality_changed)
	if decals_option:
		decals_option.item_selected.connect(_on_decals_quality_changed)
	if apply_button:
		apply_button.pressed.connect(_apply_settings)
	if apply_restart_button:
		apply_restart_button.pressed.connect(_apply_and_restart)
	if close_button:
		close_button.pressed.connect(_close)
	
	# Timer para FPS
	fps_timer = Timer.new()
	fps_timer.wait_time = 0.5
	fps_timer.timeout.connect(_update_fps)
	add_child(fps_timer)
	fps_timer.start()
	
	# Cargar configuración guardada
	load_settings()
	
	# Inicialmente oculto
	hide()

func _validate_nodes():
	print("🔍 Validando nodos del PerformanceMenu...")
	if not ultra_low_toggle:
		print("⚠️ ultra_low_toggle no encontrado en: $Panel2/VBoxContainer/HSeparator/UltraLowContainer/UltraLowToggle")
	else:
		print("✅ ultra_low_toggle encontrado")
	
	if not shadow_option:
		print("⚠️ shadow_option no encontrado en: $Panel2/VBoxContainer/ShadowOption")
	else:
		print("✅ shadow_option encontrado")
	
	if not texture_option:
		print("⚠️ texture_option no encontrado en: $Panel2/VBoxContainer/TextureOption")
	else:
		print("✅ texture_option encontrado")
	
	if not particles_option:
		print("⚠️ particles_option no encontrado en: $Panel2/VBoxContainer/ParticlesOption")
	else:
		print("✅ particles_option encontrado")
	
	if not decals_option:
		print("⚠️ decals_option no encontrado en: $Panel2/VBoxContainer/DecalsOption")
	else:
		print("✅ decals_option encontrado")
	
	if not apply_button:
		print("⚠️ apply_button no encontrado en: $Panel2/VBoxContainer/ButtonsContainer/ApplyButton")
	else:
		print("✅ apply_button encontrado")

func _setup_options():
	if shadow_option:
		shadow_option.clear()
		shadow_option.add_item("Sombras: Alta calidad")
		shadow_option.add_item("Sombras: Media calidad")
		shadow_option.add_item("Sombras: Baja calidad")
		print("✅ ShadowOption configurado")
	
	if texture_option:
		texture_option.clear()
		texture_option.add_item("Texturas: Alta calidad")
		texture_option.add_item("Texturas: Media calidad")
		texture_option.add_item("Texturas: Baja calidad")
		print("✅ TextureOption configurado")
	
	if particles_option:
		particles_option.clear()
		particles_option.add_item("Partículas: Completas")
		particles_option.add_item("Partículas: Reducidas (50%)")
		particles_option.add_item("Partículas: Mínimas (25%)")
		print("✅ ParticlesOption configurado")
	
	if decals_option:
		decals_option.clear()
		decals_option.add_item("Decals: Completos")
		decals_option.add_item("Decals: Reducidos")
		decals_option.add_item("Decals: Desactivados")
		print("✅ DecalsOption configurado")

func load_settings():
	var config = ConfigFile.new()
	if config.load("user://ultra_low.cfg") == OK:
		ultra_low_mode = config.get_value("settings", "ultra_low_mode", false)
		if ultra_low_toggle:
			ultra_low_toggle.button_pressed = ultra_low_mode
		
		var shadow = config.get_value("settings", "shadow_quality", 2)
		var texture = config.get_value("settings", "texture_quality", 2)
		var particles = config.get_value("settings", "particles_quality", 2)
		var decals = config.get_value("settings", "decals_quality", 2)
		
		if shadow_option:
			shadow_option.selected = shadow
		if texture_option:
			texture_option.selected = texture
		if particles_option:
			particles_option.selected = particles
		if decals_option:
			decals_option.selected = decals
		print("📁 Configuración cargada: Ultra-Low=", ultra_low_mode)

func save_settings():
	var config = ConfigFile.new()
	config.set_value("settings", "ultra_low_mode", ultra_low_mode)
	if shadow_option:
		config.set_value("settings", "shadow_quality", shadow_option.selected)
	if texture_option:
		config.set_value("settings", "texture_quality", texture_option.selected)
	if particles_option:
		config.set_value("settings", "particles_quality", particles_option.selected)
	if decals_option:
		config.set_value("settings", "decals_quality", decals_option.selected)
	config.save("user://ultra_low.cfg")
	print("💾 Configuración guardada")

func _on_ultra_low_toggled(button_pressed: bool):
	ultra_low_mode = button_pressed
	print("⚡ Modo Ultra-Low: ", "ACTIVADO" if ultra_low_mode else "DESACTIVADO")
	_apply_ultra_low_settings()

func _apply_ultra_low_settings():
	if ultra_low_mode:
		# Aplicar configuraciones del modo Ultra-Low
		if shadow_option:
			shadow_option.selected = 2
		if texture_option:
			texture_option.selected = 2
		if particles_option:
			particles_option.selected = 2
		if decals_option:
			decals_option.selected = 2
		
		_on_shadow_quality_changed(2)
		_on_texture_quality_changed(2)
		_on_particles_quality_changed(2)
		_on_decals_quality_changed(2)
		
		# Configurar ObjectSpawner si existe
		var object_spawner = get_tree().get_first_node_in_group("ObjectSpawner")
		if object_spawner and object_spawner.has_method("apply_ultra_low_settings"):
			object_spawner.apply_ultra_low_settings()
			print("✅ ObjectSpawner configurado")
		
		# Configurar WaveManager si existe
		var wave_manager = get_tree().get_first_node_in_group("WaveManager")
		if wave_manager and wave_manager.has_method("set_max_concurrent_enemies"):
			wave_manager.set_max_concurrent_enemies(4)
			print("✅ WaveManager configurado")
		
		# Reducir partículas
		for particle in get_tree().get_nodes_in_group("Particles"):
			if particle is GPUParticles3D:
				if not particle.has_meta("initial_amount"):
					particle.set_meta("initial_amount", particle.amount)
				particle.amount = max(1, int(particle.get_meta("initial_amount") * 0.5))
		
		# Reducir calidad 3D
		ProjectSettings.set_setting("rendering/scaling_3d/scale", 0.75)
		
	else:
		# Restaurar configuraciones normales
		pass

func _on_shadow_quality_changed(index: int):
	match index:
		0:  # Alta
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 4096)
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/mode", 1)
			print("🟢 Sombras: Alta calidad")
		1:  # Media
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 2048)
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/mode", 1)
			print("🟡 Sombras: Media calidad")
		2:  # Baja
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 1024)
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/mode", 0)
			print("🔴 Sombras: Baja calidad")

func _on_texture_quality_changed(index: int):
	match index:
		0:
			ProjectSettings.set_setting("rendering/textures/default_filters/texture_mipmap_bias", 0.0)
			print("🟢 Texturas: Alta calidad")
		1:
			ProjectSettings.set_setting("rendering/textures/default_filters/texture_mipmap_bias", 0.5)
			print("🟡 Texturas: Media calidad")
		2:
			ProjectSettings.set_setting("rendering/textures/default_filters/texture_mipmap_bias", 1.0)
			print("🔴 Texturas: Baja calidad")

func _on_particles_quality_changed(index: int):
	var amount = 1.0
	match index:
		0: amount = 1.0
		1: amount = 0.5
		2: amount = 0.25
	
	for particle in get_tree().get_nodes_in_group("Particles"):
		if particle is GPUParticles3D or particle is GPUParticles2D:
			if not particle.has_meta("initial_amount"):
				particle.set_meta("initial_amount", particle.amount)
			particle.amount = max(1, int(particle.get_meta("initial_amount") * amount))
	
	print("🎨 Partículas: ", ["Completas", "Reducidas (50%)", "Mínimas (25%)"][index])

func _on_decals_quality_changed(index: int):
	var weapon_manager = get_tree().get_first_node_in_group("WeaponManager")
	if not weapon_manager:
		print("⚠️ WeaponManager no encontrado para decals")
		return
	
	match index:
		0:
			if weapon_manager.has_method("set_decal_enabled"):
				weapon_manager.set_decal_enabled(true)
			if weapon_manager.has_method("set_max_decals"):
				weapon_manager.set_max_decals(15)
			print("🟢 Decals: Completos")
		1:
			if weapon_manager.has_method("set_decal_enabled"):
				weapon_manager.set_decal_enabled(true)
			if weapon_manager.has_method("set_max_decals"):
				weapon_manager.set_max_decals(5)
			print("🟡 Decals: Reducidos")
		2:
			if weapon_manager.has_method("set_decal_enabled"):
				weapon_manager.set_decal_enabled(false)
			print("🔴 Decals: Desactivados")

func _apply_settings():
	save_settings()
	
	var subtitle = get_tree().get_first_node_in_group("SubtitleManager")
	if subtitle and subtitle.has_method("display"):
		subtitle.display("Configuración aplicada", 1.5)
	
	print("✅ Configuración aplicada")

func _apply_and_restart():
	save_settings()
	_apply_settings()
	
	var subtitle = get_tree().get_first_node_in_group("SubtitleManager")
	if subtitle and subtitle.has_method("display"):
		subtitle.display("Reiniciando con nuevas configuraciones...", 2.0)
	
	await get_tree().create_timer(1.0).timeout
	get_tree().reload_current_scene()

func _update_fps():
	if fps_label:
		fps_label.text = "📊 FPS actual: " + str(Engine.get_frames_per_second())

func show_menu():
	print("📂 Mostrando menú de rendimiento")
	visible = true
	load_settings()
	_update_fps()

func _close():
	print("🔒 Cerrando menú de rendimiento")
	visible = false
