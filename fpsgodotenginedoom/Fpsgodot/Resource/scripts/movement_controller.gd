extends Node

# Señales
signal footstep()
signal movement_state_changed(is_moving: bool)
signal jump_started()
signal jump_ended()

# Configuración
const JUMP_VELOCITY = 11.0
const BASE_SPEED = 6.0
var mouse_sensitivity: float = 0.005

# Referencias
var player: CharacterBody3D
var head: Node3D
var camera: Camera3D

# Variables
var SPEED: float = BASE_SPEED
var is_walking: bool = false
var is_running: bool = false
var is_crouching: bool = false
var was_on_floor: bool = true

# Configuración de movimientos
const RUN_SPEED_MULTIPLIER: float = 1.8
const CROUCH_SPEED_MULTIPLIER: float = 0.6
const CROUCH_HEIGHT: float = 1.0
const STAND_HEIGHT: float = 2.0

func _ready():
	print("MovementSystem inicializado")

func initialize(player_ref: CharacterBody3D, head_ref: Node3D, camera_ref: Camera3D):
	self.player = player_ref
	self.head = head_ref
	self.camera = camera_ref

func process_movement(delta: float):
	# Gravedad
	if not player.is_on_floor():
		player.velocity.y += -30.0 * delta
	else:
		if not was_on_floor:
			jump_ended.emit()
		was_on_floor = true
	
	# Salto
	if Input.is_action_just_pressed("ui_accept") and player.is_on_floor():
		player.velocity.y = JUMP_VELOCITY
		jump_started.emit()
		was_on_floor = false
	
	# Detectar estados de movimiento
	handle_movement_states()
	
	# Movimiento horizontal
	var input_dir = Input.get_vector("A", "D", "W", "S")
	var direction = (player.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		player.velocity.x = direction.x * SPEED
		player.velocity.z = direction.z * SPEED
		
		# Emitir sonido de pasos periódicamente
		if player.is_on_floor() and not is_walking:
			is_walking = true
			movement_state_changed.emit(true)
			start_footstep_sounds()
	else:
		player.velocity.x = move_toward(player.velocity.x, 0, SPEED)
		player.velocity.z = move_toward(player.velocity.z, 0, SPEED)
		
		if is_walking:
			is_walking = false
			movement_state_changed.emit(false)
			stop_footstep_sounds()
	
	player.move_and_slide()

func handle_movement_states():
	# Correr (Shift)
	if Input.is_action_pressed("sprint") and not is_crouching:
		if not is_running:
			is_running = true
			SPEED = BASE_SPEED * RUN_SPEED_MULTIPLIER
	else:
		if is_running:
			is_running = false
			SPEED = BASE_SPEED
	
	# Agacharse (Ctrl)
	if Input.is_action_pressed("crouch"):
		if not is_crouching:
			is_crouching = true
			SPEED = BASE_SPEED * CROUCH_SPEED_MULTIPLIER
			# Aquí podrías ajustar la altura del jugador
	else:
		if is_crouching:
			is_crouching = false
			if is_running:
				SPEED = BASE_SPEED * RUN_SPEED_MULTIPLIER
			else:
				SPEED = BASE_SPEED

func handle_mouse_motion(event: InputEventMouseMotion):
	if not player:
		return
	
	player.rotate_y(-event.relative.x * mouse_sensitivity)
	head.rotate_x(-event.relative.y * mouse_sensitivity)
	head.rotation.x = clamp(head.rotation.x, -PI/2, PI/2)

func start_footstep_sounds():
	# Timer para sonidos de pasos (implementar según necesidad)
	pass

func stop_footstep_sounds():
	# Detener sonidos de pasos
	pass

func set_speed(new_speed: float):
	SPEED = new_speed

func get_speed() -> float:
	return SPEED

func is_player_walking() -> bool:
	return is_walking

func is_player_running() -> bool:
	return is_running

func is_player_crouching() -> bool:
	return is_crouching

func set_mouse_sensitivity(sensitivity: float):
	mouse_sensitivity = sensitivity

func get_movement_state() -> String:
	if not player.is_on_floor():
		return "jumping"
	elif is_crouching:
		return "crouching"
	elif is_running:
		return "running"
	elif is_walking:
		return "walking"
	else:
		return "idle"
