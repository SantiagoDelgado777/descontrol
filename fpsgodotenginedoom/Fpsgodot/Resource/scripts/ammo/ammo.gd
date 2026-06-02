extends Area3D

@export var ammo_amount: int = 30  # Cantidad de balas que da este item
@export var rotation_speed: float = 3.0  # Velocidad de rotación más rápida para diferenciarlo
@export var float_height: float = 0.3
@export var float_speed: float = 3.0

@onready var mesh_instance = $MeshInstance3D
@onready var collision_shape = $CollisionShape3D
@onready var ammo_sound = $AudioStreamPlayer3D
@onready var pickup_particles = $PickupParticles  # Opcional: partículas al recoger

var original_y: float
var time: float = 0.0

func _ready():
	original_y = global_position.y
	# Conectar la señal de body_entered
	body_entered.connect(_on_body_entered)
	
	# Configurar color diferente para munición (opcional)
	set_ammo_material()
	
	# DEBUG: Verificar configuración
	print("✅ AmmoPickup inicializado - Cantidad: ", ammo_amount)

func _process(delta):
	# Animación de flotación y rotación
	time += delta
	
	# Rotación más rápida que los health packs
	mesh_instance.rotate_y(rotation_speed * delta)
	
	# Flotación
	var new_y = original_y + sin(time * float_speed) * float_height
	global_position.y = new_y
	
	# Efecto de pulso opcional
	var pulse = 1.0 + sin(time * 2.0) * 0.1
	mesh_instance.scale = Vector3(pulse, pulse, pulse)

func _on_body_entered(body):
	# Verificar si el cuerpo que colisionó es el jugador
	if body.is_in_group("Player"):
		# Desactivar colisión inmediatamente para evitar múltiples triggers
		collision_shape.set_deferred("disabled", true)
		
		# Ocultar visualmente
		mesh_instance.hide()
		
		give_ammo(body)

func give_ammo(player):
	# DESACTIVAR COLISIÓN PRIMERO para evitar múltiples triggers
	collision_shape.set_deferred("disabled", true)
	
	if player.has_method("add_ammo"):
		# Añadir munición - ESTA FUNCIÓN EMITE LA SEÑAL reserve_ammo_updated
		player.add_ammo(ammo_amount)
		
		# Reproducir sonido
		if ammo_sound:
			ammo_sound.play()
			await ammo_sound.finished
		
		print("✅ Munición obtenida: +", ammo_amount, " balas")
		
		# Mostrar subtítulo
		if SubtitleManager:
			SubtitleManager.display("Munición: +" + str(ammo_amount) + " balas", 2.0)
		
		# Reproducir partículas si existen
		if pickup_particles:
			pickup_particles.emitting = true
			await get_tree().create_timer(0.5).timeout
	else:
		print("❌ El jugador no tiene método add_ammo")
	
	# Eliminar después del sonido y efectos
	queue_free()

func play_pickup_effects():
	# Reproducir partículas si existen
	if pickup_particles:
		pickup_particles.emitting = true
		# Esperar un poco para que las partículas se muestren
		await get_tree().create_timer(0.5).timeout

func set_ammo_material():
	# Opcional: Cambiar el material para que se distinga de los health packs
	# Puedes usar un material naranja/amarillo para la munición
	if mesh_instance and mesh_instance.mesh:
		# Crear un material temporal naranja
		var ammo_material = StandardMaterial3D.new()
		ammo_material.albedo_color = Color(1.0, 0.6, 0.0)  # Naranja
		ammo_material.emission_enabled = true
		ammo_material.emission = Color(0.5, 0.3, 0.0)  # Emisión naranja tenue
		ammo_material.emission_energy = 0.5
		mesh_instance.material_override = ammo_material

# Función para cambiar la cantidad de balas en tiempo de ejecución
func set_ammo_amount(amount: int):
	ammo_amount = amount

# Función para obtener la cantidad actual de balas
func get_ammo_amount() -> int:
	return ammo_amount
