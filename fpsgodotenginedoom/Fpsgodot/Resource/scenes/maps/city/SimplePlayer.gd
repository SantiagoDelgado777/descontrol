extends CharacterBody3D
class_name SimplePlayer

# Señales para comunicación
signal interact_pressed
signal player_ready

# 🔥 CONFIGURACIÓN DE CÁMARA CON LÍMITES
@export_group("Mouse Settings")
@export var camera_sensitivity: float = 0.005
@export var invert_y: bool = false

@export_group("Head Limits (degrees)")
@export var head_left_limit: float = 80.0   # Grados a la izquierda (mira sobre hombro)
@export var head_right_limit: float = 80.0  # Grados a la derecha
@export var head_up_limit: float = 50.0     # Grados hacia arriba
@export var head_down_limit: float = 50.0   # Grados hacia abajo

@export_group("Interaction")
@export var interaction_distance: float = 3.0

@export_group("Body Following (Optional)")
@export var body_follow_enabled: bool = false  # Activar para que el cuerpo siga a la cabeza
@export var body_follow_threshold: float = 45.0  # Grados para empezar a girar cuerpo
@export var body_follow_speed: float = 3.0

# Nodos
@onready var camera = $Camera3D
@onready var ray_cast = $Camera3D/RayCast3D

# 🔥 VARIABLES PARA LÍMITES DE CÁMARA
var head_yaw: float = 0.0      # Rotación horizontal (izquierda/derecha) en radianes
var head_pitch: float = 0.0    # Rotación vertical (arriba/abajo) en radianes
var body_yaw: float = 0.0      # Rotación del cuerpo (si está habilitado)

# Estado
var current_state: String = "NORMAL"
var in_shop: bool = false

func _ready():
	# Agregar al grupo Player
	add_to_group("Player")
	
	# Configurar cámara
	if camera:
		camera.current = true
	
	# Configurar RayCast para detección
	if ray_cast:
		ray_cast.enabled = true
		ray_cast.add_exception(self)
		ray_cast.target_position = Vector3(0, 0, -interaction_distance)
	
	# Capturar mouse
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	# 🔥 Configurar rotaciones iniciales
	head_yaw = 0.0
	head_pitch = 0.0
	body_yaw = 0.0
	
	print("✅ SimplePlayer listo - Modo interacción")
	print("🎮 Límites de cabeza: Izq:", head_left_limit, "° | Der:", head_right_limit, "° | Arr:", head_up_limit, "° | Abj:", head_down_limit, "°")
	player_ready.emit()

func _input(event):
	# 🔥 MANEJO DE MOVIMIENTO DEL MOUSE CON LÍMITES REALISTAS
	if event is InputEventMouseMotion and current_state == "NORMAL":
		# Calcular desplazamientos
		var delta_x = -event.relative.x * camera_sensitivity
		var delta_y = -event.relative.y * camera_sensitivity
		
		if invert_y:
			delta_y = -delta_y
		
		# 🔥 ROTACIÓN HORIZONTAL (izquierda/derecha) - CON LÍMITES
		head_yaw += delta_x
		var max_yaw_left = deg_to_rad(-head_left_limit)
		var max_yaw_right = deg_to_rad(head_right_limit)
		head_yaw = clamp(head_yaw, max_yaw_left, max_yaw_right)
		
		# 🔥 ROTACIÓN VERTICAL (arriba/abajo) - CON LÍMITES
		head_pitch += delta_y
		var max_pitch_up = deg_to_rad(-head_up_limit)
		var max_pitch_down = deg_to_rad(head_down_limit)
		head_pitch = clamp(head_pitch, max_pitch_up, max_pitch_down)
		
		# 🔥 APLICAR ROTACIONES
		# Rotación vertical va a la cámara
		camera.rotation.x = head_pitch
		
		# Rotación horizontal va al cuerpo O a la cabeza según configuración
		if body_follow_enabled:
			# Modo con cuerpo que sigue a la cabeza
			apply_body_follow(delta_x)
		else:
			# Modo simple: solo gira la cabeza
			# Nota: sin cuerpo, la cabeza no puede girar independientemente del cuerpo
			# Por lo tanto, el cuerpo gira con la cabeza
			rotation.y = head_yaw
			# La cámara ya tiene su rotación vertical, la horizontal viene del cuerpo
	
	# 🔥 MANEJO DE INTERACCIÓN CON NPC
	if event.is_action_pressed("interact"):
		print("🎮 [SimplePlayer] Tecla E presionada")
		interact_pressed.emit()
		
		# Buscar NPC cercano
		var npc = get_npc_in_range()
		if npc and npc.has_method("interact"):
			print("   ✅ Interactuando con: ", npc.npc_name if npc.has_method("get") else "NPC")
			npc.interact()
			get_viewport().set_input_as_handled()
		
		# Buscar tienda cercana
		var shop = get_shop_in_range()
		if shop and shop.has_method("open_shop"):
			print("   🛒 Abriendo tienda")
			shop.open_shop()
			get_viewport().set_input_as_handled()

func apply_body_follow(delta_x: float):
	"""Aplica el seguimiento del cuerpo a la cabeza (como en juegos FPS)"""
	var threshold = deg_to_rad(body_follow_threshold)
	
	# Si la cabeza supera el umbral, el cuerpo empieza a girar
	if head_yaw > threshold and delta_x > 0:
		# Girar cuerpo a la derecha
		body_yaw += delta_x * 0.5
		# Resetear parcialmente la cabeza
		head_yaw -= delta_x * 0.5
		head_yaw = clamp(head_yaw, deg_to_rad(-head_left_limit), deg_to_rad(head_right_limit))
		
	elif head_yaw < -threshold and delta_x < 0:
		# Girar cuerpo a la izquierda
		body_yaw += delta_x * 0.5
		# Resetear parcialmente la cabeza
		head_yaw -= delta_x * 0.5
		head_yaw = clamp(head_yaw, deg_to_rad(-head_left_limit), deg_to_rad(head_right_limit))
	
	# Aplicar rotaciones
	rotation.y = body_yaw
	camera.rotation.x = head_pitch
	
	# La cabeza visualmente puede tener un pequeño giro extra (opcional)
	# Si tuvieras un nodo Head separado, aquí lo rotarías

func _physics_process(delta):
	# Player sin movimiento - solo actualizar si es necesario
	pass

# ===== MÉTODOS DE DETECCIÓN =====

func get_npc_in_range():
	"""Obtiene el NPC más cercano dentro del rango de interacción"""
	var npcs = get_tree().get_nodes_in_group("NPC")
	var closest_npc = null
	var closest_distance = interaction_distance
	
	for npc in npcs:
		if is_instance_valid(npc):
			var distance = global_position.distance_to(npc.global_position)
			if distance < closest_distance:
				closest_distance = distance
				closest_npc = npc
	
	return closest_npc

func get_shop_in_range():
	"""Obtiene la tienda más cercana dentro del rango de interacción"""
	var shops = get_tree().get_nodes_in_group("Shop")
	var closest_shop = null
	var closest_distance = interaction_distance
	
	for shop in shops:
		if is_instance_valid(shop):
			var distance = global_position.distance_to(shop.global_position)
			if distance < closest_distance:
				closest_distance = distance
				closest_shop = shop
	
	return closest_shop

# ===== MÉTODOS DE UTILIDAD =====

func set_state(new_state: String):
	"""Cambia el estado del jugador"""
	current_state = new_state
	
	if new_state == "SHOP" or new_state == "INVENTORY":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func get_player_position() -> Vector3:
	"""Devuelve la posición del jugador"""
	return global_position

func get_player_camera() -> Camera3D:
	"""Devuelve la cámara del jugador"""
	return camera

func get_current_head_angle() -> float:
	"""Devuelve el ángulo actual de la cabeza en grados"""
	return rad_to_deg(head_yaw)

func get_current_head_tilt() -> float:
	"""Devuelve la inclinación actual de la cabeza en grados"""
	return rad_to_deg(head_pitch)

func reset_head():
	"""Centra la cabeza (útil después de diálogos o cinemáticas)"""
	head_yaw = 0.0
	head_pitch = 0.0
	camera.rotation.x = 0.0
	
	if body_follow_enabled:
		# Opcional: también centrar el cuerpo lentamente
		var tween = create_tween()
		tween.tween_property(self, "rotation:y", 0.0, 0.5)
		body_yaw = 0.0
	else:
		rotation.y = 0.0
	
	print("🔄 Cabeza centrada")

# ===== MÉTODOS DE DEBUG =====

func debug_head_angles():
	"""Muestra los ángulos actuales de la cabeza (útil para debug)"""
	var yaw_deg = rad_to_deg(head_yaw)
	var pitch_deg = rad_to_deg(head_pitch)
	print("📐 Cabeza - Horizontal: ", round(yaw_deg), "° | Vertical: ", round(pitch_deg), "°")
	print("   Límites - Izq:", head_left_limit, "° Der:", head_right_limit, "° Arr:", head_up_limit, "° Abj:", head_down_limit, "°")

# ===== SEÑALES PARA SISTEMAS EXTERNOS =====

func _on_npc_interacted(npc_name: String):
	"""Callback opcional cuando se interactúa con un NPC"""
	print("📢 SimplePlayer: Interactuaste con ", npc_name)

# 🔥 FUNCIÓN OPCIONAL PARA DEMOSTRAR LÍMITES CON TECLA F3
func _unhandled_input(event):
	if event is InputEventKey and event.keycode == KEY_F3 and event.pressed:
		debug_head_angles()
