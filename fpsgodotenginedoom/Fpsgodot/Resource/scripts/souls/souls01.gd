extends CharacterBody3D


@onready var body = $CollisionShape3D
@onready var animate = $AnimationPlayer
var health : int = 1
var died : bool = false
var seeing : bool = false
var targetDetected : bool = false
var firedelay : float = 0.0
var targetdeleted : bool = false

const hit = preload("res://Resource/scenes/hit.tscn")
const blood = preload("res://Resource/scenes/blood.tscn")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	if died:
		body.disabled = true
		#sight.hide()
		
		
		return



func TakeDamage(damage : int):
	if died:
		return
	health -=damage
	if health<= 0:
		died = true
		#enemyAnim.stop()
		animate.play("died")
		#emit_signal("isdied")
