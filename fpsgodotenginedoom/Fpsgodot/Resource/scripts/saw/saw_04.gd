extends RigidBody3D

@export var speed: float = 10.0
@export var reset_time: float = 3.0

var timer: float = 0.0
var active: bool = false
var initial_position: Vector3

func _ready():
	initial_position = global_transform.origin
	set_process(true)

func _process(delta):
	if not active:
		timer += delta
		if timer >= reset_time:
			activate()

func activate():
	active = true
	visible = true
	$CollisionShape3D.disabled = false
	linear_velocity = -global_transform.basis.z * speed  # Dispara hacia adelante

func _on_body_entered(body):
	if body.is_in_group("Player"):
		body.take_damage()
	reset_arrow()

func reset_arrow():
	active = false
	timer = 0.0
	visible = false
	$CollisionShape3D.disabled = true
	global_transform.origin = initial_position
	linear_velocity = Vector3.ZERO
