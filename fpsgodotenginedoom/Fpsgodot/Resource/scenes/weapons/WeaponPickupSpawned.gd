extends RigidBody3D

# Señales
signal picked_up(weapon_type)
signal expired

# Datos del arma
var weapon_type: int = -1
var weapon_data: Dictionary = {}
var lifetime: float = 30.0
var throw_force: float = 5.0
var angle_variation: float = 30.0
var is_pickup_ready: bool = false

# Referencias (usando ? para evitar errores si no existen)
@onready var area: Area3D = $Area3D if has_node("Area3D") else null
@onready var mesh: MeshInstance3D = $MeshInstance3D if has_node("MeshInstance3D") else null
@onready var particles: GPUParticles3D = $SpawnParticles if has_node("SpawnParticles") else null
@onready var pickup_sound: AudioStreamPlayer3D = $PickupSound if has_node("PickupSound") else null
@onready var despawn_timer: Timer = $DespawnTimer if has_node("DespawnTimer") else null
@onready var label_3d: Label3D = $Label3D if has_node("Label3D") else null

func setup_weapon(type: int, config: Dictionary):
	weapon_type = type
	weapon_data = get_weapon_data_from_type(type)
	
	lifetime = config.get("lifetime", lifetime)
	throw_force = config.get("throw_force", throw_force)
	angle_variation = config.get("angle_variation", angle_variation)
	
	# Configurar apariencia según el arma
	update_appearance()
	
	# 🔥 VERIFICAR QUE EL TIMER EXISTE
	if despawn_timer:
		despawn_timer.wait_time = lifetime
		despawn_timer.start()
		print("✅ Timer configurado: ", lifetime, " segundos")
	else:
		print("❌ ERROR: despawn_timer es null - No hay nodo Timer en la escena")
		# Crear un timer de emergencia
		create_emergency_timer()
	
	# Conectar señales del área si existe
	if area:
		area.body_entered.connect(_on_body_entered)
		area.area_entered.connect(_on_area_entered)
	else:
		print("⚠️ Area3D no encontrada - usando colisión directa")
		body_entered.connect(_on_body_entered)
	
	# Añadir fuerza inicial
	apply_spawn_force()
	
	# Marcar como listo después de un breve momento
	get_tree().create_timer(0.5).timeout.connect(func(): is_pickup_ready = true)

func create_emergency_timer():
	"""Crea un timer de emergencia si no existe en la escena"""
	print("🆘 Creando timer de emergencia...")
	var emergency_timer = Timer.new()
	emergency_timer.name = "EmergencyTimer"
	emergency_timer.one_shot = true
	emergency_timer.wait_time = lifetime
	emergency_timer.timeout.connect(_on_despawn_timer_timeout)
	add_child(emergency_timer)
	emergency_timer.start()
	despawn_timer = emergency_timer
	print("✅ Timer de emergencia creado")

func get_weapon_data_from_type(type: int) -> Dictionary:
	return {
		3: {"name": "Pistola", "color": Color(0.8, 0.8, 0.8)},
		4: {"name": "Escopeta", "color": Color(1, 0.5, 0)},
		5: {"name": "Subfusil", "color": Color(0, 0.7, 1)},
		6: {"name": "Manos", "color": Color(0.9, 0.7, 0.3)},
		7: {"name": "Portal Gun", "color": Color(0.5, 0, 1)},
		8: {"name": "Generador de Armas", "color": Color(1, 1, 0)},
	}.get(type, {"name": "Item", "color": Color.WHITE})

func update_appearance():
	if mesh and mesh.material_override:
		var material = mesh.material_override as StandardMaterial3D
		if material:
			material.albedo_color = weapon_data.get("color", Color.WHITE)
	
	if label_3d:
		label_3d.text = weapon_data.get("name", "Item")

func apply_spawn_force():
	var direction = Vector3.UP
	direction = direction.rotated(Vector3.RIGHT, deg_to_rad(randf_range(-angle_variation, angle_variation)))
	direction = direction.rotated(Vector3.FORWARD, deg_to_rad(randf_range(-angle_variation, angle_variation)))
	
	linear_velocity = direction * throw_force
	angular_velocity = Vector3(
		randf_range(-5.0, 5.0),
		randf_range(-5.0, 5.0),
		randf_range(-5.0, 5.0)
	)

func _on_body_entered(body: Node):
	if not is_pickup_ready:
		return
	
	if body.is_in_group("Player"):
		handle_pickup(body)

func _on_area_entered(area: Area3D):
	if not is_pickup_ready:
		return
	
	var parent = area.get_parent()
	if parent and parent.is_in_group("Player"):
		handle_pickup(parent)

func handle_pickup(player: Node):
	if player.has_method("can_equip_weapon") and not player.can_equip_weapon():
		show_feedback("¡Inventario lleno!", Color.RED)
		return
	
	if weapon_type in [3, 4, 5, 6, 7, 8]:
		if player.has_method("is_weapon_already_equipped") and player.is_weapon_already_equipped(weapon_type):
			show_feedback("¡Arma ya equipada!", Color.YELLOW)
			return
	
	picked_up.emit(weapon_type)
	
	if pickup_sound:
		pickup_sound.play()
	
	if player.has_method("add_item_to_inventory"):
		player.add_item_to_inventory(weapon_type)
	elif player.has_method("add_item"):
		player.add_item(weapon_type)
	
	show_feedback("+" + weapon_data.get("name", "Item"), Color.GREEN)
	
	if despawn_timer:
		despawn_timer.stop()
	queue_free()

func show_feedback(text: String, color: Color):
	if label_3d:
		label_3d.text = text
		label_3d.modulate = color
		label_3d.visible = true
		
		var tween = create_tween()
		tween.tween_property(label_3d, "position:y", label_3d.position.y + 1.0, 1.0)
		tween.parallel().tween_property(label_3d, "modulate:a", 0.0, 1.0)
		tween.tween_callback(func(): label_3d.visible = false)

func _on_despawn_timer_timeout():
	expired.emit()
	
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ZERO, 0.3)
	tween.tween_callback(queue_free)

func spawn_weapon_pickup(weapon_type: int, position: Vector3, normal: Vector3) -> Node3D:
	# Crear una esfera visible temporal para debug
	var debug_sphere = MeshInstance3D.new()
	debug_sphere.mesh = SphereMesh.new()
	debug_sphere.mesh.radius = 0.3
	debug_sphere.mesh.height = 0.6
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1, 0, 0)  # Rojo
	material.emission_enabled = true
	material.emission = Color(1, 0, 0) * 0.5
	debug_sphere.material_override = material
	
	debug_sphere.position = position
	get_tree().current_scene.add_child(debug_sphere)
	
	# Añadir flotación
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(debug_sphere, "position:y", position.y + 0.5, 1.0)
	tween.tween_property(debug_sphere, "position:y", position.y, 1.0)
	
	# Rotación
	var rotate_tween = create_tween()
	rotate_tween.set_loops()
	rotate_tween.tween_property(debug_sphere, "rotation:y", debug_sphere.rotation.y + PI * 2, 2.0)
	
	print("🎯 Esfera de debug creada en: ", position)
	
	# Auto-destrucción después de 10 segundos
	get_tree().create_timer(10.0).timeout.connect(func(): 
		if is_instance_valid(debug_sphere):
			debug_sphere.queue_free()
	)
	
	return debug_sphere
