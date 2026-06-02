# CinematicaController.gd
extends Node3D
class_name CinematicaController

@export_category("Cinemática")
@export var cinematica_name: String = "Cinemática"
@export var auto_start: bool = false
@export var loop: bool = false

@export_category("Cámaras")
@export var cameras: Array[Camera3D] = []
@export var camera_paths: Array[Path3D] = []  # Rutas para movimiento
@export var look_targets: Array[Node3D] = []  # Objetivos a mirar

@export_category("Timing")
@export var shot_durations: Array[float] = [3.0, 2.0, 4.0]  # Duración por plano
@export var transition_time: float = 1.0

@export_category("Efectos")
@export var use_headbob_effects: bool = true
@export var camera_shake_intensity: float = 0.1
@export var use_depth_of_field: bool = false

# Referencias
var camera_manager: CameraManager
var current_shot_index: int = 0
var is_playing: bool = false
var tween: Tween

# Nodos de efectos (opcionales)
@onready var dof_node = $"../WorldEnvironment" if use_depth_of_field else null

func _ready():
	# Buscar CameraManager
	camera_manager = get_tree().get_first_node_in_group("CameraManager")
	if not camera_manager:
		camera_manager = get_parent().get_node("CameraManager") if get_parent().has_node("CameraManager") else null
	
	if auto_start:
		call_deferred("play")

func play():
	"""Inicia la secuencia cinematográfica"""
	if cameras.is_empty():
		print("❌ CinematicaController: No hay cámaras asignadas")
		return
	
	if not camera_manager:
		print("❌ CinematicaController: CameraManager no encontrado")
		return
	
	is_playing = true
	current_shot_index = 0
	
	# Configurar efectos
	setup_effects(true)
	
	# Iniciar primer plano
	play_shot(current_shot_index)

func play_shot(index: int):
	"""Reproduce un plano específico"""
	if index >= cameras.size():
		end_cinematic()
		return
	
	var camera = cameras[index]
	var duration = shot_durations[index] if index < shot_durations.size() else 3.0
	
	# Activar cámara
	camera.current = true
	
	# Transición suave si hay cámara anterior
	if index > 0:
		apply_transition(cameras[index-1], camera, transition_time)
	
	# Efectos adicionales
	if use_headbob_effects and camera_manager.headbob_manager:
		# Simular respiración/cámara en mano
		simulate_handheld_camera(camera, duration)
	
	# Mirar a objetivo si existe
	if index < look_targets.size() and look_targets[index]:
		make_camera_look_at(camera, look_targets[index])
	
	# Movimiento por path si existe
	if index < camera_paths.size() and camera_paths[index]:
		follow_path(camera, camera_paths[index], duration)
	
	# Programar siguiente plano
	await get_tree().create_timer(duration).timeout
	
	if is_playing:
		play_shot(index + 1)

func apply_transition(from_cam: Camera3D, to_cam: Camera3D, duration: float):
	"""Aplica transición entre cámaras"""
	if tween and tween.is_running():
		tween.kill()
	
	tween = create_tween()
	tween.set_parallel(true)
	
	# Crossfade de prioridades (simulado)
	tween.tween_property(from_cam, "current", false, 0.1)
	tween.tween_property(to_cam, "current", true, 0.1)

func simulate_handheld_camera(camera: Camera3D, duration: float):
	"""Simula efecto de cámara en mano (como en CoD)"""
	if not camera_manager.headbob_manager:
		return
	
	var headbob = camera_manager.headbob_manager
	var original_pos = camera.position
	
	# Pequeñas variaciones sinusoidales
	var tween_handheld = create_tween().set_loops()
	tween_handheld.tween_method(func(t):
		var offset = sin(Time.get_ticks_msec() * 0.005) * 0.01
		camera.position.x = original_pos.x + offset
	, 0.0, 1.0, duration)

func make_camera_look_at(camera: Camera3D, target: Node3D):
	"""Hace que la cámara mire a un objetivo"""
	var look_tween = create_tween()
	look_tween.tween_method(func(progress):
		var dir = (target.global_position - camera.global_position).normalized()
		camera.look_at(camera.global_position + dir, Vector3.UP)
	, 0.0, 1.0, 1.0)

func follow_path(camera: Camera3D, path: Path3D, duration: float):
	"""Hace que la cámara siga un Path3D"""
	var path_tween = create_tween()
	path_tween.tween_method(func(progress):
		var pos = path.curve.sample_baked(progress * path.curve.get_baked_length())
		camera.global_position = path.to_global(pos)
	, 0.0, 1.0, duration)

func setup_effects(enable: bool):
	"""Configura efectos visuales (DOF, etc)"""
	if dof_node and enable:
		# Activar depth of field (requiere WorldEnvironment configurado)
		pass

func end_cinematic():
	"""Finaliza la cinemática"""
	is_playing = false
	
	# Restaurar cámara del jugador
	if camera_manager:
		camera_manager.end_cinematic()
	
	# Restaurar efectos
	setup_effects(false)
	
	print("✅ Cinemática finalizada: ", cinematica_name)

func skip():
	"""Salta la cinemática actual"""
	if is_playing:
		is_playing = false
		end_cinematic()
