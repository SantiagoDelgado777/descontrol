# WaterArea.gd
extends Area3D

@export var water_depth: float = 6.0
@export var water_color: Color = Color(0.2, 0.5, 1.0, 0.5)
@export var debug_mode: bool = true

func _ready():
	# Configuración básica
	name = "WaterArea"
	add_to_group("water")
	
	# Configurar colisiones
	collision_layer = 2  # Capa 2 para agua
	collision_mask = 0   # No colisionar con nada
	
	# Configurar detección
	monitoring = true
	monitorable = false
	
	# Crear forma de colisión
	setup_collision_shape()
	
	# Conectar señales
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	
	if debug_mode:
		print_debug_info()

func setup_collision_shape():
	"""Crea la forma de colisión SUFICIENTEMENTE ALTA"""
	var collision_shape = CollisionShape3D.new()
	collision_shape.name = "CollisionShape3D"
	
	# 🔥 IMPORTANTE: La altura debe ser suficiente para detectar al jugador
	# antes de que toque el fondo
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(20.0, water_depth, 20.0)  # ¡Alta!
	
	collision_shape.shape = box_shape
	add_child(collision_shape)
	
	if debug_mode:
		print("💧 Forma creada - Altura: ", water_depth, "m")

func get_surface_height() -> float:
	"""Devuelve la altura de la superficie (DEBE SER PRECISA)"""
	if $CollisionShape3D and $CollisionShape3D.shape is BoxShape3D:
		var box = $CollisionShape3D.shape as BoxShape3D
		# La superficie está en la PARTE SUPERIOR de la caja
		return global_position.y + box.size.y / 2
	return global_position.y + 1.0

func _on_body_entered(body):
	"""Cuando un cuerpo ENTRA - EL MOMENTO CRÍTICO"""
	if body.is_in_group("Player"):
		print("💧🔥 ¡AGUA DETECTA JUGADOR ENTRANDO! 🔥💧")
		print("   - Altura superficie: ", get_surface_height())
		print("   - Altura jugador: ", body.global_position.y)
		
		# NO necesitas hacer nada más aquí
		# El jugador tiene su propio método _on_water_area_entered que se llamará
		# automáticamente porque conectamos las señales

func _on_body_exited(body):
	"""Cuando un cuerpo SALE"""
	if body.is_in_group("Player"):
		print("💧 Agua detecta jugador saliendo")

func print_debug_info():
	print("\n💧=== ÁREA DE AGUA ===")
	print("   Nombre: ", name)
	print("   Posición: ", global_position)
	print("   Altura superficie: ", get_surface_height())
	print("   Grupo 'water': ", is_in_group("water"))
	print("   Capa colisión: ", collision_layer)
	print("   Señal body_entered conectada: ", body_entered.is_connected(_on_body_entered))
	print("💧===================\n")
