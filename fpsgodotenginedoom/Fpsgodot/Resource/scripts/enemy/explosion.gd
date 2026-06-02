# explosion.gd
extends Node3D

@export var damage: int = 30
@export var radius: float = 5.0
@export var duration: float = 1.0
@export var shake_intensity: float = 0.5
@export var damage_type: String = "explosive"  # Puede ser "explosive", "fire", "plasma"

@onready var particles: GPUParticles3D = $GPUParticles3D
@onready var light: OmniLight3D = $OmniLight3D
@onready var audio: AudioStreamPlayer3D = $AudioStreamPlayer3D
@onready var collision_area: Area3D = $Area3D

var has_damaged: bool = false
var timer: float = 0.0

func _ready():
	# Configurar el área de daño
	collision_area.scale = Vector3.ONE * radius
	
	# Reproducir sonido
	if audio:
		audio.play()
		audio.finished.connect(_on_audio_finished)
	
	# Iniciar partículas
	if particles:
		particles.emitting = true
	
	# Configurar luz
	if light:
		light.light_energy = 3.0
	
	# Aplicar daño inmediatamente
	apply_damage()
	
	# Opcional: Aplicar efecto de pantalla shake
	apply_screen_shake()
	
	print("💥 Explosión creada - Daño: ", damage, " | Radio: ", radius)

func _process(delta):
	timer += delta
	
	# Atenuar luz con el tiempo
	if light:
		light.light_energy = max(0.0, 3.0 - (timer / duration * 3.0))
	
	# Destruir después de la duración
	if timer >= duration:
		if particles and particles.emitting:
			# Esperar a que terminen las partículas
			await get_tree().create_timer(particles.lifetime).timeout
		queue_free()

func apply_damage():
	if has_damaged:
		return
	
	has_damaged = true
	
	# Buscar todos los cuerpos en el área
	var bodies = collision_area.get_overlapping_bodies()
	
	for body in bodies:
		# Aplicar daño al jugador
		if body.is_in_group("Player"):
			var distance = global_position.distance_to(body.global_position)
			var distance_factor = max(0.0, 1.0 - (distance / radius))
			
			# Daño reducido por distancia
			var calculated_damage = int(damage * distance_factor)
			
			if calculated_damage > 0:
				print("💥 Explosión dañó al jugador: ", calculated_damage, " (Distancia: ", distance, ")")
				
				if body.has_method("take_damage"):
					body.take_damage(calculated_damage)
				
				# Aplicar fuerza de empuje
				if body is CharacterBody3D:
					var direction = (body.global_position - global_position).normalized()
					body.velocity += direction * 10.0 * distance_factor
		
		# Dañar otros enemigos (daño amistoso opcional)
		elif body.is_in_group("Enemy") and damage_type != "friendly":
			if body.has_method("take_damage"):
				body.take_damage(int(damage * 0.5))  # 50% de daño a aliados
		
		# Destruir objetos destructibles
		elif body.has_method("take_explosive_damage"):
			body.take_explosive_damage(damage)

func apply_screen_shake():
	# Enviar señal para shake de cámara
	var camera_shake_manager = get_tree().get_first_node_in_group("CameraShakeManager")
	if camera_shake_manager and camera_shake_manager.has_method("apply_shake"):
		camera_shake_manager.apply_shake(shake_intensity, 0.3)
	else:
		# Alternativa: buscar cámara directamente
		var camera = get_viewport().get_camera_3d()
		if camera and camera.has_method("apply_shake"):
			camera.apply_shake(shake_intensity, 0.3)

func _on_area_3d_body_entered(body):
	# Esto se llama cuando un cuerpo entra en el área
	# Puedes usarlo para efectos adicionales
	pass

func _on_audio_finished():
	# El audio terminó, podemos limpiar si es necesario
	pass

# Función para configurar desde fuera
func setup_explosion(new_damage: int, new_radius: float):
	damage = new_damage
	radius = new_radius
	
	# Reconfigurar el área
	if collision_area:
		collision_area.scale = Vector3.ONE * radius

# Señal para efectos visuales adicionales
signal explosion_finished

func _on_particles_finished():
	explosion_finished.emit()
