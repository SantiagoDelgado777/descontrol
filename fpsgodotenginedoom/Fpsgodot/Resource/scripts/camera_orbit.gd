extends Node3D

@export var target: Node3D
@export var camera: Camera3D

# Configuración de rotación
var mouse_sensitivity := 0.005
var rotation_x := 0.0
var rotation_y := 0.0

# Configuración de zoom
var zoom_speed := 2.0
var min_zoom := 10.0
var max_zoom := 30.0
var zoom_distance := 10.0

func _ready():
	if not target:
		target = get_parent()
	update_camera_position()

func _process(delta):
	if Input.is_key_pressed(KEY_A):
		rotation_y += 0.5 * delta
		update_camera_position()
	if Input.is_key_pressed(KEY_D):
		rotation_y -= 0.5 * delta
	if Input.is_key_pressed(KEY_W):
		rotation_x += 0.5 * delta
	if Input.is_key_pressed(KEY_S):
		rotation_x -= 0.5 * delta
		update_camera_position()
	# Añade más controles según necesites

func _input(event):
	# Rotación con botón derecho del mouse
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotation_y -= event.relative.x * mouse_sensitivity
		rotation_x -= event.relative.y * mouse_sensitivity
		rotation_x = clamp(rotation_x, -PI/2 + 0.1, PI/2 - 0.1)
		update_camera_position()
	
	# Zoom con rueda del mouse
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_distance = max(zoom_distance - zoom_speed * event.factor, min_zoom)
			update_camera_position()
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_distance = min(zoom_distance + zoom_speed * event.factor, max_zoom)
			update_camera_position()

func update_camera_position():
	# Calcular nueva posición de la cámara basada en rotación y zoom
	var direction = Vector3.FORWARD.rotated(Vector3.UP, rotation_y)
	direction = direction.rotated(Vector3.RIGHT, rotation_x)
	
	if camera:
		camera.position = direction * zoom_distance
		camera.look_at(target.global_position if target else Vector3.ZERO)
