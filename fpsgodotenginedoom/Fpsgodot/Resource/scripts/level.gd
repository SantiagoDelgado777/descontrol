extends Node2D

# Variables de enemigos
@export var enemy_scenes: Array[PackedScene] = [
	preload("res://Resource/scenes/2D/Enemys/enemy_2d.tscn"),
	preload("res://Resource/scenes/2D/Enemys/enemy_2d_purple.tscn"),
	preload("res://Resource/scenes/2D/Enemys/enemy_2d_red.tscn"),
	preload("res://Resource/scenes/2D/Enemys/enemy_2d_green.tscn"),
	preload("res://Resource/scenes/2D/Enemys/enemy_2d_yellow.tscn")
]

# Array con las rutas de los backgrounds
@export var background_paths: Array[String] = [
	"res://Resource/assets/images/2D/background/level1_bg.png",
	"res://Resource/assets/images/2D/background/level1_bg.png", 
	"res://Resource/assets/images/2D/background/level1_bg.png",
	"res://Resource/assets/images/2D/background/level1_bg.png",
	"res://Resource/assets/images/2D/background/level1_bg.png",
	"res://Resource/assets/images/2D/background/level1_bg.png"
]

# Array donde se cargarán las texturas
var background_textures: Array[Texture2D] = []

# Configuración de spawn
var spawn_positions = ["top", "right", "bottom", "left"]
var current_spawn_index = 0
var enemies_to_spawn = 5
var enemies_spawned_in_wave = 0
var spawn_delay = 0.8
var wave_count = 0
var max_waves = 10

# Sistema de niveles
var current_level = 1
var max_level = 6
var level_change_score_threshold = 1000
var next_level_threshold = level_change_score_threshold

# Sistema de vidas
var player_lives = 3
var extra_life_score = 5000
var next_life_threshold = extra_life_score

# Velocidad parallax
var parallax_speed = 50

# Temporizador de victoria (60 segundos)
var game_timer: float = 0.0
var game_duration: float = 60.0  # 1 minuto
var game_won: bool = false

# Nodos
@onready var spawn_timer = $SpawnTimer
@onready var level_timer = $LevelTimer
@onready var background_sprite = $ParallaxBackground/ParallaxLayer/Sprite2D
@onready var wave_timer = $WaveTimer
@onready var ost = $StartSound

func _ready() -> void:
	ost.play()
	GLOBAL.score = 0
	GLOBAL.credits = 1
	GLOBAL.player_lives = player_lives
	GLOBAL.current_level = current_level
	
	# Inicializar temporizador
	game_timer = 0.0
	game_won = false
	
	# Cargar las texturas de backgrounds
	load_background_textures()
	
	# Verificar sistema de backgrounds
	if not verify_background_system():
		push_error("Error crítico en el sistema de backgrounds")
		return
	
	# Conectar señales
	if not spawn_timer.timeout.is_connected(_on_spawn_timer_timeout):
		spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	
	if wave_timer and not wave_timer.timeout.is_connected(_on_wave_timer_timeout):
		wave_timer.timeout.connect(_on_wave_timer_timeout)
	
	# Configuración inicial
	change_background(0)
	start_spawn_cycle()

func _process(delta: float) -> void:
	paralax_bg(delta)
	check_score_based_changes()
	update_game_timer(delta)

func update_game_timer(delta: float) -> void:
	if not game_won and GLOBAL.player_lives > 0:
		game_timer += delta
		
		# Verificar si ganó el juego
		if game_timer >= game_duration:
			win_game()

func win_game() -> void:
	if game_won:
		return
	
	game_won = true
	print("¡FELICIDADES! Has sobrevivido 1 minuto")
	
	# Detener enemigos y temporizadores
	spawn_timer.stop()
	if wave_timer:
		wave_timer.stop()
	
	# Detener sonidos
	ost.stop()
	
	# Cambiar a la siguiente escena después de un breve delay
	await get_tree().create_timer(2.0).timeout
	change_to_next_scene()

func change_to_next_scene() -> void:
	var next_scene_path = "res://Resource/Maps/presentacion/nivelnieve.tscn"
	
	if ResourceLoader.exists(next_scene_path):
		get_tree().change_scene_to_file(next_scene_path)
	else:
		push_error("No se encuentra la escena: " + next_scene_path)
		# Opcional: Mostrar mensaje de victoria en pantalla
		show_victory_message()

func show_victory_message() -> void:
	# Crear un mensaje de victoria simple
	var label = Label.new()
	label.text = "¡VICTORIA!\nHas sobrevivido 1 minuto\nPróximo nivel en desarrollo..."
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 32)
	add_child(label)
	
	# Centrar el label
	var viewport_size = get_viewport().get_visible_rect().size
	label.position = Vector2(viewport_size.x / 2 - 200, viewport_size.y / 2 - 50)

# El resto de tus funciones permanecen igual...
func load_background_textures():
	# (mantener tu código existente)
	background_textures.clear()
	for path in background_paths:
		if path != "" and ResourceLoader.exists(path):
			var texture = load(path)
			if texture:
				background_textures.append(texture)
				print("Background cargado: ", path)
			else:
				push_warning("No se pudo cargar la textura: ", path)
		else:
			push_warning("Ruta inválida o no existe: ", path)
	print("Texturas cargadas: ", background_textures.size(), " de ", background_paths.size())

func paralax_bg(delta_time) -> void:
	if is_instance_valid($ParallaxBackground):
		$ParallaxBackground.scroll_base_offset.x -= parallax_speed * delta_time

func verify_background_system() -> bool:
	# (mantener tu código existente)
	if background_textures.is_empty():
		push_error("No se cargaron texturas de background")
		return false
	
	if not is_instance_valid(background_sprite):
		push_error("No se encontró el Sprite2D")
		background_sprite = find_child("Sprite2D", true, false)
		if not is_instance_valid(background_sprite):
			push_error("No se pudo encontrar ningún Sprite2D")
			return false
	
	print("Sistema de backgrounds verificado: ", background_textures.size(), " texturas cargadas")
	return true

func start_spawn_cycle():
	enemies_spawned_in_wave = 0
	current_spawn_index = 0
	spawn_next_enemy()

func spawn_next_enemy():
	if enemies_spawned_in_wave < enemies_to_spawn:
		var spawn_position = get_spawn_position()
		var enemy_type = get_enemy_type_for_level()
		
		if enemy_type < enemy_scenes.size():
			var enemy_instance = enemy_scenes[enemy_type].instantiate()
			enemy_instance.global_position = spawn_position
			add_child(enemy_instance)
			
			enemies_spawned_in_wave += 1
			spawn_timer.start(spawn_delay)
		else:
			push_error("Tipo de enemigo inválido: ", enemy_type)
	else:
		wave_count += 1
		print("Oleada ", wave_count, " completada")
		
		if wave_count < max_waves:
			if is_instance_valid(wave_timer):
				wave_timer.start(3.0)
			else:
				await get_tree().create_timer(3.0).timeout
				start_next_wave()
		else:
			print("Todas las oleadas completadas!")

func start_next_wave():
	enemies_to_spawn += 1
	spawn_delay = max(0.3, spawn_delay - 0.5)
	start_spawn_cycle()

func get_spawn_position() -> Vector2:
	var viewport_size = get_viewport().get_visible_rect().size
	var margin = 1
	
	match spawn_positions[current_spawn_index]:
		"top":
			return Vector2(viewport_size.x + margin, randf_range(margin, viewport_size.y - margin))
		"right":
			return Vector2(viewport_size.x + margin, randf_range(margin, viewport_size.y - margin))
		"bottom":
			return Vector2(randf_range(margin, viewport_size.x - margin), viewport_size.y + margin)
		"left":
			return Vector2(-margin, randf_range(margin, viewport_size.y - margin))
	
	return Vector2(viewport_size.x / 2, -margin)

func get_enemy_type_for_level() -> int:
	if enemy_scenes.is_empty():
		return 0
	
	var base_type = (current_level - 1) % enemy_scenes.size()
	var variation = randi() % min(current_level, enemy_scenes.size())
	return min(base_type + variation, enemy_scenes.size() - 1)

func change_level(new_level: int):
	if new_level <= max_level:
		current_level = new_level
		GLOBAL.current_level = current_level
		next_level_threshold = level_change_score_threshold * current_level
		
		change_background(current_level - 1)
		
		enemies_to_spawn = 4 + current_level
		spawn_delay = max(0.3, 0.8 - (current_level * 0.1))
		parallax_speed = 50 + (current_level * 10)
		
		wave_count = 0
		
		print("Nivel cambiado a: ", current_level)
		start_spawn_cycle()

func change_background(level_index: int):
	if level_index < 0 or level_index >= background_textures.size():
		push_error("Índice de nivel ", level_index, " fuera de rango. Máximo: ", background_textures.size() - 1)
		return
	
	if not is_instance_valid(background_sprite):
		push_error("background_sprite no es válido")
		return
	
	var texture = background_textures[level_index]
	if texture:
		background_sprite.texture = texture
		print("Background cambiado al nivel: ", level_index + 1)
	else:
		push_error("Textura en índice ", level_index, " es nula")

func check_score_based_changes():
	if GLOBAL.score >= next_level_threshold and current_level < max_level:
		change_level(current_level + 1)
	
	if GLOBAL.score >= next_life_threshold:
		GLOBAL.player_lives += 1
		next_life_threshold += extra_life_score
		print("¡Vida extra! Total: ", GLOBAL.player_lives)

func _on_spawn_timer_timeout():
	spawn_next_enemy()

func _on_wave_timer_timeout():
	start_next_wave()

func _on_music_bg_tree_entered() -> void:
	$Settings/MusicBG.play()

# Función para añadir rutas manualmente si es necesario
func add_background_path(path: String):
	if not background_paths.has(path):
		background_paths.append(path)
		load_background_textures()

# Función para debuggear las rutas
func print_background_paths():
	print("=== RUTAS DE BACKGROUNDS ===")
	for i in range(background_paths.size()):
		var status = "✓" if i < background_textures.size() and background_textures[i] else "✗"
		print(str(i).pad_zeros(2), ": ", status, " ", background_paths[i])

func complete_delivery(bonus: int):
	"""Completar entrega y sumar al dinero global CON GUARDADO"""
	GLOBAL.add_money_global(bonus, "entrega")
	print("🚚 Entrega - Bono añadido al dinero global: +$" + str(bonus))
	
	# GUARDADO AUTOMÁTICO DESPUÉS DE COMPLETAR ENTREGA
	GLOBAL.save_current_bucle_state()

func volver_a_cocina():
	"""Volver a la escena Cocina CON SISTEMA DE COSTOS"""
	print("🔙 Volviendo a escena Cocina...")
	
	# 1. VERIFICAR COSTOS DE BUCLE
	if not GLOBAL.pay_bucle_exit_cost("entrega"):
		mostrar_mensaje_error_entrega("❌ Dinero insuficiente para salir de Entrega")
		return
	
	if not GLOBAL.pay_bucle_entry_cost("cocina"):
		mostrar_mensaje_error_entrega("❌ Dinero insuficiente para entrar a Cocina")
		return
	
	print("🎫 Costos de bucle pagados exitosamente")
	
	# 2. GUARDADO AUTOMÁTICO DEL BUCLE ENTREGA
	var datos_entrega = obtener_datos_entrega()
	GLOBAL.set_datos_entrega(datos_entrega)
	GLOBAL.save_current_bucle_state()
	
	# 3. Cargar escena de cocina
	var escena_cocina = "res://Resource/scenes/Cocina/Niveles/Nivel1.tscn"
	if ResourceLoader.exists(escena_cocina):
		get_tree().change_scene_to_file(escena_cocina)
	else:
		print("❌ No se encuentra la escena cocina: ", escena_cocina)

func obtener_datos_entrega() -> Dictionary:
	"""Obtener datos actuales del bucle entrega"""
	return {
		"score": GLOBAL.score,
		"player_lives": GLOBAL.player_lives,
		"current_level": GLOBAL.current_level,
		"timestamp": Time.get_unix_time_from_system()
	}

func mostrar_mensaje_error_entrega(mensaje: String):
	"""Mostrar mensaje de error en el bucle entrega"""
	print("❌ " + mensaje)
	# Aquí puedes añadir lógica para mostrar el mensaje en pantalla

func show_total_money():
	"""Mostrar dinero total acumulado"""
	var total = GLOBAL.get_global_money()
	print("💰 DINERO TOTAL ACUMULADO: $" + str(total))
	
	# También mostrar en pantalla si es necesario
	var money_label = get_node_or_null("MoneyLabel")
	if money_label:
		money_label.text = "TOTAL: $" + str(total)
