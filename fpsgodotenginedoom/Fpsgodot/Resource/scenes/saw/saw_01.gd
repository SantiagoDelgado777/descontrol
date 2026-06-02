extends RigidBody3D

@export var move_height: float = 3.0
@export var speed: float = 1.5

var initial_position: Vector3
var moving_up: bool = true

func _ready():
	initial_position = global_transform.origin
	# Congela el RigidBody para controlarlo manualmente
	freeze = true

func _physics_process(delta):
	var target_position = initial_position + (Vector3.UP * move_height if moving_up else Vector3.DOWN * move_height)
	var direction = (target_position - global_position).normalized()
	var distance = global_position.distance_to(target_position)
	
	if distance > 0.1:
		var motion = direction * speed * delta
		var collision = move_and_collide(motion)
		
		# Si choca con algo, cambiar dirección
		if collision:
			moving_up = !moving_up
	else:
		moving_up = !moving_up
