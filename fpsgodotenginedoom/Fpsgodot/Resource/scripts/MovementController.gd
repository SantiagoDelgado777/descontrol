extends Node
#class_name MovementController

# Señales
signal movement_state_changed(state: String)
signal footstep()

# Configuración
@export var base_speed: float = 6.0
@export var jump_velocity: float = 11.0
@export var mouse_sensitivity: float = 0.005
@export var gravity: float = -30.0

# Variables internas
var player: CharacterBody3D
var head: Node3D
var camera: Camera3D
var enabled: bool = true

# Efectos de movimiento
var walk_bob_time: float = 0.0
var walk_bob_intensity: float = 0.1
var walk_bob_speed: float = 3.0
var is_walking: bool = false
var footstep_timer: float = 0.0
var footstep_delay: float = 0.9

func _ready():
	print("MovementController inicializado")

func initialize(player_ref: CharacterBody3D, head_ref: Node3D, camera_ref: Camera3D):
	self.player = player_ref
	self.head = head_ref
	self.camera = camera_ref

func process_movement(delta: float):
	if not enabled or not player:
		return
	
	apply_gravity(delta)
	handle_jump()
	handle_horizontal_movement()
	handle_footsteps(delta)
	player.move_and_slide()
	update_movement_state()

func handle_input(event: InputEvent):
	if not enabled:
		return
	
	if event is InputEventMouseMotion:
		handle_mouse_motion(event)

func handle_mouse_motion(event: InputEventMouseMotion):
	# Rotación horizontal (cuerpo)
	player.rotate_y(-event.relative.x * mouse_sensitivity)
	
	# Rotación vertical (cabeza)
	head.rotate_x(-event.relative.y * mouse_sensitivity)
	head.rotation.x = clamp(head.rotation.x, -PI/2, PI/2)

func apply_gravity(delta: float):
	if not player.is_on_floor():
		player.velocity.y += gravity * delta

func handle_jump():
	if Input.is_action_just_pressed("ui_accept") and player.is_on_floor():
		player.velocity.y = jump_velocity

func handle_horizontal_movement():
	var input_dir = Input.get_vector("A", "D", "W", "S")
	var direction = (player.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		player.velocity.x = direction.x * base_speed
		player.velocity.z = direction.z * base_speed
		is_walking = true
	else:
		player.velocity.x = move_toward(player.velocity.x, 0, base_speed)
		player.velocity.z = move_toward(player.velocity.z, 0, base_speed)
		is_walking = false

func handle_footsteps(delta: float):
	if is_walking and player.is_on_floor():
		footstep_timer -= delta
		if footstep_timer <= 0:
			footstep.emit()
			footstep_timer = footstep_delay
	else:
		footstep_timer = footstep_delay

func update_movement_state():
	var state = "idle"
	
	if not player.is_on_floor():
		state = "jump" if player.velocity.y > 0 else "fall"
	elif is_walking:
		state = "walk"
	
	movement_state_changed.emit(state)

func get_walk_bob_offset() -> Vector2:
	if is_walking and player.is_on_floor():
		walk_bob_time += get_process_delta_time() * walk_bob_speed
		var bob_x = sin(walk_bob_time * 0.5) * walk_bob_intensity * 20
		var bob_y = abs(cos(walk_bob_time)) * walk_bob_intensity * 30
		return Vector2(bob_x, bob_y)
	else:
		walk_bob_time = 0.0
		return Vector2.ZERO

func set_enabled(value: bool):
	enabled = value

func set_speed(speed: float):
	base_speed = speed

func get_speed() -> float:
	return base_speed

func get_gravity() -> float:
	return gravity

# Para el DASH
func perform_dash(direction: Vector3):
	if headbob_manager:
		headbob_manager.start_dash_anticipation()
		await get_tree().create_timer(0.08).timeout
		headbob_manager.start_dash_impulse(direction)
		# Aplicar movimiento de dash aquí
		await get_tree().create_timer(0.15).timeout
		headbob_manager.start_dash_brake()

# Para el SALTO
func perform_jump():
	if headbob_manager:
		headbob_manager.start_jump_anticipation()
		await get_tree().create_timer(0.12).timeout
		# Aplicar salto
		velocity.y = JUMP_VELOCITY
