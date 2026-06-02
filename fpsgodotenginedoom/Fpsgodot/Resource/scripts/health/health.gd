extends Area3D

@export var heal_amount: int = 25
@export var heal_shield: bool = false  # True para curar escudo, False para curar salud
@export var rotation_speed: float = 2.0
@export var float_height: float = 0.5
@export var float_speed: float = 2.0

@onready var mesh_instance = $MeshInstance3D
@onready var collision_shape = $CollisionShape3D
@onready var healthsound = $AudioStreamPlayer3D

var original_y: float
var time: float = 0.0

func _ready():
	original_y = global_position.y
	# Conectar la señal de body_entered
	body_entered.connect(_on_body_entered)
	
	# DEBUG: Verificar configuración de sonido
	if healthsound:
		if healthsound.stream:
			print("✅ HealthPickup - Sonido cargado: ", healthsound.stream.resource_path)
		else:
			print("❌ HealthPickup - AudioStreamPlayer3D no tiene stream asignado")

func _process(delta):
	# Animación de flotación y rotación
	time += delta
	
	# Rotación
	mesh_instance.rotate_y(rotation_speed * delta)
	
	# Flotación
	var new_y = original_y + sin(time * float_speed) * float_height
	global_position.y = new_y

func _on_body_entered(body):
	# Verificar si el cuerpo que colisionó es el jugador
	if body.is_in_group("Player"):
		# Desactivar colisión inmediatamente para evitar múltiples triggers
		collision_shape.set_deferred("disabled", true)
		
		# Ocultar visualmente
		mesh_instance.hide()
		
		heal_player(body)

func heal_player(player):
	# DESACTIVAR COLISIÓN PRIMERO para evitar múltiples triggers
	collision_shape.set_deferred("disabled", true)
	
	if heal_shield:
		# Curar escudo
		if player.has_method("recharge_shield"):
			player.recharge_shield(heal_amount)
			
			# Reproducir sonido y esperar
			if healthsound and healthsound.stream:
				healthsound.play()
				await healthsound.finished
			else:
				print("⚠️ HealthPickup - No hay sonido para reproducir")
				
			print("Escudo curado: +", heal_amount)
		else:
			print("El jugador no tiene método recharge_shield")
	else:
		# Curar salud
		if player.has_method("heal"):
			player.heal(heal_amount)
			
			# Reproducir sonido y esperar
			if healthsound and healthsound.stream:
				healthsound.play()
				await healthsound.finished
			else:
				print("⚠️ HealthPickup - No hay sonido para reproducir")
				
			print("Salud curada: +", heal_amount)
		else:
			print("El jugador no tiene método heal")
	
	# Eliminar después del sonido
	queue_free()
