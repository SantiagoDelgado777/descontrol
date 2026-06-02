extends Area3D
class_name Target

@export var destination: NodePath
@export var custom_sound: AudioStream
@export var subtitle_sound: AudioStream

# NUEVAS VARIABLES PARA MÚLTIPLES ENEMIGOS
@export_category("Enemy Spawn Settings")
@export var enemy_scenes: Array[PackedScene] = []  # Array de escenas de enemigos
@export var enemy_spawn_points: Array[NodePath] = []  # Array de puntos de spawn
@export var spawn_delays: Array[float] = []  # Delays entre spawns
@export var max_enemies_at_once: int = 5  # Máximo de enemigos simultáneos

# NUEVAS VARIABLES PARA CONTROLAR EL BOOST DESDE EL INSPECTOR
@export_category("Speed Boost Settings")
@export var enable_speed_boost: bool = true  # Activar/desactivar boost
@export var speed_boost: float = 0.1
@export var boost_duration: float = 10.0

# PROPIEDADES DE REUTILIZACIÓN
@export_category("Teleport Settings")
@export var reusable: bool = true
@export var reactivation_time: float = 5.0

# ========== NUEVAS VARIABLES PARA TELETRANSPORTE DE ENEMIGOS ==========
@export_category("Enemy Teleport Settings")
@export var teleport_enemies: bool = true  # Si el portal afecta a enemigos
@export var enemy_teleport_destination: NodePath  # Destino específico para enemigos (opcional)
@export var teleport_enemy_types: Array[String] = []  # Tipos de enemigos que puede teletransportar (vacío = todos)
@export var teleport_window_duration: float = 1.0  # Ventana de 1 segundo para que entren entidades
@export var max_entities_per_window: int = 10  # Límite máximo de entidades (seguridad)

# ========== VARIABLES PARA TELETRANSPORTE SIMULTÁNEO ==========
var teleport_window_active: bool = false
var teleport_window_timer: float = 0.0
var entities_to_teleport: Array[Node3D] = []  # Todas las entidades que se teletransportarán
var entities_teleported_in_window: Array[Node3D] = []  # Controlar duplicados
var window_teleport_count: int = 0

# Variables existentes
var destination_node: Node3D
var enemy_teleport_destination_node: Node3D
var enemy_spawn_nodes: Array[Node3D] = []
var current_enemies: Array[Node3D] = []  # Track de enemigos activos
var is_teleporting: bool = false

@export_category("Portal Rotation Settings")
@export var rotate_portal: bool = true  # Activar/desactivar rotación
@export var portal_rotation_speed: float = 90.0  # Grados por segundo (360° en 4 segundos)
@export var rotation_axis: Vector3 = Vector3.UP  # Eje de rotación (UP = Y, RIGHT = X, BACK = Z)

@onready var animeteleport = $AnimationPlayer
@onready var audio_player = $AudioStreamPlayer3D
@onready var hologram_sprite = $AnimatedSprite2D
@onready var collision_shape = $CollisionShape3D
@onready var anime_portal = $AnimatedSprite3D
@export var target_id: int = 1

@export_category("Portal Image Rotation")
@export var rotate_sprite_image: bool = true  # Activar/desactivar rotación de la imagen
@export var image_rotation_speed: float = 90.0  # Grados por segundo (360° en 4 segundos)
@export var rotation_direction: int = 1  # 1 = horario, -1 = antihorario

# ========== SEÑALES ==========
signal teleport_window_started(duration: float)
signal teleport_window_ended(entities_count: int)
signal entity_teleported(entity: Node3D)

func _ready():
	$AnimatedSprite3D.play("default")
	add_to_group("targets")
	
	# Configurar destinos
	destination_node = get_node(destination)
	
	if not enemy_teleport_destination.is_empty():
		enemy_teleport_destination_node = get_node(enemy_teleport_destination)
	else:
		enemy_teleport_destination_node = destination_node  # Usar el mismo destino que el jugador
	
	# Convertir los NodePaths a nodos reales
	for spawn_point in enemy_spawn_points:
		if spawn_point:
			var spawn_node = get_node(spawn_point)
			if spawn_node:
				enemy_spawn_nodes.append(spawn_node)
	
	# Asegurar que los arrays tengan la misma longitud
	adjust_array_sizes()
	
	connect("body_entered", Callable(self, "_on_body_entered"))
	
	if custom_sound:
		audio_player.stream = custom_sound
	
	# Asegurarse de que el holograma esté oculto al inicio
	hologram_sprite.hide()
	hologram_sprite.stop()
	
	# DEBUG: Verificar configuración de sonido
	if audio_player:
		if audio_player.stream:
			print("✅ Target - Sonido cargado: ", audio_player.stream.resource_path)
		else:
			print("❌ Target - AudioStreamPlayer3D no tiene stream asignado")

func _process(delta):
	if rotate_sprite_image and anime_portal:
		# Rotación de la imagen del sprite
		anime_portal.rotation.z += rotation_direction * deg_to_rad(image_rotation_speed * delta)
		anime_portal.rotation.z = fmod(anime_portal.rotation.z, TAU)
	
	# Manejar la ventana de teletransporte activa
	if teleport_window_active:
		teleport_window_timer -= delta
		
		# Verificar si la ventana terminó
		if teleport_window_timer <= 0:
			finalize_teleport_window()

# NUEVA FUNCIÓN: Ajustar tamaños de arrays para que coincidan
func adjust_array_sizes():
	var max_size = max(enemy_scenes.size(), enemy_spawn_nodes.size(), spawn_delays.size())
	
	# Expandir arrays más pequeños
	while enemy_scenes.size() < max_size:
		enemy_scenes.append(null)
	
	while spawn_delays.size() < max_size:
		spawn_delays.append(0.0)

# ========== FUNCIÓN PRINCIPAL MODIFICADA ==========
func _on_body_entered(body):
	if is_teleporting:
		return
	
	# Si no hay ventana activa, iniciar una
	if not teleport_window_active:
		start_teleport_window()
	
	# Si la ventana está activa, procesar la entidad
	if teleport_window_active:
		queue_entity_for_teleport(body)

# ========== NUEVAS FUNCIONES PARA TELETRANSPORTE SIMULTÁNEO ==========

func start_teleport_window():
	"""Inicia la ventana donde las entidades pueden entrar al portal"""
	teleport_window_active = true
	teleport_window_timer = teleport_window_duration
	window_teleport_count = 0
	entities_to_teleport.clear()
	entities_teleported_in_window.clear()
	
	print("🚪 VENTANA DE TELETRANSPORTE INICIADA - Duración: ", teleport_window_duration, "s")
	print("   Las entidades pueden entrar durante ", teleport_window_duration, " segundos")
	
	# Reproducir animación de apertura
	if animeteleport.has_animation("teleport_open"):
		animeteleport.play("teleport_open")
	else:
		animeteleport.play("teleport")
	
	# Efecto visual simple con el sprite del portal
	if anime_portal:
		var tween = create_tween()
		tween.tween_property(anime_portal, "modulate", Color(1.5, 1.5, 1.5, 1.0), 0.2)
	
	teleport_window_started.emit(teleport_window_duration)

func queue_entity_for_teleport(entity: Node3D):
	"""Encola una entidad para ser teletransportada al final de la ventana"""
	
	# Verificar límite de seguridad
	if window_teleport_count >= max_entities_per_window:
		print("⚠️ Límite de entidades alcanzado: ", max_entities_per_window)
		return
	
	# Verificar si ya fue encolada en esta ventana
	if entity in entities_teleported_in_window:
		return
	
	# Verificar si la entidad está permitida
	if not is_entity_allowed(entity):
		return
	
	# Añadir a la lista de entidades a teletransportar
	entities_to_teleport.append(entity)
	entities_teleported_in_window.append(entity)
	window_teleport_count += 1
	
	# Mostrar qué tipo de entidad se encoló
	var entity_type = "Jugador" if entity.is_in_group("Player") else "Enemigo"
	print("📥 ", entity_type, " encolado: ", entity.name, " | Total: ", window_teleport_count, "/", max_entities_per_window)
	
	# EFECTO VISUAL SIMPLE: Hacer parpadear a la entidad
	blink_entity(entity)

func is_entity_allowed(entity: Node3D) -> bool:
	"""Verifica si la entidad puede ser teletransportada"""
	
	# Jugador siempre permitido
	if entity.is_in_group("Player"):
		return true
	
	# Enemigos según configuración
	if entity.is_in_group("Enemigo") or (entity.has_method("is_enemy") and entity.is_enemy()):
		if not teleport_enemies:
			return false
		return is_enemy_type_allowed(entity)
	
	return false

func is_enemy_type_allowed(enemy: Node3D) -> bool:
	"""Verifica si el tipo de enemigo puede ser teletransportado"""
	if teleport_enemy_types.is_empty():
		return true  # Si la lista está vacía, todos son permitidos
	
	var enemy_type = "unknown"
	
	# Intentar obtener el tipo del enemigo
	if enemy.has_method("get_enemy_type"):
		enemy_type = enemy.get_enemy_type()
	elif enemy.has("enemy_type"):
		enemy_type = enemy.enemy_type
	
	return enemy_type in teleport_enemy_types

func blink_entity(entity: Node3D):
	"""Hace parpadear a una entidad (efecto visual simple)"""
	if entity.has_method("modulate") and entity.has_method("set_modulate"):
		# Para entidades con propiedad modulate (como sprites)
		var original_modulate = entity.modulate
		var tween = create_tween()
		tween.tween_property(entity, "modulate", Color(1, 1, 1, 0.5), 0.1)
		tween.tween_property(entity, "modulate", original_modulate, 0.1)
	elif entity.has_node("AnimatedSprite3D"):
		# Para enemigos con sprite
		var sprite = entity.get_node("AnimatedSprite3D")
		if sprite:
			var original_modulate = sprite.modulate
			var tween = create_tween()
			tween.tween_property(sprite, "modulate", Color(1, 1, 1, 0.5), 0.1)
			tween.tween_property(sprite, "modulate", original_modulate, 0.1)

func finalize_teleport_window():
	"""FINALIZA LA VENTANA Y TELETRANSPORTA TODAS LAS ENTIDADES SIMULTÁNEAMENTE"""
	
	print("🚪 VENTANA DE TELETRANSPORTE FINALIZADA")
	print("========================================")
	print("🎯 Teletransportando ", entities_to_teleport.size(), " entidades SIMULTÁNEAMENTE")
	
	teleport_window_active = false
	is_teleporting = true  # Bloquear nuevas entradas
	
	# DESACTIVAR COLISIÓN inmediatamente
	collision_shape.set_deferred("disabled", true)
	
	# Reproducir animación de teletransporte
	animeteleport.play("teleport")
	
	# Reproducir sonido si existe
	if custom_sound:
		audio_player.stream = custom_sound
		audio_player.play()
		await audio_player.finished
	else:
		# Si no hay sonido, esperar un momento
		await get_tree().create_timer(0.5).timeout
	
	# ===== PASO 1: TODAS LAS ENTIDADES DESAPARECEN AL MISMO TIEMPO =====
	print("✨ FASE 1: Desaparición simultánea")
	for entity in entities_to_teleport:
		# EFECTO VISUAL: Ocultar la entidad
		set_entity_visible(entity, false)
	
	# Pausa dramática - TODOS en el limbo
	await get_tree().create_timer(0.3).timeout
	
	# ===== PASO 2: TODAS LAS ENTIDADES APARECEN AL MISMO TIEMPO =====
	print("✨ FASE 2: Aparición simultánea")
	for entity in entities_to_teleport:
		# Obtener destino según tipo
		var dest = get_destination_for_entity(entity)
		
		# TELETRANSPORTAR!
		entity.global_transform.origin = dest.global_transform.origin
		
		# EFECTO VISUAL: Mostrar la entidad
		set_entity_visible(entity, true)
		
		# Aplicar boost de velocidad si es jugador y está habilitado
		if entity.is_in_group("Player") and enable_speed_boost:
			apply_speed_boost(entity)
		
		# Rotar enemigos hacia el jugador (opcional)
		if not entity.is_in_group("Player"):
			rotate_enemy_towards_player(entity)
		
		# Emitir señal
		entity_teleported.emit(entity)
	
	print("✅ TODAS LAS ENTIDADES TELETRANSPORTADAS SIMULTÁNEAMENTE - Total: ", entities_to_teleport.size())
	print("========================================")
	
	# Limpiar enemigos anteriores si existen
	cleanup_previous_enemies()
	
	# Mostrar subtítulos según el target_id con animación del holograma
	# (solo si el jugador fue teletransportado)
	if has_player_in_entities():
		await show_teleport_subtitle()
	
	# Spawnear múltiples enemigos si están configurados
	if enemy_scenes.size() > 0 and enemy_spawn_nodes.size() > 0:
		var player = get_tree().get_first_node_in_group("Player")
		if player:
			await spawn_multiple_enemies(player)
	
	# Restaurar color normal del portal
	if anime_portal:
		var tween = create_tween()
		tween.tween_property(anime_portal, "modulate", Color.WHITE, 0.3)
	
	teleport_window_ended.emit(entities_to_teleport.size())
	
	# Limpiar lista
	entities_to_teleport.clear()
	
	# --- SISTEMA DE REACTIVACIÓN ---
	if reusable:
		print("Target ", target_id, ": Esperando ", reactivation_time, " segundos para reactivar...")
		await get_tree().create_timer(reactivation_time).timeout
		
		# Reactivar colisión
		collision_shape.set_deferred("disabled", false)
		
		# Restaurar apariencia
		$AnimatedSprite3D.modulate = Color(1, 1, 1, 1)
		
		is_teleporting = false
		print("✅ Target ", target_id, " reactivado")
	else:
		# Si no es reutilizable, eliminar después de un momento
		await get_tree().create_timer(1.0).timeout
		queue_free()

func set_entity_visible(entity: Node3D, visible: bool):
	"""Hace visible o invisible una entidad de forma simple"""
	if entity.has_method("set_visible"):
		entity.set_visible(visible)
	elif entity.has_method("hide") and entity.has_method("show"):
		if visible:
			entity.show()
		else:
			entity.hide()
	elif entity.has_node("AnimatedSprite3D"):
		var sprite = entity.get_node("AnimatedSprite3D")
		if sprite:
			if visible:
				sprite.show()
			else:
				sprite.hide()
	elif entity.has_node("MeshInstance3D"):
		var mesh = entity.get_node("MeshInstance3D")
		if mesh:
			if visible:
				mesh.show()
			else:
				mesh.hide()

func get_destination_for_entity(entity: Node3D) -> Node3D:
	"""Obtiene el destino según el tipo de entidad"""
	
	if entity.is_in_group("Player"):
		return destination_node
	else:
		# Para enemigos, usar destino específico si existe
		if enemy_teleport_destination_node:
			return enemy_teleport_destination_node
		else:
			return destination_node  # Mismo destino que jugador

func has_player_in_entities() -> bool:
	"""Verifica si el jugador está en la lista de entidades a teletransportar"""
	for entity in entities_to_teleport:
		if entity.is_in_group("Player"):
			return true
	return false

func rotate_enemy_towards_player(enemy: Node3D):
	"""Rota al enemigo para que mire al jugador"""
	var player = get_tree().get_first_node_in_group("Player")
	if player and enemy.has_method("look_at"):
		enemy.look_at(player.global_position, Vector3.UP)

# ========== FUNCIONES DE SPAWN DE ENEMIGOS (SIN CAMBIOS) ==========

func spawn_multiple_enemies(player):
	print("Spawneando ", enemy_scenes.size(), " enemigos...")
	
	for i in range(enemy_scenes.size()):
		# Verificar si no hemos alcanzado el máximo de enemigos
		if current_enemies.size() >= max_enemies_at_once:
			print("Límite máximo de enemigos alcanzado: ", max_enemies_at_once)
			break
		
		var enemy_scene = enemy_scenes[i]
		var spawn_node = enemy_spawn_nodes[i] if i < enemy_spawn_nodes.size() else enemy_spawn_nodes[0]
		var delay = spawn_delays[i] if i < spawn_delays.size() else 0.0
		
		if enemy_scene and spawn_node:
			# Aplicar delay si está configurado
			if delay > 0:
				await get_tree().create_timer(delay).timeout
			
			spawn_single_enemy(enemy_scene, spawn_node, player, i)
	
	print("Spawneo completado. Enemigos activos: ", current_enemies.size())

func spawn_single_enemy(enemy_scene: PackedScene, spawn_node: Node3D, player: Node3D, enemy_index: int):
	var enemy_instance = enemy_scene.instantiate()
	get_tree().current_scene.add_child(enemy_instance)
	enemy_instance.global_transform.origin = spawn_node.global_transform.origin
	
	# Configurar target (jugador)
	if enemy_instance.has_method("set_target"):
		enemy_instance.set_target(player)
	
	# Asignar ID de enemigo
	if enemy_instance.has_method("set_enemy_id"):
		enemy_instance.set_enemy_id(target_id * 10 + enemy_index)  # ID único
	
	# Conectar señal para remover de la lista cuando muera
	if enemy_instance.has_method("died") or enemy_instance.has_signal("died"):
		# Si el enemigo tiene una señal de muerte, conectar a ella
		enemy_instance.connect("died", Callable(self, "_on_enemy_died").bind(enemy_instance))
	else:
		# Si no, verificar periódicamente
		start_enemy_tracking(enemy_instance)
	
	# Añadir a la lista de enemigos activos
	current_enemies.append(enemy_instance)
	
	print("Enemigo spawneado en: ", spawn_node.name, " (Index: ", enemy_index, ")")

func cleanup_previous_enemies():
	for enemy in current_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	current_enemies.clear()

func _on_enemy_died(enemy: Node3D):
	if enemy in current_enemies:
		current_enemies.erase(enemy)
		print("Enemigo removido de la lista. Enemigos restantes: ", current_enemies.size())

func start_enemy_tracking(enemy: Node3D):
	var timer = Timer.new()
	timer.wait_time = 1.0  # Verificar cada segundo
	timer.timeout.connect(_check_enemy_status.bind(enemy, timer))
	add_child(timer)
	timer.start()

func _check_enemy_status(enemy: Node3D, timer: Timer):
	if not is_instance_valid(enemy):
		# El enemigo fue eliminado
		_on_enemy_died(enemy)
		timer.stop()
		timer.queue_free()
	elif enemy.has_method("is_dead") and enemy.is_dead():
		# El enemigo está muerto
		_on_enemy_died(enemy)
		timer.stop()
		timer.queue_free()

# ========== FUNCIONES DE HOLOGRAMA Y SUBTÍTULOS (SIN CAMBIOS) ==========

func show_teleport_subtitle():
	match target_id:
		1:
			# PRIMERA APARICIÓN DEL HOLOGRAMA
			show_hologram_animation()
			SubtitleManager.display("DEV: ¿Otro más? Bienvenido al ciclo infinito.", 4.0, subtitle_sound)
			await get_tree().create_timer(4.5).timeout
			
			SubtitleManager.display("DEV: Aquí no hay salida, solo deadlines eternos.", 4.0)
			await get_tree().create_timer(4.5).timeout
			
			hide_hologram_animation()
			await get_tree().create_timer(1.0).timeout  # Pausa antes del siguiente
			
		2:
			# SEGUNDA APARICIÓN DEL HOLOGRAMA
			show_hologram_animation()
			SubtitleManager.display("DEV: Veo que encontraste el cubo de Excel.", 4.0, subtitle_sound)
			await get_tree().create_timer(4.5).timeout
			
			SubtitleManager.display("DEV: Las balas son tu escudo... literalmente.", 4.0)
			await get_tree().create_timer(4.5).timeout
			
			hide_hologram_animation()
			await get_tree().create_timer(1.0).timeout
			
			# Diálogo del cubo Excel
			SubtitleManager.display("CUBO EXCEL: RECURSO: BALAS/ESCUDO - VARIABLE: PROTECCIÓN_LABORAL", 5.0)
			await get_tree().create_timer(5.5).timeout
			SubtitleManager.display("CUBO EXCEL: ADVERTENCIA: Cuando PROTECCIÓN_LABORAL = 0, recibirás daño directo.", 6.0)
			
		3:
			# TERCERA APARICIÓN DEL HOLOGRAMA
			show_hologram_animation()
			SubtitleManager.display("DEV: Tu primer enemigo... un error tipico de windows.", 4.0, subtitle_sound)
			await get_tree().create_timer(4.5).timeout
			
			SubtitleManager.display("DEV: Los puritanos de Linux no pueden lidear con esto", 5.0)
			await get_tree().create_timer(5.5).timeout
			
			hide_hologram_animation()
			
			# Diálogo del enemigo
			await get_tree().create_timer(1.0).timeout
			SubtitleManager.display("ENEMIGO: REQUISITO: 10 AÑOS DE EXPERIENCIA EN GODOT 3.0...", 5.0)
			
		4:
			# CUARTA APARICIÓN DEL HOLOGRAMA
			show_hologram_animation()
			SubtitleManager.display("HOLOGRAMA: Ahora el departamento de RRHH...", 3.0, subtitle_sound)
			await get_tree().create_timer(3.5).timeout
			
			SubtitleManager.display("HOLOGRAMA: Siempre encuentran una excusa para descartar CVs.", 4.0)
			await get_tree().create_timer(4.5).timeout
			
			hide_hologram_animation()
			
			await get_tree().create_timer(1.0).timeout
			SubtitleManager.display("ENEMIGO: LA EMPRESA HA DESCARTADO TU CV. NO CUMPLES CON EL PERFIL.", 5.0)
			
		5:
			# QUINTA APARICIÓN - CURRICULUM
			show_hologram_animation()
			SubtitleManager.display("HOLOGRAMA: Este es mi curriculum... patético, ¿verdad?", 4.0, subtitle_sound)
			await get_tree().create_timer(4.5).timeout
			
			SubtitleManager.display("HOLOGRAMA: Tutoriales de YouTube y proyectos abandonados. Mi vida.", 5.0)
			await get_tree().create_timer(5.5).timeout
			
			hide_hologram_animation()
			
			await get_tree().create_timer(1.0).timeout
			SubtitleManager.display("CURRICULUM: FORMACIÓN: Tutoriales de YouTube. EXPERIENCIA: Proyectos abandonados (37)", 7.0)

func show_hologram_animation():
	# Mostrar y animar el holograma
	print("Holograma apareciendo en target_id: ", target_id)
	hologram_sprite.show()
	hologram_sprite.play("talk")
	
	# Efecto de aparición suave
	var tween = create_tween()
	tween.tween_property(hologram_sprite, "modulate", Color(1, 1, 1, 1), 0.5).from(Color(1, 1, 1, 0))
	
	# Efectos adicionales opcionales
	if has_node("HologramParticles"):
		$HologramParticles.emitting = true
	if has_node("HologramLight"):
		$HologramLight.visible = true

func hide_hologram_animation():
	print("Holograma desapareciendo en target_id: ", target_id)
	
	# Efecto de desvanecimiento suave
	var tween = create_tween()
	tween.tween_property(hologram_sprite, "modulate", Color(1, 1, 1, 0), 0.5)
	await tween.finished
	
	# Reproducir animación de desaparición si existe
	if hologram_sprite.sprite_frames and hologram_sprite.sprite_frames.has_animation("disappear"):
		hologram_sprite.play("disappear")
		await hologram_sprite.animation_finished
	else:
		# Si no hay animación de desaparición, simplemente ocultar
		hologram_sprite.hide()
	
	hologram_sprite.stop()
	
	# Apagar efectos adicionales
	if has_node("HologramParticles"):
		$HologramParticles.emitting = false
	if has_node("HologramLight"):
		$HologramLight.visible = false

# ========== FUNCIONES DE BOOST DE VELOCIDAD (SIN CAMBIOS) ==========

func apply_speed_boost(player):
	if not enable_speed_boost:
		print("Boost de velocidad desactivado para este target")
		return
	
	if player.has_method("get_speed") and player.has_method("set_speed"):
		var original_speed = player.get_speed()
		var boosted_speed = original_speed + speed_boost
		player.set_speed(boosted_speed)
		
		SubtitleManager.display("SISTEMA: Boost de velocidad activado: +" + str(speed_boost) + " por " + str(boost_duration) + "s", 3.0)
		
		var timer = Timer.new()
		timer.wait_time = boost_duration
		timer.one_shot = true
		timer.timeout.connect(_restore_speed.bind(player, original_speed))
		add_child(timer)
		timer.start()
		
		print("Velocidad aumentada de ", original_speed, " a ", boosted_speed, " por ", boost_duration, " segundos")
		
	elif player.has_method("add_speed_boost"):
		player.add_speed_boost(speed_boost, boost_duration)
		SubtitleManager.display("SISTEMA: Boost de velocidad activado", 3.0)
	
	elif player.has_node("StatusEffects"):
		var status_effects = player.get_node("StatusEffects")
		if status_effects.has_method("add_speed_boost"):
			status_effects.add_speed_boost(speed_boost, boost_duration)
			SubtitleManager.display("SISTEMA: Boost de velocidad activado", 3.0)

func _restore_speed(player, original_speed):
	if player and player.has_method("set_speed"):
		player.set_speed(original_speed)
		SubtitleManager.display("SISTEMA: Boost de velocidad finalizado", 2.0)
		print("Velocidad restaurada a: ", original_speed)

# ========== FUNCIONES DE UTILIDAD (SIN CAMBIOS) ==========

# FUNCIONES OBSOLETAS - MANTENIDAS POR COMPATIBILIDAD
func spawn_enemy(player):
	# Función mantenida por compatibilidad, usa el nuevo sistema
	if enemy_scenes.size() > 0 and enemy_spawn_nodes.size() > 0:
		spawn_single_enemy(enemy_scenes[0], enemy_spawn_nodes[0], player, 0)

func set_custom_sound(new_sound: AudioStream):
	custom_sound = new_sound
	if audio_player:
		audio_player.stream = new_sound

func get_custom_sound() -> AudioStream:
	return custom_sound

func set_subtitle_sound(new_sound: AudioStream):
	subtitle_sound = new_sound

func get_subtitle_sound() -> AudioStream:
	return subtitle_sound

# NUEVAS FUNCIONES PARA CONTROLAR EL BOOST EN TIEMPO DE EJECUCIÓN
func enable_boost():
	enable_speed_boost = true
	print("Boost de velocidad habilitado para este target")

func disable_boost():
	enable_speed_boost = false
	print("Boost de velocidad deshabilitado para este target")

func set_boost_parameters(boost_amount: float, duration: float):
	speed_boost = boost_amount
	boost_duration = duration
	print("Parámetros de boost actualizados: Cantidad=", speed_boost, ", Duración=", boost_duration)

# NUEVAS FUNCIONES PARA MANEJAR MÚLTIPLES ENEMIGOS
func add_enemy_spawn(enemy_scene: PackedScene, spawn_point: NodePath, delay: float = 0.0):
	enemy_scenes.append(enemy_scene)
	enemy_spawn_points.append(spawn_point)
	spawn_delays.append(delay)
	adjust_array_sizes()

func remove_enemy_spawn(index: int):
	if index < enemy_scenes.size():
		enemy_scenes.remove_at(index)
	if index < enemy_spawn_points.size():
		enemy_spawn_points.remove_at(index)
	if index < spawn_delays.size():
		spawn_delays.remove_at(index)

func clear_all_enemy_spawns():
	enemy_scenes.clear()
	enemy_spawn_points.clear()
	spawn_delays.clear()
	current_enemies.clear()

func get_active_enemies_count() -> int:
	return current_enemies.size()

func get_max_enemies_limit() -> int:
	return max_enemies_at_once

func set_max_enemies_limit(limit: int):
	max_enemies_at_once = limit
