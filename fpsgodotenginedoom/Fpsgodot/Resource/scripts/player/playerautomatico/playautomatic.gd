extends CharacterBody3D

# Variables existentes
@onready var head = $Head
@onready var camera = $Head/Camera3D
@onready var gun = $Head/Gun
@onready var gunplay = $Head/Gun/Gun2/AnimationPlayer
@onready var gunfx = $Head/Gun/FireEffect
@onready var gunsound = $Head/Gun/FireSound
@onready var ray = $Head/Camera3D/RayCast3D
@onready var gun2d = $Guics16/GunBase/AnimatedSprite2D
@onready var meleeplay = $AnimationMelee
@onready var hitbox = $Head/Camera3D/HitBox
@onready var screen_blood = $ScreenBlood
@onready var anim_play = $AnimationHead
@onready var animategun = $AnimationWeapone
@onready var screen_blue = $AnimationShield
@onready var hand_right = $Head/HandRight

# Preload de armas
const gun_a_hr = preload("res://Resource/scenes/Weapones/guns/gun_a_hr.tscn")
const gun_a = preload("res://Resource/scenes/Weapones/guns/gun_a.tscn")
const gun_b_hr = preload("res://Resource/scenes/Weapones/guns/gun_b_hr.tscn")
const gun_b = preload("res://Resource/scenes/Weapones/guns/gun_b.tscn")

# Variables para el sistema de armas
var current_weapon: Node = null
var weapon_in_sight: String = ""
var debug_timer: float = 0.0
var can_interact: bool = true

# Variables del juego
var coins_collected = 0
var is_in_goal = false

# Sistema de vida
var health: int = 5
var shield: int = 50
var max_shield: int = 100
var died: bool = false

# Sistema de armas
var gundelay: float = 0.1
var sensitivy: float = 0.005
var melee_damage: int = 50

# Movimiento
var directionmove = Vector3()
var SPEED = 11
const JUMP_VELOCITY = 11
var movement_speed = SPEED
var jump_force = JUMP_VELOCITY
var damage = 500
var god_mode = false

const hit = preload("res://Resource/scenes/hit.tscn")
const blood = preload("res://Resource/scenes/blood.tscn")
const b_decal = preload("res://Resource/scenes/decal/bullet_decal.tscn")
const cubo = preload("res://Resource/scenes/cubos/cubo.tscn")
const wall_sprite = preload("res://Resource/assets/Walls/wall_sprite.tscn")

# Señal para actualizar la UI
signal health_updated(health_value)
signal shield_updated(shield_value)

enum WeaponState { IDLE, WALKING, FIRING_STAND, FIRING_WALK, FIRING_JUMP, FIRING_FALL }
var current_weapon_state = WeaponState.IDLE
var previous_velocity_y = 0.0

# 🔄 NUEVO: Variables para el sistema de navegación automática
@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
var targets: Array[Vector3] = []  # Array de posiciones objetivo
var current_target_index: int = 0
var is_navigating: bool = false
var bot_movement_speed: float = 5.0
var is_player_controlled: bool = false  # Para alternar entre control manual y automático

func _ready() -> void:
	add_to_group("Player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	# Conectamos la señal de animation_finished para transiciones suaves
	if gun2d.has_signal("animation_finished"):
		gun2d.animation_finished.connect(_on_gun_animation_finished)
	
	# 🔄 NUEVO: Configuración del agente de navegación
	navigation_agent.path_desired_distance = 0.5
	navigation_agent.target_desired_distance = 0.5
	
	# Inicializar la navegación después de que el servidor de navegación esté listo
	call_deferred("setup_navigation")

# 🔄 NUEVO: Configurar el sistema de navegación
func setup_navigation():
	# Esperar a que el servidor de navegación se sincronice
	await get_tree().physics_frame
	
	# Inicializar targets con posiciones predefinidas
	initialize_targets()
	
	# Comenzar navegación hacia el primer target
	if targets.size() > 0:
		set_movement_target(targets[current_target_index])
		is_navigating = true

# 🔄 NUEVO: Inicializar los puntos objetivo
func initialize_targets():
	# Aquí defines tus puntos objetivo manualmente o mediante nodos en la escena
	# Ejemplo con posiciones predefinidas:
	targets = [
		Vector3(10, 0, 5),
		Vector3(15, 0, -5),
		Vector3(5, 0, -10),
		Vector3(-5, 0, -5),
		Vector3(0, 0, 10)
	]
	
	# Alternativa: Buscar nodos Position3D en la escena con un grupo específico
	var target_nodes = get_tree().get_nodes_in_group("navigation_targets")
	for node in target_nodes:
		targets.append(node.global_position)
	
	print("Targets inicializados: ", targets.size())

# 🔄 NUEVO: Establecer el objetivo de movimiento
func set_movement_target(target_position: Vector3):
	navigation_agent.set_target_position(target_position)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and is_player_controlled:
		rotate_y(-event.relative.x * sensitivy) 
		head.rotate_x(-event.relative.y * sensitivy)
		head.rotation.x = clamp(head.rotation.x, -PI/2, PI/2)
	
	# 🔄 NUEVO: Tecla para alternar entre control manual y automático (por ejemplo, tecla 'P')
	if event is InputEventKey and event.pressed and event.keycode == KEY_P:
		toggle_navigation_mode()

func _physics_process(delta: float) -> void:
	if died:
		head.position.y = 0.5
		return
	
	# 🔄 NUEVO: Elegir entre navegación automática o control manual
	if is_navigating and !is_player_controlled:
		navigate_to_target(delta)
	else:
		handle_manual_movement(delta)
	
	# Resto de tu lógica existente
	Gun()
	gundelay -= delta
	move_and_slide()

# 🔄 NUEVO: Navegación automática hacia el objetivo
func navigate_to_target(delta: float):
	if navigation_agent.is_navigation_finished():
		# Llegó al target actual, pasar al siguiente
		next_target()
		return
	
	# Obtener la siguiente posición en el camino
	var next_position = navigation_agent.get_next_path_position()
	var current_position = global_position
	
	# Calcular dirección y velocidad
	var direction = (next_position - current_position).normalized()
	velocity = direction * bot_movement_speed
	
	# Aplicar gravedad
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	# Rotar hacia la dirección de movimiento (solo en el eje Y)
	if direction.length() > 0.1:
		var look_direction = Vector3(direction.x, 0, direction.z)
		if look_direction.length() > 0.01:
			var target_angle = atan2(look_direction.x, look_direction.z)
			rotation.y = lerp_angle(rotation.y, target_angle, 5 * delta)

# 🔄 NUEVO: Avanzar al siguiente objetivo
func next_target():
	# Avanzar al siguiente target en el array
	current_target_index = (current_target_index + 1) % targets.size()
	set_movement_target(targets[current_target_index])
	print("Navegando al target: ", current_target_index)

# 🔄 NUEVO: Alternar entre modo bot y control manual
func toggle_navigation_mode():
	is_player_controlled = !is_player_controlled
	is_navigating = !is_player_controlled  # Navega cuando no es controlado por el jugador
	
	if is_player_controlled:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		print("Modo: Control manual")
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if targets.size() > 0:
			set_movement_target(targets[current_target_index])
		print("Modo: Navegación automática")

# 🔄 NUEVO: Manejar movimiento manual (tu código original)
func handle_manual_movement(delta: float):
	# Guardamos la velocidad Y anterior para detectar cambios
	previous_velocity_y = velocity.y
	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	if Input.is_action_just_pressed("Quit"):
		get_tree().quit()
		
	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	var input_dir := Input.get_vector("A", "D", "W", "S")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
	
	# Actualizamos el estado del arma antes de procesar disparos
	update_weapon_state()

# 🔄 NUEVO: Cambiar a la escena hell1berserk.tscn
func change_to_hell1berserk():
	# Asegurarse de que el juego no esté pausado 
	if get_tree().paused:
		get_tree().paused = false
	
	# Cambiar de escena :cite[2]:cite[4]:cite[6]
	get_tree().change_scene_to_file("res://hell1berserk.tscn")

# 🔄 NUEVO: Conectar esta función al botón en tu UI
func _on_map_1_pressed():
	change_to_hell1berserk()

# 🔄 NUEVO: Detectar colisiones para cambiar de target
func _on_navigation_obstacle_detected():
	# Si chocamos con algo, pasar al siguiente target
	print("Colisión detectada, cambiando al siguiente target")
	next_target()

# 🔄 NUEVO: Obtener gravedad de las configuraciones del proyecto
func get_gravity() -> Vector3:
	return Vector3(0, -ProjectSettings.get_setting("physics/3d/default_gravity", 9.8), 0)

# Funciones existentes (sin cambios)
func update_weapon_state():
	# Si estamos en medio de una animación de disparo, no cambiamos el estado
	if gun2d.animation.begins_with("shot"):
		return
	
	# Determinamos el estado basado en el movimiento
	var is_moving = Input.get_vector("A", "D", "W", "S") != Vector2.ZERO
	var is_jumping = velocity.y > 0
	var is_falling = velocity.y < 0 and not is_on_floor()
	
	if is_moving and is_on_floor():
		current_weapon_state = WeaponState.WALKING
		gun2d.play("walk")
	elif not is_moving and is_on_floor():
		current_weapon_state = WeaponState.IDLE
		gun2d.play("idle")
	elif is_jumping:
		current_weapon_state = WeaponState.FIRING_JUMP
		gun2d.play("jump")
	elif is_falling:
		current_weapon_state = WeaponState.FIRING_FALL
		gun2d.play("fall")

func Gun():
	if Input.is_action_pressed("Fire") and gundelay <= 0 and !Input.is_action_just_pressed("Melee"):
		if shield >= 1:
			gundelay = 0.3
			
			# Determinamos qué animación de disparo usar según el estado actual
			var fire_animation = "shot"  # Por defecto
			match current_weapon_state:
				WeaponState.WALKING:
					fire_animation = "shot_walk"
				WeaponState.IDLE:
					fire_animation = "shot_stand"
				WeaponState.FIRING_JUMP:
					fire_animation = "shot_jump"
				WeaponState.FIRING_FALL:
					fire_animation = "shot_fall"
			
			gun2d.play(fire_animation)
			animategun.stop()
			animategun.play("Fire")
			gunsound.play()
			gunfx.restart()
			shield -= 1
			emit_signal("shield_updated", shield)
			
			if ray.is_colliding():
				var collider = ray.get_collider()
				var collision_point = ray.get_collision_point()
				var collision_normal = ray.get_collision_normal()
				
				if collider.is_in_group("Enemy"):
					collider.TakeDamage(damage)
					var eff = blood.instantiate()
					get_parent().add_child(eff)
					eff.global_position = collision_point
				else:
					var eff = hit.instantiate()
					get_parent().add_child(eff)
					eff.global_position = collision_point
					
				if collider.is_in_group("Wall"):
					var decal = b_decal.instantiate()
					get_parent().add_child(decal)
					decal.global_transform.origin = collision_point
					decal.look_at(collision_point + collision_normal, Vector3.DOWN)

func _on_gun_animation_finished():
	if gun2d.animation.begins_with("shot"):
		# Después de disparar, volvemos al estado apropiado
		update_weapon_state()

func TakeDamage(damage: int):
	var damage_to_shield = min(damage, shield)
	var damage_to_health = damage - damage_to_shield
	
	shield -= damage_to_shield
	health -= damage_to_health
	
	# Emitir señales para actualizar UI
	emit_signal("health_updated", health)
	emit_signal("shield_updated", shield)
	
	# Efectos visuales
	if damage_to_shield > 0:
		play_shield_effect(damage_to_shield)
	if damage_to_health > 0:
		screen_blood.play("Pain")
	
	if health <= 0:
		died = true
		health = 0
		emit_signal("health_updated", 0)

func play_shield_effect(damage_amount: int):
	if shield > 0:
		screen_blue.play("ShieldHit")
	else:
		screen_blue.play("ShieldBreak")

func heal(amount: int):
	var new_health = health + amount
	health = min(new_health, 100)  # Máximo 100 de salud
	print("Salud restaurada: ", amount, ". Salud actual: ", health)
	emit_signal("health_updated", health)

func recharge_shield(amount: int):
	var new_shield = shield + amount
	shield = min(new_shield, max_shield)  # Máximo definido por max_shield
	print("Escudo recargado: ", amount, ". Escudo actual: ", shield)
	emit_signal("shield_updated", shield)

func castwall():
	if Input.is_action_pressed("ability1"):
		if hitbox.is_colliding():
			var collider = hitbox.get_collider()
			var collision_point = hitbox.get_collision_point()
			var collision_normal = hitbox.get_collision_normal()
			if collider.is_in_group("Wall"):
				
				var ws = wall_sprite.instantiate()
				get_parent().add_child(ws)
				ws.global_transform.origin = collision_point
				ws.look_at(collision_point + collision_normal, Vector3.DOWN)
