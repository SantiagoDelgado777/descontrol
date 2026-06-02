extends CharacterBody2D
class_name Player2D

@export var shot : PackedScene = preload ("res://Resource/scenes/shot2D.tscn")
@export var shot2 : PackedScene = preload ("res://Resource/scenes/shot2D2.tscn")
@onready var screensize = get_viewport_rect().size #retorna tamaño de la ventana 
#onready Esto lo que hace es asignarle un valor cuando la escena es instanciada, com osi fuera en funcino ready.


const SPEED = 256.0 
#const JUMP_VELOCITY = -400.0

func _process(_delta):
	anim_ctrl()
	motion_ctr()

func _input(event):
	if event .is_action_pressed("ui_accept"):
		shoot_ctrl()
		#shoot_ctrl2()

func anim_ctrl() -> void:
#Indico mayor o menor que 0 en lugar de poner igual a 1 o -1 porque recuerden que tambien nos podemos mover en diagonal , por lo tanto , en esos casos seria diferente a 1 o -1
	if GLOBAL.get_axis().x > 0:
		$SpaceShip.animation = "Up"
	elif GLOBAL.get_axis().x < 0:
		$SpaceShip.animation = "Down"
	else:
		$SpaceShip.animation = "Idle"
	
func motion_ctr() ->void:
	#velocity es un Vecto2,por eso se pone, .x o .y al final
	velocity.x = GLOBAL.get_axis().x * SPEED
	velocity.y = GLOBAL.get_axis().y * -SPEED
	move_and_slide()
	
	position.x = clamp(position.x, 0, screensize.x)
	position.y = clamp(position.y, 0, screensize.y)

func shoot_ctrl() ->void:
	$Flash.play("Flash")
	$Settings/AudioShot.play()
	
	var shot_instance = shot.instantiate()
	shot_instance.global_position = $Settings/ShootSpawn.global_position
	get_tree().call_group("Level", "add_child", shot_instance)

func shoot_ctrl2() ->void:
	pass
	#$Flash.play("Flash")
	#$Settings/AudioShot.play()
	
	#ar shot_instance = shot2.instantiate()
	#shot_instance.global_position = $Settings/ShootSpawn2.global_position
	#get_tree().call_group("Level", "add_child", shot_instance)







#func _physics_process(delta: float) -> void:
	# Add the gravity.
	#if not is_on_floor():
	#	velocity += get_gravity() * delta

	# Handle jump.
	#if Input.is_action_just_pressed("ui_accept") and is_on_floor():
	#	velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	#var direction := Input.get_axis("ui_left", "ui_right")
	#if direction:
	#	velocity.x = direction * SPEED
	#else:
	#	velocity.x = move_toward(velocity.x, 0, SPEED)
