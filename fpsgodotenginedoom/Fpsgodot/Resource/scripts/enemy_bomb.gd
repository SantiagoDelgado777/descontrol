extends CharacterBody3D
class_name EnemyBomb

### **CONFIGURACIÓN EXPORTABLE (EDITOR)** ###
@export var countdown_time: float = 5.0      # Tiempo en segundos antes de explotar
@export var explosion_damage: int = 30      # Daño máximo en el centro de la explosión
@export var explosion_radius: float = 3.0   # Radio de efecto de la explosión
@export var warning_color: Color = Color.RED # Color de advertencia antes de explotar

### **VARIABLES INTERNAS** ###
var is_exploding: bool = false              # Indica si ya está explotando
var player_in_range: bool = false           # True si el jugador está en el área de daño
var player_ref: Node3D = null               # Referencia al jugador (si está en rango)

### **REFERENCIAS A NODOS** ###
@onready var explosion_timer: Timer = $ExplosionTimer          # Temporizador de explosión
@onready var collision_shape: CollisionShape3D = $CollisionShape3D  # Colisión física
@onready var mesh_instance: MeshInstance3D = $MeshInstance3D   # Modelo 3D de la bomba
@onready var warning_particles: GPUParticles3D = $WarningParticles  # Partículas de advertencia

### **FUNCIÓN READY (INICIALIZACIÓN)** ###
func _ready():
	# Configurar el temporizador de explosión
	explosion_timer.wait_time = countdown_time
	explosion_timer.timeout.connect(_on_explosion_timer_timeout)  # Conectar señal
	explosion_timer.start()  # Iniciar cuenta regresiva
	
	# Configurar partículas de advertencia con el color elegido
	warning_particles.emitting = true  # Activar emisión
	set_particle_color(warning_color)  # Cambiar color (solución al error)
	
	# Iniciar efecto de parpadeo en el modelo
	start_warning_effect()

### **FUNCIÓN PARA CAMBIAR EL COLOR DE LAS PARTÍCULAS** ###
func set_particle_color(color: Color):
	if warning_particles:
		var material = warning_particles.process_material
		if material is ParticleProcessMaterial:
			var new_material = material.duplicate()  # Duplicar para no modificar el original
			new_material.color = color               # Asignar nuevo color
			warning_particles.process_material = new_material  # Aplicar material

### **EFECTO DE PULSO/ADVERTENCIA (PARPADEO)** ###
func start_warning_effect():
	var tween = create_tween().set_loops()  # Tween infinito hasta la explosión
	tween.tween_property(mesh_instance, "material_override:albedo_color", warning_color, 0.5)  # Cambiar a rojo
	tween.tween_property(mesh_instance, "material_override:albedo_color", Color.WHITE, 0.5)   # Volver a blanco

### **FÍSICA DEL ENEMIGO (PROCESO CADA FRAME)** ###
func _physics_process(delta):
	if is_exploding:
		return  # Si ya está explotando, no hacer nada
	
	# Si el jugador está en rango, aplicar daño continuo
	if player_in_range and player_ref != null and player_ref.has_method("take_damage"):
		player_ref.take_damage(5 * delta)  # Daño por segundo (5 DPS)

### **CUANDO TERMINA LA CUENTA REGRESIVA (EXPLOSIÓN)** ###
func _on_explosion_timer_timeout():
	is_exploding = true  # Marcar como explotando
	explode()            # Ejecutar lógica de explosión

### **LÓGICA DE EXPLOSIÓN (DAÑO EN ÁREA)** ###
func explode():
	print("¡BOOM! La bomba ha explotado")
	
	# Buscar todos los cuerpos en el radio de explosión
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = collision_shape.shape
	query.transform = global_transform
	query.collision_mask = collision_mask  # Usar la misma máscara de colisión
	
	var results = space_state.intersect_shape(query)  # Obtener resultados
	
	# Aplicar daño a todos los objetos en el área
	for result in results:
		if result.collider.is_in_group("Player") and result.collider.has_method("take_damage"):
			var distance = global_position.distance_to(result.collider.global_position)
			var damage_multiplier = 1.0 - min(distance / explosion_radius, 1.0)  # Daño disminuye con la distancia
			var final_damage = explosion_damage * damage_multiplier
			result.collider.take_damage(final_damage)
	
	# Aquí irían efectos adicionales (sonido, partículas, pantalla de sacudida)
	
	queue_free()  # Eliminar la bomba después de explotar

### **DETECCIÓN DE JUGADOR EN ÁREA DE DAÑO** ###
func _on_damage_area_body_entered(body: Node3D):
	if body.is_in_group("Player"):
		player_in_range = true
		player_ref = body  # Guardar referencia al jugador

func _on_damage_area_body_exited(body: Node3D):
	if body.is_in_group("Player"):
		player_in_range = false
		player_ref = null  # Eliminar referencia si el jugador sale
