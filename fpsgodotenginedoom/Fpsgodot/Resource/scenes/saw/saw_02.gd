extends RigidBody3D

@export var speed: Vector3 = Vector3(2.0, 0, 0)
@export var max_distance: float = 10.0

var initial_position: Vector3
var direction: int = 1

func _ready():
	initial_position = global_transform.origin
	linear_velocity = speed * direction

func _physics_process(delta):
	if abs(global_transform.origin.x - initial_position.x) > max_distance:
		direction *= -1
		linear_velocity = speed * direction

func _on_body_entered(body):
	if body.is_in_group("Player"):
		direction *= -1
		linear_velocity = speed * direction
