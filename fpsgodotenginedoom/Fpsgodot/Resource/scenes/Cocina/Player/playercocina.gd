extends CharacterBody2D

var velocidad: int = 200
var objeto_sostenido: Node = null
var plato_sostenido: Plato = null
var estacion_cercana: Node = null
var plato_cercano: Node = null
var heladera_cercana: Node = null
var mesa_cercana: Node = null
var movimiento_activo: bool = true

@onready var animated_sprite = $AnimatedSprite2D

func _ready():
	$Area2D.area_entered.connect(_on_area_entered)
	$Area2D.area_exited.connect(_on_area_exited)
	
	# CONECTAR SEÑALES DE CUERPO TAMBIÉN
	$Area2D.body_entered.connect(_on_body_entered)
	$Area2D.body_exited.connect(_on_body_exited)
	
	add_to_group("player")

func _physics_process(delta):
	if not movimiento_activo:
		return
		
	var direccion = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direccion * velocidad
	move_and_slide()
	
	update_animations()
	
	# Mover objeto sostenido (ingrediente)
	if objeto_sostenido:
		objeto_sostenido.global_position = global_position + Vector2(30, -20)
	
	# Mover plato sostenido
	if plato_sostenido:
		plato_sostenido.global_position = global_position + Vector2(30, -20)
	
	if Input.is_action_just_pressed("agarrar") and not objeto_sostenido and not plato_sostenido:
		agarrar_ingrediente_cercano()
	
	if Input.is_action_just_pressed("soltar"):
		soltar_ingrediente()
	
	if Input.is_action_just_pressed("interactuar"):
		interactuar_con_estacion_o_heladera()

func _input(event):
	if event.is_action_pressed("ui_accept"):  # Barra espaciadora
		debug_platos_cercanos()
	
	# Debug de mesas
	if event.is_action_pressed("debug_mesas"):
		debug_mesas_cercanas()
	
	# Comando para limpiar plato (tecla L)
	if event.is_action_pressed("limpiar_plato"):
		limpiar_plato_cercano()

func update_animations():
	if not animated_sprite:
		return
		
	if velocity.length() > 0:
		animated_sprite.play("run")
	else:
		animated_sprite.play("standby")
	
	if velocity.x != 0:
		animated_sprite.scale.x = 1 if velocity.x > 0 else -1

func agarrar_ingrediente_cercano():
	# Si ya tenemos un plato, no podemos agarrar ingredientes
	if plato_sostenido:
		print("❌ Ya estás sosteniendo un plato - suelta el plato primero")
		return
	
	var areas = $Area2D.get_overlapping_areas()
	for area in areas:
		if area.is_in_group("ingrediente") and area.visible:
			print("🔹 Agarrar: ", area.nombre)
			objeto_sostenido = area
			
			if area.has_node("CollisionShape2D"):
				area.get_node("CollisionShape2D").disabled = true
			
			if area.has_method("cuando_es_agarrado"):
				area.cuando_es_agarrado()
			
			print("✅ Agarró: ", area.nombre)
			return
	
	# Intentar agarrar un plato vacío o con ingredientes
	for area in areas:
		if area.is_in_group("platos"):
			var plato = area.get_parent()
			if plato and plato is Plato and not plato.platillo_completado:
				print("🍽️ Agarrar plato: ", plato.name)
				plato_sostenido = plato
				plato.z_index = 100  # Para que esté por encima de otros objetos
				
				# Efecto visual
				if plato.has_method("actualizar_visual_plato"):
					plato.actualizar_visual_plato()
				
				return
	
	print("❌ No hay ingredientes o platos agarrables")

func soltar_ingrediente():
	# Primero verificar si estamos sosteniendo un plato
	if plato_sostenido:
		print("🍽️ Soltando plato: ", plato_sostenido.name)
		plato_sostenido.z_index = 0  # Restaurar z-index
		plato_sostenido = null
		return
	
	if not objeto_sostenido:
		return
		
	print("🔹 Soltar: ", objeto_sostenido.nombre)
	
	# PRIMERO: Verificar si estamos sobre un plato
	var plato_temporal = encontrar_plato_cercano()
	
	if plato_temporal and plato_temporal.has_method("agregar_ingrediente"):
		print("🍽️ Intentando poner en plato: ", objeto_sostenido.nombre)
		
		# Verificar si el plato puede aceptar este ingrediente
		if plato_temporal.has_method("puede_agregar_ingrediente"):
			if plato_temporal.puede_agregar_ingrediente(objeto_sostenido):
				if plato_temporal.agregar_ingrediente(objeto_sostenido):
					print("✅ Ingrediente puesto en plato exitosamente")
					mostrar_mensaje_temporal("✓ Agregado al plato", Color.GREEN)
					objeto_sostenido = null
					return
				else:
					print("❌ No se pudo agregar al plato")
					mostrar_mensaje_temporal("No se pudo agregar", Color.RED)
			else:
				print("❌ El plato ya tiene este tipo de ingrediente")
				mostrar_mensaje_temporal("Ya hay " + objeto_sostenido.nombre + " en el plato", Color.YELLOW)
		else:
			# Fallback: intentar agregar directamente
			if plato_temporal.agregar_ingrediente(objeto_sostenido):
				objeto_sostenido = null
				return
			else:
				print("❌ No se pudo agregar al plato (fallback)")
				mostrar_mensaje_temporal("No se pudo agregar", Color.RED)
	
	# SEGUNDO: Si estamos cerca de una estación, asignar automáticamente
	if estacion_cercana and objeto_sostenido.nombre in estacion_cercana.ingredientes_aceptados:
		print("🏭 Soltando ingrediente en estación: ", objeto_sostenido.nombre)
		if estacion_cercana.has_method("asignar_ingrediente"):
			var ingrediente_a_usar = objeto_sostenido
			objeto_sostenido = null
			estacion_cercana.asignar_ingrediente(ingrediente_a_usar)
			mostrar_mensaje_temporal("En estación...", Color.CYAN)
			return
		else:
			print("❌ Estación no tiene método asignar_ingrediente")
	
	# TERCERO: Soltar normalmente en el suelo
	print("📦 Soltando ingrediente en el suelo")
	
	# Reactivar colisiones
	if objeto_sostenido.has_node("CollisionShape2D"):
		objeto_sostenido.get_node("CollisionShape2D").disabled = false
	
	# Llamar método del ingrediente cuando es soltado
	if objeto_sostenido.has_method("cuando_es_soltado"):
		objeto_sostenido.cuando_es_soltado()
	
	# Posicionar el ingrediente frente al jugador
	var direccion = 1 if animated_sprite.scale.x > 0 else -1
	objeto_sostenido.global_position = global_position + Vector2(40 * direccion, 0)
	
	# Asegurar que el ingrediente sea visible
	objeto_sostenido.show()
	
	# Limpiar referencia
	objeto_sostenido = null

func mostrar_mensaje_temporal(texto: String, color: Color = Color.WHITE):
	# Buscar si ya existe un mensaje anterior y eliminarlo
	for child in get_children():
		if child is Label and child.name.begins_with("MensajeTemporal"):
			child.queue_free()
	
	var mensaje = Label.new()
	mensaje.name = "MensajeTemporal"
	mensaje.text = texto
	mensaje.add_theme_font_size_override("font_size", 16)
	mensaje.add_theme_color_override("font_color", color)
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Posicionar arriba del jugador
	var offset_pos = Vector2(-40, -60)
	mensaje.position = global_position + offset_pos
	mensaje.size = Vector2(80, 20)
	
	add_child(mensaje)
	
	# Animación flotante hacia arriba y desvanecimiento
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(mensaje, "position:y", mensaje.position.y - 30, 1.0)
	tween.tween_property(mensaje, "modulate:a", 0.0, 1.0)
	tween.tween_callback(mensaje.queue_free).set_delay(1.0)

func encontrar_plato_cercano() -> Node:
	var areas = $Area2D.get_overlapping_areas()
	print("🔍 Buscando platos entre ", areas.size(), " áreas cercanas")
	
	for area in areas:
		print("   - Area: ", area.name, " | Grupos: ", area.get_groups())
		
		# Si el área está en el grupo platos, buscar su padre (el nodo Plato)
		if area.is_in_group("platos"):
			var plato = area.get_parent()
			if plato and plato.has_method("agregar_ingrediente"):
				print("🎯 Plato encontrado: ", plato.name)
				return plato
	
	print("❌ No se encontró ningún plato")
	return null

# NUEVA FUNCIÓN: Interacción con mesas
func interactuar_con_mesa():
	if not mesa_cercana:
		return
	
	print("🏠 Interactuando con mesa: ", mesa_cercana.name)
	
	# Si tenemos un plato sostenido, intentar colocarlo en la mesa
	if plato_sostenido:
		if mesa_cercana.has_method("puede_aceptar_plato") and mesa_cercana.puede_aceptar_plato():
			print("🍽️ Colocando plato en mesa")
			# La mesa manejará la posición automáticamente
			plato_sostenido.z_index = 0
			plato_sostenido = null
		else:
			print("❌ Mesa llena - no puede aceptar más platos")
	else:
		print("ℹ️ No hay plato para colocar en la mesa")

# NUEVA FUNCIÓN: Limpiar plato cercano
func limpiar_plato_cercano():
	var plato = encontrar_plato_cercano()
	if plato and plato.has_method("limpiar_plato"):
		print("🧹 Limpiando plato: ", plato.name)
		plato.limpiar_plato()
		mostrar_mensaje_temporal("Plato limpiado", Color.CYAN)
	else:
		print("❌ No hay plato cercano para limpiar")

# NUEVA FUNCIÓN: Interacción con heladera o estación (actualizada)
func interactuar_con_estacion_o_heladera():
	print("🎮 Interactuando")
	print("   - Objeto sostenido: ", objeto_sostenido.nombre if objeto_sostenido else "null")
	print("   - Plato sostenido: ", plato_sostenido.name if plato_sostenido else "null")
	print("   - Estación cercana: ", estacion_cercana.name if estacion_cercana else "null")
	print("   - Heladera cercana: ", heladera_cercana.name if heladera_cercana else "null")
	print("   - Mesa cercana: ", mesa_cercana.name if mesa_cercana else "null")
	
	# PRIMERO: Verificar si estamos cerca de una mesa
	if mesa_cercana:
		interactuar_con_mesa()
		return
	
	# SEGUNDO: Verificar si estamos cerca de una heladera
	if heladera_cercana:
		print("🧊 Interactuando con heladera")
		heladera_cercana.interactuar()
		return
	
	# TERCERO: Si tenemos ingrediente, buscar plato cercano
	if objeto_sostenido:
		var plato_temporal = encontrar_plato_cercano()
		if plato_temporal:
			print("🍽️ Poniendo ingrediente en plato (F): ", objeto_sostenido.nombre)
			if plato_temporal.has_method("agregar_ingrediente"):
				if plato_temporal.agregar_ingrediente(objeto_sostenido):
					objeto_sostenido = null
					return
	
	# CUARTO: Interacción con estaciones
	if not estacion_cercana:
		print("❌ No hay estación cercana")
		return
	
	if objeto_sostenido and objeto_sostenido.nombre in estacion_cercana.ingredientes_aceptados:
		print("🔪 Asignando ingrediente: ", objeto_sostenido.nombre)
		
		if estacion_cercana.has_method("asignar_ingrediente"):
			var ingrediente_a_usar = objeto_sostenido
			objeto_sostenido = null
			estacion_cercana.asignar_ingrediente(ingrediente_a_usar)
	
	elif estacion_cercana.ingrediente_actual and estacion_cercana.has_method("iniciar_minijuego"):
		print("🔁 Reiniciando minijuego")
		estacion_cercana.iniciar_minijuego()
	
	elif objeto_sostenido:
		print("❌ Ingrediente no aceptado: ", objeto_sostenido.nombre)
		print("   - Estación acepta: ", estacion_cercana.ingredientes_aceptados)
	
	else:
		print("ℹ️ No hay ingrediente para interactuar")

# NUEVA FUNCIÓN: Encontrar mesa cercana
func encontrar_mesa_cercana() -> Node:
	var areas = $Area2D.get_overlapping_areas()
	
	for area in areas:
		if area.is_in_group("mesas_confirmacion"):
			print("🏠 Mesa encontrada: ", area.name)
			return area
	
	return null

func _on_area_entered(area):
	print("➡️ AREA entró: ", area.name, " - Grupos: ", area.get_groups())
	
	if area.is_in_group("estaciones"):
		estacion_cercana = area
		print("🏭 Estación cercana: ", area.name)
	elif area.is_in_group("ingrediente"):
		print("🥕 Ingrediente cercano: ", area.nombre)
	elif area.is_in_group("platos"):
		plato_cercano = area
		print("🍽️ Plato cercano: ", area.name)
	elif area.is_in_group("heladera"):
		heladera_cercana = area
		print("🧊 Heladera cercana: ", area.name)
	elif area.is_in_group("mesas_confirmacion"):
		mesa_cercana = area
		print("🏠 Mesa de confirmación cercana: ", area.name)
	else:
		print("❓ Area desconocida: ", area.name)

func _on_area_exited(area):
	print("⬅️ AREA salió: ", area.name)
	
	if area == estacion_cercana:
		print("🏭 Estación dejada: ", area.name)
		estacion_cercana = null
	elif area == plato_cercano:
		print("🍽️ Plato dejado: ", area.name)
		plato_cercano = null
	elif area == heladera_cercana:
		print("🧊 Heladera dejada: ", area.name)
		heladera_cercana = null
	elif area == mesa_cercana:
		print("🏠 Mesa dejada: ", area.name)
		mesa_cercana = null

func _on_body_entered(body):
	print("👤 CUERPO entró: ", body.name, " - Grupos: ", body.get_groups())

func _on_body_exited(body):
	print("👤 CUERPO salió: ", body.name)

func set_movimiento_activo(activo: bool):
	movimiento_activo = activo

func get_objeto_sostenido() -> Node:
	return objeto_sostenido

# Obtener plato sostenido
func get_plato_sostenido() -> Plato:
	return plato_sostenido

func debug_platos_cercanos():
	print("=== 🍽️ DEBUG PLATOS COMPLETO ===")
	
	# 1. Verificar todos los platos en la escena
	var platos = get_tree().get_nodes_in_group("platos")
	print("📊 Platos en grupo 'platos': ", platos.size())
	
	for plato in platos:
		print("   - ", plato.name, " | Pos: ", plato.global_position)
	
	# 2. Verificar áreas cercanas al jugador
	var areas = $Area2D.get_overlapping_areas()
	print("📊 Areas cercanas al jugador: ", areas.size())
	
	for area in areas:
		print("   - Area: ", area.name, " | Grupos: ", area.get_groups())
	
	# 3. Buscar plato más cercano manualmente
	var plato_mas_cercano = null
	var distancia_minima = 1000.0
	
	for plato in platos:
		var distancia = global_position.distance_to(plato.global_position)
		if distancia < distancia_minima:
			distancia_minima = distancia
			plato_mas_cercano = plato
	
	print("🎯 Plato más cercano: ", plato_mas_cercano.name if plato_mas_cercano else "null")
	print("📏 Distancia: ", distancia_minima if plato_mas_cercano else "N/A")
	print("🔄 Objeto sostenido: ", objeto_sostenido.nombre if objeto_sostenido else "null")
	print("🍽️ Plato sostenido: ", plato_sostenido.name if plato_sostenido else "null")
	print("🧊 Heladera cercana: ", heladera_cercana.name if heladera_cercana else "null")
	print("🏠 Mesa cercana: ", mesa_cercana.name if mesa_cercana else "null")
	print("=================================")

# NUEVA FUNCIÓN: Debug de mesas
func debug_mesas_cercanas():
	print("=== 🏠 DEBUG MESAS ===")
	
	var mesas = get_tree().get_nodes_in_group("mesas_confirmacion")
	print("📊 Mesas en escena: ", mesas.size())
	
	for mesa in mesas:
		print("   - ", mesa.name, " | Pos: ", mesa.global_position)
		if mesa.has_method("get_info_mesa"):
			print("     Estado: ", mesa.get_info_mesa())
	
	print("🎯 Mesa cercana actual: ", mesa_cercana.name if mesa_cercana else "null")
	print("===========================")

# NUEVA FUNCIÓN: Debug de heladeras
func debug_heladeras_cercanas():
	print("=== 🧊 DEBUG HELADERAS ===")
	
	var heladeras = get_tree().get_nodes_in_group("heladera")
	print("📊 Heladeras en escena: ", heladeras.size())
	
	for heladera in heladeras:
		print("   - ", heladera.name, " | Pos: ", heladera.global_position)
		print("     Ingredientes: ", heladera.ingredientes_disponibles)
	
	print("🎯 Heladera cercana actual: ", heladera_cercana.name if heladera_cercana else "null")
	print("===========================")
