extends CharacterBody3D

# Enums para configuración
enum MovementType {
	HORIZONTAL,      # Movimiento izquierda-derecha
	VERTICAL,        # Movimiento arriba-abajo
	CIRCULAR,        # Movimiento circular
	PATH_2D,         # Ruta en 2D (XY)
	PATH_3D,         # Ruta en 3D completa
	OSCILATE,        # Oscilación suave
	TELEPORT         # Teletransporte entre puntos
}

enum PlatformType {
	CUBE,
	PLANE,
	CYLINDER,
	SPHERE,
	CUSTOM
}

enum StartDirection {
	RIGHT_UP,
	LEFT_DOWN,
	RANDOM
}

# Exports básicos
@export var platform_type: PlatformType = PlatformType.CUBE
@export var movement_type: MovementType = MovementType.HORIZONTAL
@export var start_direction: StartDirection = StartDirection.RIGHT_UP

# Parámetros de movimiento
@export_group("Movement Parameters")
@export var move_distance: Vector3 = Vector3(5, 0, 0)  # Distancia en cada eje
@export var speed: float = 2.0
@export var pause_time: float = 0.0  # Tiempo de pausa en los extremos
@export var smooth_movement: bool = true  # Usar easing

# Parámetros específicos para movimiento circular
@export_group("Circular Movement")
@export var circle_radius: float = 3.0
@export var circle_axis: Vector3 = Vector3.UP  # Eje de rotación

# Parámetros para path
@export_group("Path Movement")
@export var path_points: Array[Vector3] = []
@export var loop_path: bool = true

# Parámetros visuales
@export_group("Visual")
@export var platform_material: Material
@export var platform_scale: Vector3 = Vector3.ONE
@export var platform_color: Color = Color.WHITE

# Variables internas
var initial_position: Vector3
var target_position: Vector3
var current_direction: int = 1
var current_path_index: int = 0
var time: float = 0.0
var is_paused: bool = false
var passengers: Array[CharacterBody3D] = []

func _ready():
	initial_position = global_position
	setup_platform_mesh()
	setup_collision()
	calculate_target_position()
	
	# Configurar timer si hay pausa
	if pause_time > 0:
		var timer = Timer.new()
		timer.wait_time = pause_time
		timer.one_shot = true
		timer.timeout.connect(_on_pause_timeout)
		add_child(timer)

func _physics_process(delta):
	if is_paused:
		return
	
	match movement_type:
		MovementType.HORIZONTAL:
			move_horizontal(delta)
		MovementType.VERTICAL:
			move_vertical(delta)
		MovementType.CIRCULAR:
			move_circular(delta)
		MovementType.PATH_2D:
			move_path_2d(delta)
		MovementType.PATH_3D:
			move_path_3d(delta)
		MovementType.OSCILATE:
			move_oscillate(delta)
		MovementType.TELEPORT:
			move_teleport(delta)
	
	# Mover pasajeros
	move_passengers()

func setup_platform_mesh():
	# Crear o actualizar mesh según el tipo
	var mesh_instance: MeshInstance3D
	if has_node("MeshInstance3D"):
		mesh_instance = $MeshInstance3D
	else:
		mesh_instance = MeshInstance3D.new()
		mesh_instance.name = "MeshInstance3D"
		add_child(mesh_instance)
	
	# Seleccionar mesh según tipo
	match platform_type:
		PlatformType.CUBE:
			mesh_instance.mesh = BoxMesh.new()
		PlatformType.PLANE:
			mesh_instance.mesh = PlaneMesh.new()
		PlatformType.CYLINDER:
			mesh_instance.mesh = CylinderMesh.new()
		PlatformType.SPHERE:
			mesh_instance.mesh = SphereMesh.new()
		PlatformType.CUSTOM:
			# Mantener el mesh existente o cargar uno personalizado
			pass
	
	# Aplicar material y escala
	if platform_material:
		mesh_instance.material_override = platform_material
	else:
		var material = StandardMaterial3D.new()
		material.albedo_color = platform_color
		mesh_instance.material_override = material
	
	mesh_instance.scale = platform_scale

func setup_collision():
	# Ajustar collision shape según el mesh
	var collision_shape: CollisionShape3D
	if has_node("CollisionShape3D"):
		collision_shape = $CollisionShape3D
	else:
		collision_shape = CollisionShape3D.new()
		collision_shape.name = "CollisionShape3D"
		add_child(collision_shape)
	
	# Crear shape apropiado
	var shape: Shape3D
	match platform_type:
		PlatformType.CUBE:
			var box_shape = BoxShape3D.new()
			box_shape.size = platform_scale * 2  # Ajustar según el mesh
			shape = box_shape
		PlatformType.PLANE:
			var box_shape = BoxShape3D.new()
			box_shape.size = Vector3(platform_scale.x * 2, 0.1, platform_scale.z * 2)
			shape = box_shape
		PlatformType.CYLINDER:
			var cylinder_shape = CylinderShape3D.new()
			cylinder_shape.radius = platform_scale.x
			cylinder_shape.height = platform_scale.y * 2
			shape = cylinder_shape
		PlatformType.SPHERE:
			var sphere_shape = SphereShape3D.new()
			sphere_shape.radius = platform_scale.x
			shape = sphere_shape
	
	collision_shape.shape = shape

func calculate_target_position():
	match movement_type:
		MovementType.HORIZONTAL:
			target_position = initial_position + Vector3(move_distance.x, 0, 0)
		MovementType.VERTICAL:
			target_position = initial_position + Vector3(0, move_distance.y, 0)
		MovementType.PATH_2D, MovementType.PATH_3D:
			if path_points.size() > 0:
				target_position = initial_position + path_points[0]
		_:
			target_position = initial_position + move_distance

func move_horizontal(delta):
	var movement = speed * delta * current_direction
	var new_pos = global_position + Vector3(movement, 0, 0)
	
	# Verificar límites
	if abs(new_pos.x - initial_position.x) > abs(move_distance.x):
		current_direction *= -1
		start_pause()
	else:
		global_position.x = new_pos.x

func move_vertical(delta):
	var movement = speed * delta * current_direction
	var new_pos = global_position + Vector3(0, movement, 0)
	
	if abs(new_pos.y - initial_position.y) > abs(move_distance.y):
		current_direction *= -1
		start_pause()
	else:
		global_position.y = new_pos.y

func move_circular(delta):
	time += delta * speed * current_direction
	var angle = time * TAU / 4  # 4 segundos para ciclo completo
	
	# Movimiento circular en plano XY
	var circle_pos = Vector3(
		cos(angle) * circle_radius,
		sin(angle) * circle_radius,
		0
	)
	
	global_position = initial_position + circle_pos

func move_path_2d(delta):
	if path_points.is_empty():
		return
	
	var target = initial_position + path_points[current_path_index]
	var direction = (target - global_position).normalized()
	var movement = direction * speed * delta
	
	if global_position.distance_to(target) < movement.length():
		global_position = target
		current_path_index = (current_path_index + 1) % path_points.size() if loop_path else min(current_path_index + 1, path_points.size() - 1)
		start_pause()
	else:
		global_position += movement

func move_path_3d(delta):
	# Similar a path_2d pero con altura
	move_path_2d(delta)

func move_oscillate(delta):
	time += delta * speed
	var oscillation = sin(time) * move_distance
	
	match movement_type:
		MovementType.OSCILATE:
			if move_distance.x != 0:
				global_position.x = initial_position.x + oscillation.x
			if move_distance.y != 0:
				global_position.y = initial_position.y + oscillation.y
			if move_distance.z != 0:
				global_position.z = initial_position.z + oscillation.z

func move_teleport(delta):
	time += delta
	if time >= speed:  # speed usado como intervalo aquí
		time = 0
		if global_position.distance_to(target_position) < 0.1:
			# Cambiar dirección
			current_direction *= -1
			target_position = initial_position + move_distance * current_direction
		
		global_position = target_position
		start_pause()

func start_pause():
	if pause_time > 0:
		is_paused = true
		$Timer.start()

func _on_pause_timeout():
	is_paused = false

func move_passengers():
	for passenger in passengers:
		if is_instance_valid(passenger):
			passenger.global_position += velocity * get_physics_process_delta_time()

func _on_body_entered(body):
	if body is CharacterBody3D and body not in passengers:
		passengers.append(body)

func _on_body_exited(body):
	if body in passengers:
		passengers.erase(body)

# Función para cambiar configuración en tiempo de ejecución
func reconfigure(new_config: Dictionary):
	if "platform_type" in new_config:
		platform_type = new_config["platform_type"]
		setup_platform_mesh()
		setup_collision()
	
	if "movement_type" in new_config:
		movement_type = new_config["movement_type"]
		calculate_target_position()
	
	if "speed" in new_config:
		speed = new_config["speed"]
	
	if "move_distance" in new_config:
		move_distance = new_config["move_distance"]
		calculate_target_position()
	
	if "platform_color" in new_config:
		platform_color = new_config["platform_color"]
		if has_node("MeshInstance3D"):
			var material = $MeshInstance3D.material_override
			if material:
				material.albedo_color = platform_color
