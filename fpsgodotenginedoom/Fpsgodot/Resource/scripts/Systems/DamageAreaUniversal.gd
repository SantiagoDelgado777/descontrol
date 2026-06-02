extends Area3D
class_name DamageAreaUniversal
@export var damage_per_second: int = 10
@export var damage_interval: float = 0.5  # Cada cuánto tiempo hace daño
@export var one_time: bool = false  # ¿Solo daña una vez al entrar?
@export var damage_type: String = "generic"  # "fire", "poison", "lava", "electric", etc.
@export var apply_knockback: bool = false
@export var knockback_strength: float = 5.0

# Efectos visuales opcionales
@export var effect_scene: PackedScene
@export var damage_number_color: Color = Color.RED

var affected_bodies: Dictionary = {}  # body -> timer
var damaged_bodies: Dictionary = {}   # Para one_time

func _ready():
	
	# Conectar señales
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	# Opcional: mostrar área de efecto (debug)
	if Engine.is_editor_hint():
		_show_debug_area()

func _on_body_entered(body: Node):
	# Verificar que puede recibir daño
	if not body.has_method("take_damage"):
		return
	
	# Para one_time: dañar solo una vez
	if one_time:
		if not damaged_bodies.has(body):
			_apply_damage(body)
			damaged_bodies[body] = true
		return
	
	# Para daño continuo: crear timer
	if not affected_bodies.has(body):
		var timer = Timer.new()
		timer.wait_time = damage_interval
		timer.one_shot = false
		timer.timeout.connect(_apply_damage.bind(body))
		add_child(timer)
		timer.start()
		
		affected_bodies[body] = timer
		
		# Aplicar daño inmediato al entrar
		_apply_damage(body)

func _on_body_exited(body: Node):
	if affected_bodies.has(body):
		var timer = affected_bodies[body]
		timer.stop()
		timer.queue_free()
		affected_bodies.erase(body)

func _apply_damage(body: Node):
	if not is_instance_valid(body):
		return
	
	# Calcular daño
	var damage_amount = damage_per_second * damage_interval
	
	# Aplicar daño
	if body.has_method("take_damage"):
		body.take_damage(damage_amount)
	
	# Aplicar knockback si está activado
	if apply_knockback and body.has_method("apply_knockback"):
		var direction = (body.global_position - global_position).normalized()
		direction.y = 0.5  # Un poco hacia arriba
		body.apply_knockback(direction * knockback_strength)
	
	# Efectos visuales
	_spawn_damage_effect(body.global_position, damage_amount)
	
	# Efecto específico por tipo de daño
	_spawn_type_effect(body.global_position)

func _spawn_damage_effect(position: Vector3, damage: int):
	# Mostrar número de daño flotante
	var label = Label3D.new()
	label.text = str(damage)
	label.font_size = 24
	label.modulate = damage_number_color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_modulate = Color.BLACK
	label.outline_size = 4
	
	get_tree().current_scene.add_child(label)
	label.global_position = position + Vector3(
		randf_range(-0.5, 0.5),
		1.0 + randf_range(0, 0.5),
		randf_range(-0.5, 0.5)
	)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + 1.5, 1.0)
	tween.tween_property(label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(label.queue_free)

func _spawn_type_effect(position: Vector3):
	match damage_type:
		"fire":
			_spawn_fire_effect(position)
		"poison":
			_spawn_poison_effect(position)
		"lava":
			_spawn_lava_effect(position)
		"electric":
			_spawn_electric_effect(position)
		"ice":
			_spawn_ice_effect(position)
		"acid":
			_spawn_acid_effect(position)
		_:
			if effect_scene:
				_spawn_generic_effect(position)

func _spawn_fire_effect(position: Vector3):
	# Puedes crear tus propias escenas de partículas o usar una simple
	var particles = preload("res://Resource/scenes/blood.tscn")  # Reemplazar con tu efecto de fuego
	if particles:
		var instance = particles.instantiate()
		get_tree().current_scene.add_child(instance)
		instance.global_position = position
		if instance.has_method("set_emitting"):
			instance.emitting = true
		await get_tree().create_timer(1.0).timeout
		if is_instance_valid(instance):
			instance.queue_free()

func _spawn_poison_effect(position: Vector3):
	var particles = preload("res://Resource/scenes/blood.tscn")  # Reemplazar con tu efecto de veneno
	if particles:
		var instance = particles.instantiate()
		get_tree().current_scene.add_child(instance)
		instance.global_position = position
		if instance.has_method("set_emitting"):
			instance.emitting = true
	else:
		# Fallback: sprite simple
		var sprite = Sprite3D.new()
		sprite.texture = preload("res://icon.svg")  # Reemplazar con textura de veneno
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.scale = Vector3(0.5, 0.5, 0.5)
		sprite.modulate = Color(0, 1, 0, 0.5)
		get_tree().current_scene.add_child(sprite)
		sprite.global_position = position
		
		var tween = create_tween()
		tween.tween_property(sprite, "scale", Vector3(1.5, 1.5, 1.5), 0.8)
		tween.tween_property(sprite, "modulate:a", 0.0, 0.8)
		tween.tween_callback(sprite.queue_free)

func _spawn_lava_effect(position: Vector3):
	var particles = preload("res://Resource/scenes/blood.tscn")  # Reemplazar con tu efecto de lava
	if particles:
		var instance = particles.instantiate()
		get_tree().current_scene.add_child(instance)
		instance.global_position = position
		if instance.has_method("set_emitting"):
			instance.emitting = true

func _spawn_electric_effect(position: Vector3):
	var particles = preload("res://Resource/scenes/blood.tscn")  # Reemplazar con tu efecto eléctrico
	if particles:
		var instance = particles.instantiate()
		get_tree().current_scene.add_child(instance)
		instance.global_position = position
		if instance.has_method("set_emitting"):
			instance.emitting = true

func _spawn_ice_effect(position: Vector3):
	var particles = preload("res://Resource/scenes/blood.tscn")  # Reemplazar con tu efecto de hielo
	if particles:
		var instance = particles.instantiate()
		get_tree().current_scene.add_child(instance)
		instance.global_position = position
		if instance.has_method("set_emitting"):
			instance.emitting = true

func _spawn_acid_effect(position: Vector3):
	var particles = preload("res://Resource/scenes/blood.tscn")  # Reemplazar con tu efecto de ácido
	if particles:
		var instance = particles.instantiate()
		get_tree().current_scene.add_child(instance)
		instance.global_position = position
		if instance.has_method("set_emitting"):
			instance.emitting = true

func _spawn_generic_effect(position: Vector3):
	if effect_scene:
		var instance = effect_scene.instantiate()
		get_tree().current_scene.add_child(instance)
		instance.global_position = position
		
		# Auto-eliminar después de un tiempo
		await get_tree().create_timer(2.0).timeout
		if is_instance_valid(instance):
			instance.queue_free()

# Para depuración: mostrar el área en el editor
func _show_debug_area():
	var mesh_instance = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	if $CollisionShape3D and $CollisionShape3D.shape:
		if $CollisionShape3D.shape is SphereShape3D:
			sphere.radius = $CollisionShape3D.shape.radius
		else:
			sphere.radius = 1.0
	else:
		sphere.radius = 1.0
	sphere.height = sphere.radius * 2
	mesh_instance.mesh = sphere
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1, 0, 0, 0.3)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_instance.material_override = material
	
	add_child(mesh_instance)
	mesh_instance.position = Vector3.ZERO

# Función para cambiar el color del número de daño según el tipo
func get_damage_color() -> Color:
	match damage_type:
		"fire":
			return Color(1, 0.5, 0)  # Naranja
		"poison":
			return Color(0, 1, 0)    # Verde
		"lava":
			return Color(1, 0.3, 0)  # Rojo-naranja
		"electric":
			return Color(0.5, 0.8, 1)  # Azul claro
		"ice":
			return Color(0.7, 0.9, 1)  # Azul hielo
		"acid":
			return Color(0.6, 1, 0.3)  # Verde lima
		_:
			return damage_number_color
