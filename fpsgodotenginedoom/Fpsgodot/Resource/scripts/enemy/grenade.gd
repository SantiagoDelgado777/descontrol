extends RigidBody3D

@export var explosion_damage: int = 35
@export var explosion_radius: float = 6.0
@export var fuse_time: float = 3.0
@export var explosion_force: float = 30.0

var timer: float = 0.0
var has_exploded: bool = false
var collision_cooldown: float = 0.1

# Efectos visuales
@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var light: OmniLight3D = $OmniLight3D
@onready var particles: GPUParticles3D = $GPUParticles3D

# Material para el parpadeo
var blink_material: StandardMaterial3D

func _ready():
	# Configurar físicas
	gravity_scale = 1.0
	contact_monitor = true
	max_contacts_reported = 5
	
	# Configurar capas de colisión
	collision_layer = 2
	collision_mask = 1
	
	# Iniciar timer
	timer = 0.0
	has_exploded = false
	
	# Configurar luz
	if light:
		light.light_color = Color(1.0, 0.5, 0.1)
		light.omni_range = 3.0
		light.visible = true
	
	# Configurar partículas
	if particles:
		particles.emitting = true
	
	# Preparar material para parpadeo
	prepare_blink_material()

func prepare_blink_material():
	if mesh:
		# Crear un nuevo material si no existe
		blink_material = StandardMaterial3D.new()
		
		# Configurar propiedades iniciales del material
		blink_material.albedo_color = Color(0.5, 0.3, 0.1)  # Color marrón inicial
		blink_material.metallic = 0.1
		blink_material.roughness = 0.8
		
		# Asignar material al mesh
		mesh.material_override = blink_material

func _physics_process(delta):
	timer += delta
	
	# Efecto de parpadeo
	update_blink_effect(delta)
	
	# Explosión
	if timer >= fuse_time and not has_exploded:
		explode()

func update_blink_effect(delta):
	if timer >= fuse_time * 0.7 and blink_material:
		var blink_speed = 10.0
		var blink = sin(timer * blink_speed) * 0.5 + 0.5
		
		# Actualizar color - FORMA CORRECTA
		blink_material.albedo_color = Color(1.0, blink, 0.1)
		
		# Actualizar luz
		if light:
			light.light_energy = 1.0 + blink * 2.0

func _on_body_entered(body):
	if timer > collision_cooldown and not has_exploded:
		if body.is_in_group("Player") or body.is_in_group("Enemy"):
			fuse_time = min(fuse_time, 0.1)
		elif linear_velocity.length() > 5.0:
			fuse_time = min(fuse_time, 0.5)

func explode():
	if has_exploded:
		return
	
	has_exploded = true
	
	# Desactivar físicas
	freeze = true
	collision_layer = 0
	collision_mask = 0
	
	# Aplicar daño
	apply_explosion_damage()
	
	# Efectos
	spawn_explosion_effect()
	play_explosion_sound()
	
	# Limpiar
	await get_tree().create_timer(2.0).timeout
	queue_free()

func apply_explosion_damage():
	var bodies = get_tree().get_nodes_in_group("Player")
	var enemies = get_tree().get_nodes_in_group("Enemy")
	var all_targets = bodies + enemies
	
	for target in all_targets:
		if not is_instance_valid(target):
			continue
		
		var distance = target.global_position.distance_to(global_position)
		if distance <= explosion_radius:
			var damage_multiplier = 1.0 - (distance / explosion_radius)
			var final_damage = int(explosion_damage * damage_multiplier)
			
			if target.has_method("take_damage"):
				target.take_damage(final_damage)
			
			if target is RigidBody3D:
				var direction = (target.global_position - global_position).normalized()
				var force = direction * explosion_force * (1.0 - distance / explosion_radius)
				target.apply_central_impulse(force)

func spawn_explosion_effect():
	var explosion_scene = preload("res://Resource/scenes/infiernolaboral/explosion.tscn")
	var explosion = explosion_scene.instantiate()
	
	get_parent().add_child(explosion)
	explosion.global_position = global_position
	explosion.scale = Vector3.ONE * (explosion_radius / 5.0)
	
	explosion.queue_free()

func play_explosion_sound():
	var sound = preload("res://Resource/assets/Sounds/Impacts/explosion.wav")
	var audio_player = AudioStreamPlayer3D.new()
	
	get_parent().add_child(audio_player)
	audio_player.stream = sound
	audio_player.unit_size = 10.0
	audio_player.global_position = global_position
	audio_player.play()
	
	audio_player.finished.connect(audio_player.queue_free)
