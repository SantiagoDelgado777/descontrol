# CameraManager.gd
extends Node
class_name CameraManager

# Referencias
@export var player_head: Node3D  # Asignar la cabeza del jugador
@export var default_camera: Camera3D  # La cámara principal del jugador

# Estados de cámara
enum CameraState {
	DEFAULT,      # Cámara FPS normal
	AIMING,       # Apuntando (ADS)
	SPECTATOR,    # Modo espectador
	CINEMATIC,    # Secuencia cinematográfica
	DEATH_CAM,    # Cámara de muerte
	VEHICLE,      # En vehículo
	THIRD_PERSON  # Tercera persona (opcional)
}

var current_state: CameraState = CameraState.DEFAULT
var previous_state: CameraState = CameraState.DEFAULT

# Configuración de transiciones
@export_group("Transition Settings")
@export var transition_duration: float = 0.3
@export var transition_type: Tween.TransitionType = Tween.TRANS_CUBIC
@export var ease_type: Tween.EaseType = Tween.EASE_IN_OUT

# Configuración de FOV por estado
@export_group("FOV Settings")
@export var default_fov: float = 75.0
@export var aiming_fov: float = 55.0
@export var cinematic_fov: float = 70.0
@export var vehicle_fov: float = 80.0

# Referencias a otros sistemas
var headbob_manager: HeadBobManager
var current_cinematic: CinematicaController = null
var tween: Tween

func _ready():
	# Buscar referencias automáticamente si no están asignadas
	if not player_head:
		player_head = get_parent().get_node("Head") if get_parent().has_node("Head") else null
	
	if not default_camera:
		default_camera = player_head.get_node("Camera3D") if player_head else null
	
	# Encontrar HeadBobManager
	headbob_manager = get_parent().get_node("HeadBobManager") if get_parent().has_node("HeadBobManager") else null
	
	# Configurar cámara inicial
	setup_camera()
	
	# Crear tween para transiciones
	tween = create_tween()
	tween.kill()  # Lo matamos para empezar limpios

func setup_camera():
	"""Configuración inicial de la cámara"""
	if default_camera:
		default_camera.current = true
		default_camera.fov = default_fov

func change_state(new_state: CameraState, instant: bool = false):
	"""Cambia el estado de la cámara con transición"""
	if new_state == current_state:
		return
	
	previous_state = current_state
	current_state = new_state
	
	# Notificar al HeadBobManager
	if headbob_manager:
		match new_state:
			CameraState.AIMING:
				headbob_manager.set_walk_headbob_enabled(false)  # Reducir headbob al apuntar
			CameraState.CINEMATIC:
				headbob_manager.block_headbob_for_duration(999.0)  # Bloquear headbob durante cinemáticas
			_:
				headbob_manager.set_walk_headbob_enabled(true)
				headbob_manager.block_headbob_for_duration(0.0)  # Desbloquear
	
	# Aplicar cambios de FOV
	var target_fov = get_fov_for_state(new_state)
	if instant:
		default_camera.fov = target_fov
	else:
		apply_fov_transition(target_fov)
	
	# Emitir señal
	emit_signal("camera_state_changed", new_state, previous_state)

func get_fov_for_state(state: CameraState) -> float:
	match state:
		CameraState.AIMING:
			return aiming_fov
		CameraState.CINEMATIC:
			return cinematic_fov
		CameraState.VEHICLE:
			return vehicle_fov
		_:
			return default_fov

func apply_fov_transition(target_fov: float):
	"""Aplica transición suave de FOV"""
	if tween and tween.is_running():
		tween.kill()
	
	tween = create_tween()
	tween.set_ease(ease_type)
	tween.set_trans(transition_type)
	tween.tween_property(default_camera, "fov", target_fov, transition_duration)

func start_cinematic(cinematic_controller: CinematicaController):
	"""Inicia una secuencia cinematográfica"""
	if current_state == CameraState.CINEMATIC:
		return
	
	current_cinematic = cinematic_controller
	change_state(CameraState.CINEMATIC)
	
	# Desactivar controles del jugador
	var player = get_parent()
	if player.has_method("set_controls_enabled"):
		player.set_controls_enabled(false)
	
	# Iniciar cinemática
	cinematic_controller.play()

func end_cinematic():
	"""Finaliza la secuencia cinematográfica actual"""
	if current_state != CameraState.CINEMATIC:
		return
	
	current_cinematic = null
	change_state(CameraState.DEFAULT)
	
	# Reactivar controles
	var player = get_parent()
	if player.has_method("set_controls_enabled"):
		player.set_controls_enabled(true)

func aim_toggle(aiming: bool):
	"""Activa/desactiva el modo apuntar"""
	if aiming and current_state == CameraState.DEFAULT:
		change_state(CameraState.AIMING)
	elif not aiming and current_state == CameraState.AIMING:
		change_state(CameraState.DEFAULT)

# Señales
signal camera_state_changed(new_state: CameraState, old_state: CameraState)
