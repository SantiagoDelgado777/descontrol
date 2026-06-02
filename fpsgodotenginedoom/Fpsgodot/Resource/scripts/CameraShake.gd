extends Node

# Configuración
@export var shake_decay: float = 2.0
@export var shake_max_offset: float = 10.0
@export var shake_max_roll: float = 5.0
@export var trauma_power: float = 2.0

# Variables internas
var camera: Camera3D
var original_position: Vector3
var original_rotation: Vector3
var shake_trauma: float = 0.0
var noise: FastNoiseLite
var noise_y: float = 0.0

# Tipos de shake
enum ShakeType { LIGHT, MEDIUM, HEAVY }
var shake_presets = {
	ShakeType.LIGHT: {"max_offset": 5.0, "max_roll": 3.0, "decay": 3.0},
	ShakeType.MEDIUM: {"max_offset": 10.0, "max_roll": 5.0, "decay": 2.0},
	ShakeType.HEAVY: {"max_offset": 15.0, "max_roll": 8.0, "decay": 1.5}
}

func _ready():
	noise = FastNoiseLite.new()
	noise.seed = randi()
	noise.frequency = 0.5
	print("CameraShake inicializado")

func initialize(camera_ref: Camera3D):
	self.camera = camera_ref
	if camera:
		self.original_position = camera.position
		self.original_rotation = camera.rotation_degrees

func process(delta: float):
	if not camera:
		return
	
	if shake_trauma > 0:
		apply_shake(delta)
		shake_trauma = max(shake_trauma - shake_decay * delta, 0.0)
	elif camera.position != original_position or camera.rotation_degrees != original_rotation:
		reset_camera(delta)

func add_trauma(amount: float, shake_type: ShakeType = ShakeType.MEDIUM):
	shake_trauma = min(shake_trauma + amount, 1.0)
	
	# Aplicar preset si se especifica
	if shake_type in shake_presets:
		var preset = shake_presets[shake_type]
		shake_max_offset = preset.max_offset
		shake_max_roll = preset.max_roll
		shake_decay = preset.decay

func apply_shake(delta: float):
	var shake = pow(shake_trauma, trauma_power)
	
	# Usar noise para movimiento más natural
	noise_y += delta * 10.0
	
	var offset_x = noise.get_noise_1d(noise_y) * shake_max_offset * shake
	var offset_y = noise.get_noise_1d(noise_y + 100) * shake_max_offset * shake
	var offset_z = noise.get_noise_1d(noise_y + 200) * shake_max_offset * shake * 0.5
	
	var roll = noise.get_noise_1d(noise_y + 300) * shake_max_roll * shake
	
	camera.position = original_position + Vector3(offset_x, offset_y, offset_z)
	camera.rotation_degrees = original_rotation + Vector3(0, 0, roll)

func reset_camera(delta: float):
	if not camera:
		return
	
	var reset_speed = 5.0
	camera.position = camera.position.lerp(original_position, reset_speed * delta)
	camera.rotation_degrees = camera.rotation_degrees.lerp(original_rotation, reset_speed * delta)

func set_shake_preset(shake_type: ShakeType):
	if shake_type in shake_presets:
		var preset = shake_presets[shake_type]
		shake_max_offset = preset.max_offset
		shake_max_roll = preset.max_roll
		shake_decay = preset.decay

func get_current_trauma() -> float:
	return shake_trauma

func stop_shake():
	shake_trauma = 0.0
	if camera:
		camera.position = original_position
		camera.rotation_degrees = original_rotation
