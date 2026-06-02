extends CharacterBody3D
@onready var enemyAnim = $Soldier/AnimationPlayer
@onready var body = $CollisionShape3D
@onready var animesprite = $AnimatedSprite3D

## Parámetros ajustables desde el inspector
@export_category("Movement Settings")
@export var speed := 7.0
@export var min_distance := 2.0
@export var rotation_speed := 5.0
@export var gravity := 15
@export var jump_force := 4.0

@export_category("Combat Settings")
@export var damage_amount: int = 10  # Daño que hace el enemigo
@export var attack_cooldown: float = 1.0  # Tiempo entre ataques en segundos

var health : int = 10
var died : bool = false
var seeing : bool = false
var targetDetected : bool = false
var firedelay : float = 0.0
var targetdeleted : bool = false
var can_attack: bool = true  # Controla si puede atacar

const hit = preload("res://Resource/scenes/hit.tscn")
const blood = preload("res://Resource/scenes/blood.tscn")

## Objetivo a seguir (ahora se puede asignar desde el teleport)
var target_node: Node3D  # Cambiado de @export a var normal para asignación por código

## Componentes necesarios
@onready var raycast: RayCast3D = $RayCast3D

func _ready():
	# Verificar que el RayCast existe antes de configurarlo
	if raycast:
		raycast.enabled = true
		raycast.target_position = Vector3(0, -1.5, 0)
	else:
		push_warning("RayCast3D no encontrado como hijo del personaje")
	
	# Conectar señal de body_entered para detectar colisiones
	connect("body_entered", Callable(self, "_on_body_entered"))

func _physics_process(delta):
	if died:
		body.disabled = true
		raycast.hide()
		return
	
	# Si no hay objetivo, no hacer nada
	if not target_node:
		return
	
	# Aplicar gravedad
	handle_gravity(delta)
	
	# Calcular movimiento hacia el objetivo
	handle_movement(delta)
	
	# Mover el personaje
	move_and_slide()

func handle_gravity(delta: float):
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0  # Resetear velocidad vertical cuando toca el suelo

func handle_movement(delta: float):
	var target_pos = target_node.global_position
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
		# Está cerca del objetivo, reducir velocidad
		velocity.x = 0
		velocity.z = 0
		
		# Intentar atacar si está cerca
		if can_attack:
			attack_target()

func rotate_towards_target(direction: Vector3, delta: float):
	if direction.length() > 0.1:
		var target_angle = atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, rotation_speed * delta)

func handle_auto_jump():
	if is_on_floor() and not raycast.is_colliding():
		velocity.y = jump_force

func _on_body_entered(body):
	# Detectar colisión con el jugador
	if body.is_in_group("Player") and can_attack:
		attack_target()
		# Aplicar daño inmediato al colisionar
		apply_damage_to_player(body)

func attack_target():
	if target_node and target_node.has_method("TakeDamage") and can_attack:
		# Reproducir animación de ataque si existe
		if enemyAnim and enemyAnim.has_animation("Attack"):
			enemyAnim.play("Attack")
		
		# Aplicar daño al objetivo
		target_node.TakeDamage(damage_amount)
		print("Enemigo atacó al jugador: ", damage_amount, " de daño")
		
		# Activar cooldown de ataque
		start_attack_cooldown()

func apply_damage_to_player(player):
	if player.has_method("TakeDamage") and can_attack:
		player.TakeDamage(damage_amount)
		print("Daño por colisión: ", damage_amount)
		start_attack_cooldown()

func start_attack_cooldown():
	can_attack = false
	# Crear timer para el cooldown
	var timer = Timer.new()
	timer.wait_time = attack_cooldown
	timer.one_shot = true
	timer.connect("timeout", Callable(self, "_on_attack_cooldown_timeout"))
	add_child(timer)
	timer.start()

func _on_attack_cooldown_timeout():
	can_attack = true

func TakeDamage(damage : int):
	if died:
		return
	health -= damage
	if health <= 0:
		died = true
		if enemyAnim and enemyAnim.has_animation("Die"):
			enemyAnim.play("Die")
		else:
			queue_free()  # Si no hay animación, eliminar directamente

# Método opcional para asignar target desde otros scripts
func set_target(new_target: Node3D):
	target_node = new_target
	print("Target asignado: ", target_node.name if target_node else "Ninguno")
