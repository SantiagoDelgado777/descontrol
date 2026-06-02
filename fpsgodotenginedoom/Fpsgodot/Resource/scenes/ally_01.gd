extends CharacterBody3D

#signal isdied


@export var target : Node3D
@onready var enemyAnim = $Soldier/AnimationPlayer
@onready var nav = $NavigationAgent3D
@onready var sight = $RayCast3D
@onready var firefx = $Soldier/Armature/Skeleton3D/BoneAttachment3D/FireEffect
@onready var firesound = $Fire
@onready var body = $CollisionShape3D



var health : int = 100
var died : bool = false
var seeing : bool = false
var targetDetected : bool = false
var firedelay : float = 0.0
var targetdeleted : bool = false


const hit = preload("res://Resource/scenes/hit.tscn")
const blood = preload("res://Resource/scenes/blood.tscn")



func _physics_process(delta: float) -> void:
	
	if died:
		body.disabled = true
		sight.hide()
		
		
		return
	if target == null:
		return  # Sale de la función si no hay target
	
	sight.look_at(target.global_position + Vector3(0,1.6,0))
	sight.rotation.y = clamp(sight.rotation.y, -PI/2, PI/2)
	if sight.is_colliding():
		if sight.get_collider() == target:
			targetDetected =true
			seeing = true
		else:
			seeing = false
	else:
		seeing = false
		
	if targetDetected :
		rotate_y(sight.rotation.y * delta)
		
	if targetDetected and !targetdeleted:
		if seeing:
			enemyAnim.play("Fire")
			velocity = Vector3.ZERO
			if firedelay <=0:
				firedelay = 0.5
				Fire()
				
		else:
			enemyAnim.play("Run")
			Run()
	else:
		velocity = Vector3.ZERO
		enemyAnim.play("idle")
	firedelay -= delta
	move_and_slide()


func Run():
	nav.target_position = target.global_position
	var currentpos = global_position
	var nextpos = nav.get_next_path_position()
	var vel = Vector3(nextpos - currentpos).normalized() * 3 # speed
	velocity = velocity.move_toward(vel, 0.3)

func Fire():
	firefx.restart()
	firesound. play()
	if sight.is_colliding():
		if sight.get_collider() == target:
			target.TakeDamage(2)
			print(target.health)
			if target.health <= 0:
				targetdeleted = true
			
				var eff = blood.instantiate()
				get_parent().add_child(eff)
				eff.global_position = sight.get_collision_point()
			else:
				var eff = hit.instantiate()
				get_parent().add_child(eff)
				eff.global_position = sight.get_collision_point()
				
	
func TakeDamage(damage : int):
	if died:
		return
	health -=damage
	if health<= 0:
		died = true
		enemyAnim.stop()
		enemyAnim.play("Die")
		#emit_signal("isdied")
