extends Area2D

# ACEPTA LOS MISMOS INGREDIENTES QUE LA ESTACIÓN DE CORTE
@export var ingredientes_aceptados: Array[String] = ["Cebolla", "Jitomate", "Lechuga", "Cilantro", "Pepino", "Ajo"]

var ingrediente_actual: Node = null
var minijuego_activo: bool = false

@onready var ui_cocinar = $UI_Cocinar
@onready var sprite_ingrediente = $SpriteIngrediente

# Referencia al nivel para notificar cambios de mouse
var nivel_autonomo: Nivel1Autonomo

func _ready():
	print("🔧 INICIALIZANDO ESTACIÓN COCINA...")
	
	# Obtener referencia al nivel autonomo
	nivel_autonomo = get_tree().get_first_node_in_group("nivel_autonomo")
	if not nivel_autonomo:
		print("⚠️ No se encontró Nivel1Autonomo en grupo")
	else:
		print("✅ NivelAutonomo encontrado")
	
	# DIAGNÓSTICO CRÍTICO - VERIFICAR UI_COCINAR
	print("🔍 DIAGNÓSTICO UI_COCINAR:")
	print("   - ui_cocinar es null:", ui_cocinar == null)
	if ui_cocinar:
		print("   - Nombre:", ui_cocinar.name)
		print("   - Visible:", ui_cocinar.visible)
		print("   - Procesando:", ui_cocinar.is_processing())
	else:
		print("❌ ERROR CRÍTICO: ui_cocinar NO ENCONTRADO")
		print("   - Verificar que existe un nodo UI_Cocinar como hijo de esta estación")
		return
	
	# Conectar señales del UI_Cocinar
	if ui_cocinar:
		print("🔌 Conectando señales del UI_Cocinar...")
		if not ui_cocinar.minijuego_completado.is_connected(_on_minijuego_completado):
			ui_cocinar.minijuego_completado.connect(_on_minijuego_completado)
			print("   ✅ minijuego_completado conectado")
		else:
			print("   ℹ️ minijuego_completado ya estaba conectado")
			
		if not ui_cocinar.minijuego_fallido.is_connected(_on_minijuego_fallido):
			ui_cocinar.minijuego_fallido.connect(_on_minijuego_fallido)
			print("   ✅ minijuego_fallido conectado")
		else:
			print("   ℹ️ minijuego_fallido ya estaba conectado")
	
	# CONECTAR SEÑALES DE CUERPO TAMBIÉN
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	add_to_group("estaciones")
	add_to_group("estaciones_cocinar")
	
	if ui_cocinar:
		ui_cocinar.hide()
	if sprite_ingrediente:
		sprite_ingrediente.hide()
	
	print("✅ ESTACIÓN COCINA INICIALIZADA CORRECTAMENTE")
	print("   - Ingredientes aceptados:", ingredientes_aceptados)

# NUEVA FUNCIÓN: Detectar cuando el jugador entra con un ingrediente
func _on_body_entered(body):
	if body.is_in_group("player"):
		print("👤 Jugador entró en estación de cocinar")
		# Si el jugador tiene un ingrediente, asignarlo automáticamente
		if body.has_method("get_objeto_sostenido"):
			var ingrediente = body.get_objeto_sostenido()
			if ingrediente and ingrediente.nombre in ingredientes_aceptados:
				print("🍳 Jugador trae ingrediente válido: ", ingrediente.nombre)
				asignar_ingrediente(ingrediente)

func _on_body_exited(body):
	if body.is_in_group("player"):
		print("👤 Jugador salió de estación de cocinar")

func _on_area_entered(area):
	if area.is_in_group("ingrediente") and area.nombre in ingredientes_aceptados:
		print("🥘 Ingrediente entró: ", area.nombre)
		if not ingrediente_actual and not minijuego_activo:
			ingrediente_actual = area

func _on_area_exited(area):
	if area == ingrediente_actual:
		print("🥘 Ingrediente salió: ", area.nombre)
		if area.visible:
			ingrediente_actual = null
			ocultar_ingrediente_en_estacion()

func asignar_ingrediente(ingrediente: Node):
	print("🎯 ESTACIÓN COCINA - asignar_ingrediente() LLAMADO")
	print("   - Ingrediente:", ingrediente.nombre if ingrediente else "null")
	print("   - Estado actual:", ingrediente.estado if ingrediente else "N/A")
	print("   - Minijuego activo:", minijuego_activo)
	
	# ✅ VERIFICACIÓN MEJORADA - solo por nombre base
	var nombre_base = ingrediente.nombre
	var aceptado = nombre_base in ingredientes_aceptados
	
	print("   - Ingrediente aceptado:", aceptado)
	
	if ingrediente and aceptado and not minijuego_activo:
		print("✅ CONDICIONES CUMPLIDAS - Asignando ingrediente en estado:", ingrediente.estado)
		ingrediente_actual = ingrediente
		
		# Ocultar ingrediente físico
		ingrediente.hide()
		if ingrediente.has_node("CollisionShape2D"):
			ingrediente.get_node("CollisionShape2D").disabled = true
		
		ingrediente.global_position = global_position
		mostrar_ingrediente_en_estacion(ingrediente.nombre)
		
		# Iniciar minijuego automáticamente
		iniciar_minijuego()

func mostrar_ingrediente_en_estacion(nombre_ingrediente: String):
	if not sprite_ingrediente:
		print("❌ sprite_ingrediente no encontrado")
		return
	
	print("🖼️ Mostrando", nombre_ingrediente, "en estación de cocinar")
	
	# Usar las mismas texturas que la estación de corte
	match nombre_ingrediente:
		"Cebolla":
			sprite_ingrediente.texture = load("res://assets/sprites/LEVELS/INGREDIENTSUI/onion.png")
		"Jitomate":
			sprite_ingrediente.texture = load("res://assets/Ingredientes/jitomate.png")
		"Lechuga":
			sprite_ingrediente.texture = load("res://assets/Ingredientes/lechuga.png")
		"Cilantro":
			sprite_ingrediente.texture = load("res://assets/Ingredientes/cilantro.png")
		"Pepino":
			sprite_ingrediente.texture = load("res://assets/Ingredientes/pepino.png")
		"Ajo":
			sprite_ingrediente.texture = load("res://assets/Ingredientes/ajo.png")
		_:
			sprite_ingrediente.modulate = Color.YELLOW
			print("⚠️ Textura no definida para:", nombre_ingrediente)
	
	sprite_ingrediente.show()
	print("✅ Ingrediente mostrado en estación")

func ocultar_ingrediente_en_estacion():
	if sprite_ingrediente:
		sprite_ingrediente.hide()

func iniciar_minijuego(ingrediente: Node = null):
	if minijuego_activo:
		print("❌ Minijuego ya activo")
		return
	
	if not ui_cocinar:
		print("❌ UI_Cocinar no encontrado")
		return
	
	var ingrediente_a_usar = ingrediente if ingrediente else ingrediente_actual
	
	if ingrediente_a_usar and ingrediente_a_usar.nombre in ingredientes_aceptados:
		print("✅ Iniciando cocción para:", ingrediente_a_usar.nombre, "en estado:", ingrediente_a_usar.estado)
		ingrediente_actual = ingrediente_a_usar
		minijuego_activo = true
		
		# Notificar al nivel
		if nivel_autonomo and nivel_autonomo.has_method("on_minijuego_coccion_iniciado"):
			nivel_autonomo.on_minijuego_coccion_iniciado()
		
		ocultar_ingrediente_en_estacion()
		print("🔊 Llamando ui_cocinar.mostrar() con estado...")
		
		# ✅ PASAR EL ESTADO ACTUAL AL UI
		ui_cocinar.mostrar(ingrediente_a_usar.nombre, ingrediente_a_usar.estado)
		
		get_tree().call_group("player", "set_movimiento_activo", false)
		print("✅ Minijuego de cocina INICIADO")
# ACTUALIZADA: Ahora recibe ingrediente_resultante
func _on_minijuego_completado(estado_final: String, calidad: int, ingrediente_resultante: Dictionary):
	print("✅ COCCIÓN COMPLETADA - TRANSFORMACIÓN")
	print("   - Resultado:", ingrediente_resultante["nombre"])
	print("   - Estado:", estado_final)
	print("   - Calidad:", calidad)
	
	minijuego_activo = false
	
	# Notificar al nivel que se finaliza minijuego
	if nivel_autonomo and nivel_autonomo.has_method("on_minijuego_coccion_finalizado"):
		nivel_autonomo.on_minijuego_coccion_finalizado()
	else:
		# Fallback: usar GLOBAL directamente
		GLOBAL.set_mouse_for_kitchen_gameplay()
	
	if ingrediente_actual and ingrediente_actual.has_method("actualizar_estado"):
		# ACTUALIZAR EL INGREDIENTE ORIGINAL CON NUEVOS DATOS
		ingrediente_actual.nombre = ingrediente_resultante["nombre"]
		ingrediente_actual.actualizar_estado(ingrediente_resultante["estado"], calidad)
		
		print("🔄 Transformación: ", ingrediente_actual.nombre, " ahora está: ", ingrediente_resultante["estado"])
		
		# Mostrar mensaje de transformación
		mostrar_mensaje_transformacion(ingrediente_resultante["nombre"], calidad)
		
		ingrediente_actual.show()
		if ingrediente_actual.has_node("CollisionShape2D"):
			ingrediente_actual.get_node("CollisionShape2D").disabled = false
		
		# Posicionar el ingrediente transformado
		ingrediente_actual.global_position = global_position + Vector2(60, 0)
	
	ingrediente_actual = null
	ocultar_ingrediente_en_estacion()
	get_tree().call_group("player", "set_movimiento_activo", true)
	
	print("✅ Minijuego de cocina FINALIZADO")

func _on_minijuego_fallido():
	print("❌ COCCIÓN FALLIDA")
	minijuego_activo = false
	
	# Notificar al nivel que se finaliza minijuego
	if nivel_autonomo and nivel_autonomo.has_method("on_minijuego_coccion_finalizado"):
		nivel_autonomo.on_minijuego_coccion_finalizado()
	else:
		# Fallback: usar GLOBAL directamente
		GLOBAL.set_mouse_for_kitchen_gameplay()
	
	if ingrediente_actual:
		# Mostrar mensaje de fallo
		mostrar_mensaje_fallo()
		
		ingrediente_actual.show()
		if ingrediente_actual.has_node("CollisionShape2D"):
			ingrediente_actual.get_node("CollisionShape2D").disabled = false
	
	ingrediente_actual = null
	ocultar_ingrediente_en_estacion()
	get_tree().call_group("player", "set_movimiento_activo", true)

# Función para que el jugador pueda interactuar manualmente
func interactuar_manual():
	if minijuego_activo:
		return
	
	if ingrediente_actual:
		print("🔁 Reiniciando minijuego con ingrediente existente")
		iniciar_minijuego()
	else:
		print("❌ No hay ingrediente en la estación para interactuar")

# NUEVA: Mensaje de transformación
func mostrar_mensaje_transformacion(nombre_ingrediente: String, calidad: int):
	var mensaje = Label.new()
	
	var texto_transformacion = "→ " + nombre_ingrediente
	var color = Color.GREEN
	
	match calidad:
		0: color = Color.GOLD
		1: color = Color.GREEN
		2: color = Color.SKY_BLUE
		3: color = Color.ORANGE
		4: color = Color.DARK_RED
	
	mensaje.text = texto_transformacion
	mensaje.add_theme_font_size_override("font_size", 14)
	mensaje.add_theme_color_override("font_color", color)
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var offset_pos = Vector2(-60, -60)
	mensaje.position = global_position + offset_pos
	mensaje.size = Vector2(120, 25)
	
	get_parent().add_child(mensaje)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(mensaje, "position:y", mensaje.position.y - 40, 2.5)
	tween.tween_property(mensaje, "modulate:a", 0.0, 2.5)
	tween.tween_callback(mensaje.queue_free).set_delay(2.5)

func mostrar_mensaje_exito(calidad: int):
	var mensaje = Label.new()
	
	# Determinar texto según calidad
	var texto_calidad = ""
	var color = Color.GREEN
	
	match calidad:
		0: # ÓPTIMO
			texto_calidad = "⭐ COCCIÓN PERFECTA!"
			color = Color.GOLD
		1: # ACEPTABLE
			texto_calidad = "✅ BIEN COCINADO"
			color = Color.GREEN
		2: # CRUDO
			texto_calidad = "🥶 POCO COCINADO"
			color = Color.SKY_BLUE
		3: # QUEMADO
			texto_calidad = "🔥 DEMASIADO COCINADO"
			color = Color.ORANGE_RED
		4: # PASADO
			texto_calidad = "💀 DEMASIADO TIEMPO"
			color = Color.DARK_RED
		_:
			texto_calidad = "✅ COCCIÓN COMPLETADA"
			color = Color.GREEN
	
	mensaje.text = texto_calidad
	mensaje.add_theme_font_size_override("font_size", 16)
	mensaje.add_theme_color_override("font_color", color)
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Posicionar arriba de la estación
	var offset_pos = Vector2(-80, -50)
	mensaje.position = global_position + offset_pos
	mensaje.size = Vector2(160, 30)
	
	get_parent().add_child(mensaje)
	
	# Animación flotante hacia arriba y desvanecimiento
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(mensaje, "position:y", mensaje.position.y - 30, 2.0)
	tween.tween_property(mensaje, "modulate:a", 0.0, 2.0)
	tween.tween_callback(mensaje.queue_free).set_delay(2.0)

func mostrar_mensaje_fallo():
	var mensaje = Label.new()
	mensaje.text = "❌ COCCIÓN FALLIDA"
	mensaje.add_theme_font_size_override("font_size", 16)
	mensaje.add_theme_color_override("font_color", Color.RED)
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Posicionar arriba de la estación
	var offset_pos = Vector2(-60, -50)
	mensaje.position = global_position + offset_pos
	mensaje.size = Vector2(120, 30)
	
	get_parent().add_child(mensaje)
	
	# Animación flotante hacia arriba y desvanecimiento
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(mensaje, "position:y", mensaje.position.y - 30, 2.0)
	tween.tween_property(mensaje, "modulate:a", 0.0, 2.0)
	tween.tween_callback(mensaje.queue_free).set_delay(2.0)

# Función para forzar el cierre del minijuego (útil para ESC)
func force_close_minijuego():
	if minijuego_activo and ui_cocinar:
		print("🔒 Forzando cierre del minijuego de cocción")
		ui_cocinar.ocultar()
		minijuego_activo = false
		
		# Notificar al nivel que se finaliza minijuego
		if nivel_autonomo and nivel_autonomo.has_method("on_minijuego_coccion_finalizado"):
			nivel_autonomo.on_minijuego_coccion_finalizado()
		
		if ingrediente_actual and is_instance_valid(ingrediente_actual):
			ingrediente_actual.show()
			if ingrediente_actual.has_node("CollisionShape2D"):
				ingrediente_actual.get_node("CollisionShape2D").disabled = false
			ingrediente_actual.global_position = global_position + Vector2(60, 0)
		
		ingrediente_actual = null
		ocultar_ingrediente_en_estacion()
		get_tree().call_group("player", "set_movimiento_activo", true)

# Función para verificar si puede aceptar un ingrediente
func puede_aceptar_ingrediente(ingrediente: Node) -> bool:
	if minijuego_activo:
		return false
	
	if not ingrediente or not ingrediente.has_method("get_nombre"):
		return false
	
	# ✅ ACEPTAR CUALQUIER ESTADO del ingrediente
	var nombre_base = ingrediente.nombre  # "Cebolla", "Jitomate", etc.
	return nombre_base in ingredientes_aceptados

# Función para obtener el estado actual de la estación
func get_estado_estacion() -> Dictionary:
	return {
		"minijuego_activo": minijuego_activo,
		"ingrediente_actual": ingrediente_actual.nombre if ingrediente_actual else "null",
		"ingredientes_aceptados": ingredientes_aceptados,
		"posicion": global_position
	}

# Función para debug
func debug_estacion():
	print("=== 🥘 DEBUG ESTACIÓN COCINAR ===")
	print("Posición:", global_position)
	print("Minijuego activo:", minijuego_activo)
	print("Ingrediente actual:", ingrediente_actual.nombre if ingrediente_actual else "null")
	print("Ingredientes aceptados:", ingredientes_aceptados)
	print("UI Cocinar:", ui_cocinar != null)
	print("Nivel autonomo:", nivel_autonomo != null)
	print("================================")

# Señal para notificar cuando se completa una cocción
signal coccion_completada(nombre_ingrediente: String, estado: String, calidad: int)
signal coccion_fallida(nombre_ingrediente: String)

func _input(event):
	# Debug con tecla específica
	if event.is_action_pressed("debug_estacion_cocinar"):
		debug_estacion()
	
	# Cerrar minijuego con ESC si está activo
	if event.is_action_pressed("ui_cancel") and minijuego_activo:
		print("🎮 ESC presionado - Cerrando minijuego de cocción")
		# NUEVO: Sacar con progreso actual en lugar de cancelar
		if ui_cocinar and ui_cocinar.has_method("sacar_ingrediente_manual"):
			ui_cocinar.sacar_ingrediente_manual()
		else:
			force_close_minijuego()
		get_viewport().set_input_as_handled()

# Función para resetear la estación
func resetear_estacion():
	if minijuego_activo:
		force_close_minijuego()
	else:
		ingrediente_actual = null
		ocultar_ingrediente_en_estacion()
		print("🔄 Estación de cocinar reseteada")

# Función para obtener información de la estación (para UI)
func get_info_estacion() -> String:
	if minijuego_activo:
		return "Cocinando: " + (ingrediente_actual.nombre if ingrediente_actual else "?")
	elif ingrediente_actual:
		return "Lista para cocinar: " + ingrediente_actual.nombre
	else:
		return "Estación de cocinar vacía"

# Conectar señales del UI_Cocinar si no están conectadas
func _ensure_signals_connected():
	if ui_cocinar and not ui_cocinar.minijuego_completado.is_connected(_on_minijuego_completado):
		ui_cocinar.minijuego_completado.connect(_on_minijuego_completado)
	if ui_cocinar and not ui_cocinar.minijuego_fallido.is_connected(_on_minijuego_fallido):
		ui_cocinar.minijuego_fallido.connect(_on_minijuego_fallido)

# Called when the node is added to the scene
func _enter_tree():
	_ensure_signals_connected()
