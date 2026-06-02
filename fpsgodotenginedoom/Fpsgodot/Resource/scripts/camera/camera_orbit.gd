extends CharacterBody3D

@onready var enemyAnim = $Soldier/AnimationPlayer
@onready var body = $CollisionShape3D

## Parámetros ajustables desde el inspector
@export_category("Movement Settings")
@export var speed := 14.0
@export var min_distance := 2.0
@export var rotation_speed := 5.0
@export var gravity := 15
@export var jump_force := 4.0

## Lista de targets a seguir en secuencia
@export var target_nodes: Array[Node3D]  # Array de targets
var current_target_index := 0  # Índice del target actual

var health : int = 10
var died : bool = false
var seeing : bool = false
var targetDetected : bool = false
var firedelay : float = 0.0
var targetdeleted : bool = false

const hit = preload("res://Resource/scenes/hit.tscn")
const blood = preload("res://Resource/scenes/blood.tscn")

## Componentes necesarios
@onready var raycast: RayCast3D = $RayCast3D

func _ready():
	# Verificar que el RayCast existe antes de configurarlo
	if raycast:
		raycast.enabled = true
		raycast.target_position = Vector3(0, -1.5, 0)
	else:
		push_warning("RayCast3D no encontrado como hijo del personaje")
	
	# Verificar que hay targets definidos
	if target_nodes.size() == 0:
		push_warning("No hay targets definidos en el array target_nodes")
	elif target_nodes[0]:
		print("Target inicial asignado: ", target_nodes[0].name)

func _physics_process(delta):
	if died:
		body.disabled = true
		raycast.hide()
		return
	
	# Si no hay objetivos, no hacer nada
	if target_nodes.size() == 0 or current_target_index >= target_nodes.size():
		return
	
	var current_target = target_nodes[current_target_index]
	if not current_target:
		advance_to_next_target()
		return
	
	# Aplicar gravedad
	handle_gravity(delta)
	
	# Calcular movimiento hacia el objetivo
	handle_movement(delta)
	
	# Mover el personaje
	move_and_slide()
	
	# Verificar colisión con el target actual
	check_target_collision()

func handle_gravity(delta: float):
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0  # Resetear velocidad vertical cuando toca el suelo

func handle_movement(delta: float):
	var current_target = target_nodes[current_target_index]
	if not current_target:
		return
	
	var target_pos = current_target.global_position
	var direction = (target_pos - global_position).normalized()
	
	# Ignorar componente Y para movimiento horizontal
	direction.y = 0
	
	var distance = global_position.distance_to(target_pos)
	
	if distance > min_distance:
		# Movimiento horizontal
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		
		# Rotación hacia el objetivo
		rotate_towards_target(direction, delta)
		
		# Salto automático en bordes (solo si RayCast existe)
		if raycast:
			handle_auto_jump()
	else:
		# Si está cerca del target, reducir velocidad
		velocity.x = 0
		velocity.z = 0

func rotate_towards_target(direction: Vector3, delta: float):
	if direction.length() > 0.1:
		var target_angle = atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, rotation_speed * delta)

func handle_auto_jump():
	if is_on_floor() and not raycast.is_colliding():
		velocity.y = jump_force

func check_target_collision():
	var current_target = target_nodes[current_target_index]
	if not current_target:
		return
	
	# Verificar si estamos lo suficientemente cerca del target
	var distance = global_position.distance_to(current_target.global_position)
	if distance <= min_distance:
		# Avanzar al siguiente target
		advance_to_next_target()

func advance_to_next_target():
	current_target_index += 1
	
	if current_target_index < target_nodes.size():
		print("Nuevo target asignado: ", target_nodes[current_target_index].name)
	else:
		print("Todos los targets alcanzados")
		# Aquí puedes agregar lo que sucede cuando se alcanzan todos los targets
		# Por ejemplo, detener el movimiento o repetir la secuencia

func TakeDamage(damage : int):
	if died:
		return
	health -= damage
	if health <= 0:
		died = true
		enemyAnim.stop()
		enemyAnim.play("Die")

# Método para asignar targets desde otros scripts
func set_targets(new_targets: Array[Node3D]):
	target_nodes = new_targets
	current_target_index = 0
	if target_nodes.size() > 0 and target_nodes[0]:
		print("Nuevos targets asignados. Target inicial: ", target_nodes[0].name)

# Método para agregar un target a la lista
func add_target(new_target: Node3D):
	target_nodes.append(new_target)
	if target_nodes.size() == 1:  # Si era el primer target
		print("Primer target asignado: ", new_target.name)
