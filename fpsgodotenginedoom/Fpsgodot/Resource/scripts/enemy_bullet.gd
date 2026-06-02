extends Area3D

var speed = 30.0
var damage = 10
var velocity = Vector3.ZERO

func _ready():
	# Configurar temporizador de vida útil
	var timer = Timer.new()
	timer.wait_time = 3.0  # Destruir después de 3 segundos
	timer.one_shot = true
	timer.connect("timeout", Callable(self, "queue_free"))
	add_child(timer)
	timer.start()

func set_velocity(new_velocity):
	velocity = new_velocity

func _physics_process(delta):
	# Mover la bala
	global_translate(velocity * delta)

func _on_body_entered(body):
	if body.is_in_group("Player"):
		body.take_damage(damage)
		queue_free()
	elif not body.is_in_group("Enemy"):  # No colisionar con otros enemigos
		queue_free()
