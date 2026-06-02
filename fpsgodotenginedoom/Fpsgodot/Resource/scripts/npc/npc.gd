extends Node3D
class_name NPC

@onready var animation = $AnimatedSprite3D
@onready var collision = $Area3D/CollisionShape3D
@onready var interaction_area = $InteractionArea
@onready var audio_player = $AudioStreamPlayer3D

# Señales
signal interacted(npc_name: String)
signal animation_changed(animation_name: String)

# Variables
@export var npc_name: String = "NPC"
@export var interaction_distance: float = 2.0
@export var animation_speed_multiplier: float = 1.5
@export var return_to_idle_after_release: bool = true
@export var hold_to_continue: bool = true

# 🔥 VARIABLES DE SONIDO (YA NO NECESITAS animation_sound)
@export var sound_loop: bool = true
@export var sound_fade_out_time: float = 0.5
@export var sound_pitch_multiplier: float = 1.0

var player_in_range: bool = false
var is_playing: bool = false
var is_holding: bool = false
var press_count: int = 0
var last_press_time: float = 0.0
var quick_press_threshold: float = 0.3
var original_speed: float = 1.0
var animation_progress: float = 0.0
var animation_length: float = 0.0

# Variables de control de sonido
var current_tween: Tween = null
var is_sound_playing: bool = false
var original_pitch: float = 1.0

func _ready():
	setup_interaction_area()
	initialize_animation()
	original_speed = animation.speed_scale if animation else 1.0
	
	# 🔥 CONFIGURAR AUDIO PLAYER - USAR EL STREAM QUE YA TIENE
	if audio_player:
		original_pitch = audio_player.pitch_scale
		print("🔊 AudioStreamPlayer3D encontrado")
		if audio_player.stream:
			print("🔊 Sonido ya asignado: ", audio_player.stream.resource_path)
		else:
			print("⚠️ AudioStreamPlayer3D no tiene sonido asignado")
		
		audio_player.finished.connect(_on_sound_finished)
	else:
		print("⚠️ No se encontró AudioStreamPlayer3D")
	
	# Obtener duración de la animación "play"
	if animation and animation.sprite_frames and animation.sprite_frames.has_animation("play"):
		var frames = animation.sprite_frames.get_frame_count("play")
		var fps = animation.sprite_frames.get_animation_speed("play")
		if fps > 0:
			animation_length = frames / fps
		else:
			animation_length = 1.0
	
	print("✅ NPC listo: ", npc_name)

func setup_interaction_area():
	if interaction_area:
		interaction_area.body_entered.connect(_on_body_entered)
		interaction_area.body_exited.connect(_on_body_exited)
		interaction_area.area_entered.connect(_on_area_entered)
		interaction_area.area_exited.connect(_on_area_exited)
	else:
		var area = get_node_or_null("Area3D")
		if area:
			area.body_entered.connect(_on_body_entered)
			area.body_exited.connect(_on_body_exited)
			area.area_entered.connect(_on_area_entered)
			area.area_exited.connect(_on_area_exited)

func initialize_animation():
	if animation:
		if animation.sprite_frames and animation.sprite_frames.has_animation("idle"):
			animation.play("idle")
		else:
			var animations = animation.sprite_frames.get_animation_names()
			if animations.size() > 0:
				animation.play(animations[0])

# ===== DETECCIÓN DE COLISIONES =====

func _on_body_entered(body):
	if body.is_in_group("Player"):
		player_in_range = true
		show_interaction_prompt(true)
		print("🔔 NPC: Jugador cerca")

func _on_body_exited(body):
	if body.is_in_group("Player"):
		player_in_range = false
		show_interaction_prompt(false)
		print("🔔 NPC: Jugador se alejó")
		
		if is_holding:
			stop_animation_on_release()

func _on_area_entered(area):
	if area.get_parent() and area.get_parent().is_in_group("Player"):
		player_in_range = true
		show_interaction_prompt(true)
		print("🔔 NPC: Jugador cerca (área)")

func _on_area_exited(area):
	if area.get_parent() and area.get_parent().is_in_group("Player"):
		player_in_range = false
		show_interaction_prompt(false)
		print("🔔 NPC: Jugador se alejó (área)")
		
		if is_holding:
			stop_animation_on_release()

# ===== INTERACCIÓN CON TECLA E =====

func interact():
	"""Método llamado cuando el jugador presiona E"""
	
	if not player_in_range:
		print("⚠️ NPC: Jugador no está cerca para interactuar")
		return false
	
	var current_time = Time.get_ticks_msec() / 1000.0
	
	# Detectar presión rápida
	if current_time - last_press_time < quick_press_threshold:
		press_count += 1
		print("⚡ Presión rápida! Contador: ", press_count)
		
		var speed = original_speed + (press_count * 0.3)
		speed = min(speed, 3.0)
		
		if is_playing:
			animation.speed_scale = speed
			update_sound_pitch(speed / original_speed)
			print("🎬 Velocidad aumentada a: ", speed, " | Tono: ", audio_player.pitch_scale if audio_player else "N/A")
	else:
		press_count = 1
	
	last_press_time = current_time
	
	if hold_to_continue:
		is_holding = true
	
	if not is_playing:
		play_animation()
	else:
		if hold_to_continue:
			pass
		else:
			stop_animation()
	
	interacted.emit(npc_name)
	return true

func interact_released():
	"""Método llamado cuando se suelta la tecla E"""
	if not hold_to_continue:
		return
	
	if not player_in_range:
		return
	
	print("🖱️ Tecla E soltada")
	is_holding = false
	
	if is_playing:
		stop_animation_on_release()

# ===== CONTROL DE ANIMACIÓN =====

func play_animation():
	"""Reproduce la animación 'play' desde el principio o donde estaba"""
	if not animation:
		return false
	
	if not animation.sprite_frames or not animation.sprite_frames.has_animation("play"):
		print("⚠️ NPC: No se encontró animación 'play'")
		return false
	
	# Resetear velocidad
	animation.speed_scale = original_speed
	update_sound_pitch(1.0)
	
	if not animation.is_playing():
		animation.play("play")
		animation.frame = animation_progress
	else:
		animation.play("play")
		animation_progress = 0.0
	
	is_playing = true
	animation_changed.emit("play")
	
	# 🔥 INICIAR SONIDO
	start_sound()
	
	print("🎬 NPC: Animación 'play' iniciada")
	return true

func stop_animation_on_release():
	"""Detiene la animación y vuelve al frame inicial"""
	if not animation:
		return false
	
	animation_progress = animation.frame
	animation.stop()
	animation.speed_scale = original_speed
	
	# 🔥 DETENER SONIDO CON FADE OUT
	stop_sound_with_fade()
	
	if return_to_idle_after_release:
		if animation.sprite_frames and animation.sprite_frames.has_animation("idle"):
			animation.play("idle")
			animation_progress = 0.0
			is_playing = false
			print("🛑 NPC: Animación detenida, volviendo a 'idle'")
	else:
		is_playing = false
		print("🛑 NPC: Animación pausada en frame ", animation_progress)
	
	animation_changed.emit("idle")
	return true

func stop_animation():
	"""Detiene la animación y vuelve a idle (modo toggle)"""
	if not animation:
		return false
	
	if animation.sprite_frames and animation.sprite_frames.has_animation("idle"):
		animation.play("idle")
	else:
		animation.stop()
	
	is_playing = false
	animation_progress = 0.0
	animation_changed.emit("idle")
	
	# 🔥 DETENER SONIDO
	stop_sound()
	
	print("🛑 NPC: Animación detenida, volviendo a 'idle'")
	return true

# ===== CONTROL DE SONIDO =====

func start_sound():
	"""Inicia la reproducción del sonido de la animación"""
	if not audio_player:
		print("⚠️ NPC: No hay audio_player")
		return
	
	if not audio_player.stream:
		print("⚠️ NPC: audio_player no tiene stream asignado")
		return
	
	# Detener cualquier fade out en progreso
	if current_tween:
		current_tween.kill()
		current_tween = null
	
	# Configurar el sonido
	audio_player.pitch_scale = original_pitch
	audio_player.volume_db = 0.0  # Resetear volumen
	
	if sound_loop:
		# Para loop, desconectamos la señal anterior si existe
		if audio_player.finished.is_connected(_restart_sound):
			audio_player.finished.disconnect(_restart_sound)
		audio_player.finished.connect(_restart_sound)
		audio_player.play()
		is_sound_playing = true
		print("🔊 Sonido iniciado (loop)")
	else:
		audio_player.play()
		is_sound_playing = true
		print("🔊 Sonido iniciado (one-shot)")

func stop_sound():
	"""Detiene el sonido inmediatamente"""
	if not audio_player:
		return
	
	if current_tween:
		current_tween.kill()
		current_tween = null
	
	if sound_loop and audio_player.finished.is_connected(_restart_sound):
		audio_player.finished.disconnect(_restart_sound)
	
	audio_player.stop()
	is_sound_playing = false
	print("🔊 Sonido detenido")

func stop_sound_with_fade():
	"""Detiene el sonido con efecto de fade out"""
	if not audio_player or not is_sound_playing:
		return
	
	if current_tween:
		current_tween.kill()
	
	# Crear tween para fade out
	current_tween = create_tween()
	current_tween.tween_method(_set_sound_volume, audio_player.volume_db, -80.0, sound_fade_out_time)
	current_tween.tween_callback(_stop_sound_complete)
	print("🔊 Sonido fade out iniciado - ", sound_fade_out_time, "s")

func _set_sound_volume(volume: float):
	"""Método auxiliar para el fade out"""
	if audio_player:
		audio_player.volume_db = volume

func _stop_sound_complete():
	"""Callback cuando termina el fade out"""
	if audio_player:
		if sound_loop and audio_player.finished.is_connected(_restart_sound):
			audio_player.finished.disconnect(_restart_sound)
		audio_player.stop()
		audio_player.volume_db = 0.0
		is_sound_playing = false
		
		if current_tween:
			current_tween = null
		print("🔊 Sonido detenido completamente")

func _restart_sound():
	"""Reinicia el sonido cuando termina (para loop continuo)"""
	if is_sound_playing and audio_player and audio_player.stream:
		audio_player.play()
		print("🔊 Sonido reiniciado (loop)")

func update_sound_pitch(multiplier: float):
	"""Actualiza el tono del sonido según la velocidad de la animación"""
	if not audio_player:
		return
	
	var new_pitch = original_pitch * (multiplier * sound_pitch_multiplier)
	new_pitch = clamp(new_pitch, 0.5, 2.0)
	audio_player.pitch_scale = new_pitch
	
	if is_sound_playing:
		print("🎵 Tono actualizado: ", new_pitch)

func _on_sound_finished():
	"""Callback cuando termina el sonido (si no es loop)"""
	if not sound_loop:
		is_sound_playing = false
		print("🔊 Sonido finalizado naturalmente")

# ===== UTILIDADES =====

func show_interaction_prompt(show: bool):
	"""Muestra un prompt de interacción en la UI del jugador"""
	var player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if player_ui and player_ui.has_method("show_interaction_prompt"):
		if show:
			var text = "Presiona E"
			if hold_to_continue:
				text += " (mantén para seguir)"
			else:
				text += " (alternar)"
			player_ui.show_interaction_prompt(text + " con " + npc_name)
		else:
			player_ui.hide_interaction_prompt()

func is_player_near() -> bool:
	return player_in_range

func get_animation_progress() -> float:
	if animation_length > 0:
		return animation.frame / animation_length
	return 0.0

# ===== SEÑALES GLOBALES =====

func _input(event):
	"""Manejar entrada global para detectar presión y liberación de E"""
	if event.is_action_pressed("interact") and player_in_range:
		interact()
		get_viewport().set_input_as_handled()
	
	if event.is_action_released("interact") and hold_to_continue and player_in_range:
		interact_released()
		get_viewport().set_input_as_handled()

func _exit_tree():
	"""Limpieza al salir de la escena"""
	if audio_player and is_sound_playing:
		audio_player.stop()
		if sound_loop and audio_player.finished.is_connected(_restart_sound):
			audio_player.finished.disconnect(_restart_sound)
