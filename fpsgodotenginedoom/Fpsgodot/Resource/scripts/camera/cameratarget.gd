extends CharacterBody3D

@onready var head =  $Head #Con onready agregamos la variable cabeza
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

#Sistem Life#########################
var health : int = 5
var shield : int = 50
var max_shield : int = 100
var died : bool = false

###### WEAPONE SISTEM ########
var gundelay : float  = 0.1
var sensitivy : float = 0.005
var melee_damage : int = 50

######mOVEMENT######
var directionmove = Vector3()
var SPEED = 11
const JUMP_VELOCITY = 11
##variables###
var movement_speed = SPEED
var jump_force = JUMP_VELOCITY
var damage = 500
var god_mode = false
#const STAIR_SPEED = 7.0  # Velocidad reducida en escaleras
#var is_on_stairs := false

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

func _ready() -> void:
	
	add_to_group("Player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Conectamos la señal de animation_finished para transiciones suaves
	if gun2d.has_signal("animation_finished"):
		gun2d.animation_finished.connect(_on_gun_animation_finished)
func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			rotate_y(-event.relative.x * sensitivy) 
			head.rotate_x(-event.relative.y * sensitivy)
			head.rotation.x = clamp(head.rotation.x,-PI/2,PI/2)

func _physics_process(delta: float) -> void:
	if died:
		head.position.y = 0.5
		return
	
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
	
	Gun()
	#castwall()
	gundelay -= delta
	move_and_slide()

# Función para actualizar el estado del arma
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

# Función que se llama cuando termina una animación de disparo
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
	
	#update_ui()

func play_shield_effect(damage_amount: int):
	if shield > 0:
		screen_blue.play("ShieldHit")
	else:
		screen_blue.play("ShieldBreak")



# Función para curar al jugador
func heal(amount: int):
	var new_health = health + amount
	health = min(new_health, 100)  # Máximo 100 de salud
	print("Salud restaurada: ", amount, ". Salud actual: ", health)
	emit_signal("health_updated", health)

# Función para recargar escudo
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
