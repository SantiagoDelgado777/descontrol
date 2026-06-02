extends Node3D

# Señales
signal weapon_spawned(weapon_type, position)

# Configuración
var spawnable_weapons: Array = [3, 4, 5, 6, 7, 8, 9, 10, 100, 101, 102, 200, 201, 202]
var spawn_force: float = 5.0
var spawn_angle_variation: float = 30.0
var pickup_lifetime: float = 30.0
var spawn_height_offset: float = 0.5

# Referencias
var pickup_scene: PackedScene = preload("res://Resource/scenes/items/PistolaPickup.tscn")
var is_firing: bool = false

func setup(config: Dictionary):
	spawnable_weapons = config.get("spawnable_weapons", spawnable_weapons)
	spawn_force = config.get("spawn_force", spawn_force)
	spawn_angle_variation = config.get("spawn_angle_variation", spawn_angle_variation)
	pickup_lifetime = config.get("pickup_lifetime", pickup_lifetime)
	spawn_height_offset = config.get("spawn_height_offset", spawn_height_offset)

func fire(ray: RayCast3D, head: Node3D) -> bool:
	if is_firing:
		return false
	
	is_firing = true
	
	# 1. Verificar si hay superficie
	if not ray or not ray.is_colliding():
		is_firing = false
		return false
	
	var collision_point = ray.get_collision_point()
	var collision_normal = ray.get_collision_normal()
	
	# 2. Seleccionar arma aleatoria
	var weapon_to_spawn = get_random_weapon()
	if weapon_to_spawn == -1:
		is_firing = false
		return false
	
	# 3. Calcular posición de spawn
	var spawn_position = collision_point + (collision_normal * spawn_height_offset)
	
	# 4. Instanciar el pickup
	var pickup_instance = spawn_weapon_pickup(weapon_to_spawn, spawn_position, collision_normal)
	
	if pickup_instance:
		weapon_spawned.emit(weapon_to_spawn, spawn_position)
		print("🎲 Arma generada: ", get_weapon_name(weapon_to_spawn))
	
	# Resetear después de un breve momento
	get_tree().create_timer(0.1).timeout.connect(func(): is_firing = false)
	
	return true

func get_random_weapon() -> int:
	if spawnable_weapons.is_empty():
		return -1
	
	return spawnable_weapons[randi() % spawnable_weapons.size()]

func spawn_weapon_pickup(weapon_type: int, position: Vector3, normal: Vector3) -> Node3D:
	if not pickup_scene:
		print("❌ Error: No se pudo cargar PistolaPickup.tscn")
		return null
	
	# Instanciar el pickup
	var pickup = pickup_scene.instantiate()
	get_tree().current_scene.add_child(pickup)
	
	# 🔥 FORMA SIMPLE Y SEGURA de asignar el tipo de arma
	# Opción 1: Asignar directamente si tiene la propiedad exportada
	if "weapon_type" in pickup:
		pickup.weapon_type = weapon_type
		print("✅ Pickup configurado con arma tipo: ", weapon_type)
	else:
		print("⚠️ El pickup no tiene propiedad weapon_type")
	
	# Opción 2: Usar setter si existe
	if pickup.has_method("set_weapon_type"):
		pickup.set_weapon_type(weapon_type)
		print("✅ Usando set_weapon_type()")
	
	# Posicionar
	pickup.global_position = position
	
	# Añadir efecto visual de "aparición"
	add_spawn_effect(pickup)
	
	# Añadir fuerza de lanzamiento
	add_throw_force(pickup)
	
	return pickup

func add_spawn_effect(pickup: Node3D):
	# Escala inicial 0 y aumentar
	pickup.scale = Vector3.ZERO
	
	var tween = create_tween()
	#tween.tween_property(pickup, "scale", Vector3.ONE, 0.3).set_ease(Tween.EASE_OUT_BOUNCE)
	
	# Rotar suavemente
	tween.parallel().tween_property(pickup, "rotation:y", pickup.rotation.y + PI * 2, 0.5)

func add_throw_force(pickup: Node3D):
	# Verificar si es RigidBody (tiene propiedades de física)
	if pickup is RigidBody3D:
		# Dirección aleatoria
		var direction = Vector3.UP
		direction = direction.rotated(Vector3.RIGHT, deg_to_rad(randf_range(-spawn_angle_variation, spawn_angle_variation)))
		direction = direction.rotated(Vector3.FORWARD, deg_to_rad(randf_range(-spawn_angle_variation, spawn_angle_variation)))
		
		pickup.linear_velocity = direction * spawn_force
		pickup.angular_velocity = Vector3(
			randf_range(-3.0, 3.0),
			randf_range(-3.0, 3.0),
			randf_range(-3.0, 3.0)
		)
	elif pickup.has_method("apply_central_impulse"):
		# Alternativa para otros tipos de cuerpos
		var direction = Vector3.UP
		direction = direction.rotated(Vector3.RIGHT, deg_to_rad(randf_range(-spawn_angle_variation, spawn_angle_variation)))
		direction = direction.rotated(Vector3.FORWARD, deg_to_rad(randf_range(-spawn_angle_variation, spawn_angle_variation)))
		pickup.apply_central_impulse(direction * spawn_force)

func get_weapon_name(weapon_type: int) -> String:
	match weapon_type:
		3: return "Pistola"
		4: return "Escopeta"
		5: return "Subfusil"
		6: return "Manos"
		7: return "Portal Gun"
		8: return "Generador de Armas"
		9: return "Lanzacohetes"
		10: return "Francotirador"
		100: return "Cargador Extendido"
		101: return "Mira de Precisión"
		102: return "Silenciador"
		200: return "Munición Perforante"
		201: return "Munición Explosiva"
		202: return "Munición Congelante"
		_: return "Item Desconocido"
