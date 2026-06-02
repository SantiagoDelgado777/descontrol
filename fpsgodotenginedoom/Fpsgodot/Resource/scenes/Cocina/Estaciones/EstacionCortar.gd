extends Area2D

@export var ingredientes_aceptados: Array[String] = ["Cebolla", "Jitomate", "Lechuga", "Cilantro", "Pepino", "Ajo"]
var ingrediente_actual: Node = null
var minijuego_activo: bool = false

@onready var ui_cortar = $UI_Cortar
@onready var sprite_ingrediente = $SpriteIngrediente

# Referencia al nivel para notificar cambios de mouse
var nivel_autonomo: Nivel1Autonomo

func _ready():
	# Obtener referencia al nivel autonomo
	nivel_autonomo = get_tree().get_first_node_in_group("nivel_autonomo")
	if not nivel_autonomo:
		print("⚠️ No se encontró Nivel1Autonomo en grupo")
	
	if ui_cortar:
		ui_cortar.minijuego_completado.connect(_on_minijuego_completado)
		ui_cortar.minijuego_fallido.connect(_on_minijuego_fallido)
	
	# CONECTAR SEÑALES DE CUERPO TAMBIÉN
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	add_to_group("estaciones")
	add_to_group("estaciones_cortar")
	
	if ui_cortar:
		ui_cortar.hide()
	if sprite_ingrediente:
		sprite_ingrediente.hide()
	
	print("🔪 Estación de cortar inicializada - Ingredientes aceptados: ", ingredientes_aceptados)

# NUEVA FUNCIÓN: Detectar cuando el jugador entra con un ingrediente
func _on_body_entered(body):
	if body.is_in_group("player"):
		print("👤 Jugador entró en estación de cortar")
		# Si el jugador tiene un ingrediente, asignarlo automáticamente
		if body.has_method("get_objeto_sostenido"):
			var ingrediente = body.get_objeto_sostenido()
			if ingrediente and ingrediente.nombre in ingredientes_aceptados:
				print("🔪 Jugador trae ingrediente válido: ", ingrediente.nombre)
				asignar_ingrediente(ingrediente)

func _on_body_exited(body):
	if body.is_in_group("player"):
		print("👤 Jugador salió de estación de cortar")

func _on_area_entered(area):
	if area.is_in_group("ingrediente") and area.nombre in ingredientes_aceptados:
		print("🥕 Ingrediente entró: ", area.nombre)
		if not ingrediente_actual and not minijuego_activo:
			ingrediente_actual = area

func _on_area_exited(area):
	if area == ingrediente_actual:
		print("🥕 Ingrediente salió: ", area.nombre)
		if area.visible:
			ingrediente_actual = null
			ocultar_ingrediente_en_estacion()

func asignar_ingrediente(ingrediente: Node):
	if ingrediente and ingrediente.nombre in ingredientes_aceptados and not minijuego_activo:
		print("✅ Ingrediente asignado: ", ingrediente.nombre)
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
		return
	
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
	
	sprite_ingrediente.show()
	print("🖼️ Mostrando ", nombre_ingrediente, " en estación de cortar")

func ocultar_ingrediente_en_estacion():
	if sprite_ingrediente:
		sprite_ingrediente.hide()

func iniciar_minijuego(ingrediente: Node = null):
	if minijuego_activo:
		return
	
	if not ui_cortar:
		print("❌ UI_Cortar no encontrado")
		return
	
	var ingrediente_a_usar = ingrediente if ingrediente else ingrediente_actual
	
	if ingrediente_a_usar and ingrediente_a_usar.nombre in ingredientes_aceptados:
		print("🔪 Iniciando corte para: ", ingrediente_a_usar.nombre)
		ingrediente_actual = ingrediente_a_usar
		minijuego_activo = true
		
		# Notificar al nivel que se inicia minijuego de corte (mouse visible)
		if nivel_autonomo and nivel_autonomo.has_method("on_minijuego_corte_iniciado"):
			nivel_autonomo.on_minijuego_corte_iniciado()
		else:
			# Fallback: usar GLOBAL directamente
			GLOBAL.set_mouse_for_kitchen_minigames()
		
		ocultar_ingrediente_en_estacion()
		ui_cortar.mostrar(ingrediente_a_usar.nombre)
		get_tree().call_group("player", "set_movimiento_activo", false)
	else:
		print("❌ No hay ingrediente válido para cortar")

func _on_minijuego_completado():
	print("✅ Corte completado")
	minijuego_activo = false
	
	# Notificar al nivel que se finaliza minijuego
	if nivel_autonomo and nivel_autonomo.has_method("on_minijuego_corte_finalizado"):
		nivel_autonomo.on_minijuego_corte_finalizado()
	else:
		# Fallback: usar GLOBAL directamente
		GLOBAL.set_mouse_for_kitchen_gameplay()
	
	if ingrediente_actual and ingrediente_actual.has_method("actualizar_estado"):
		# OBTENER CALIDAD DEL MINIJUEGO
		var calidad = ui_cortar.calidad_resultado if ui_cortar else 0
		ingrediente_actual.actualizar_estado("cortado", calidad)
		print(ingrediente_actual.nombre, " ahora está: cortado (Calidad: ", calidad, ")")
		
		# Mostrar mensaje de éxito
		mostrar_mensaje_exito(calidad)
		
		ingrediente_actual.show()
		if ingrediente_actual.has_node("CollisionShape2D"):
			ingrediente_actual.get_node("CollisionShape2D").disabled = false
		
		# Posicionar el ingrediente procesado frente a la estación
		ingrediente_actual.global_position = global_position + Vector2(60, 0)
	
	ingrediente_actual = null
	ocultar_ingrediente_en_estacion()
	get_tree().call_group("player", "set_movimiento_activo", true)

func _on_minijuego_fallido():
	print("❌ Corte fallido")
	minijuego_activo = false
	
	# Notificar al nivel que se finaliza minijuego
	if nivel_autonomo and nivel_autonomo.has_method("on_minijuego_corte_finalizado"):
		nivel_autonomo.on_minijuego_corte_finalizado()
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

func mostrar_mensaje_exito(calidad: int):
	var mensaje = Label.new()
	
	# Determinar texto según calidad
	var texto_calidad = ""
	var color = Color.GREEN
	
	match calidad:
		0: # ÓPTIMO
			texto_calidad = "⭐ CORTE PERFECTO!"
			color = Color.GOLD
		1: # ACEPTABLE
			texto_calidad = "✅ BUEN CORTE"
			color = Color.GREEN
		2: # CRUDO
			texto_calidad = "🥶 CORTE LENTO"
			color = Color.SKY_BLUE
		3: # QUEMADO
			texto_calidad = "🔥 CORTE RÁPIDO"
			color = Color.ORANGE_RED
		4: # PASADO
			texto_calidad = "💀 DEMASIADO LENTO"
			color = Color.DARK_RED
		_:
			texto_calidad = "✅ CORTE COMPLETADO"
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
	mensaje.text = "❌ CORTE FALLIDO"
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
	if minijuego_activo and ui_cortar:
		print("🔒 Forzando cierre del minijuego de corte")
		ui_cortar.ocultar()
		minijuego_activo = false
		
		# Notificar al nivel que se finaliza minijuego
		if nivel_autonomo and nivel_autonomo.has_method("on_minijuego_corte_finalizado"):
			nivel_autonomo.on_minijuego_corte_finalizado()
		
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
	
	return ingrediente.get_nombre() in ingredientes_aceptados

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
	print("=== 🔪 DEBUG ESTACIÓN CORTAR ===")
	print("Posición: ", global_position)
	print("Minijuego activo: ", minijuego_activo)
	print("Ingrediente actual: ", ingrediente_actual.nombre if ingrediente_actual else "null")
	print("Ingredientes aceptados: ", ingredientes_aceptados)
	print("UI Cortar: ", ui_cortar != null)
	print("Nivel autonomo: ", nivel_autonomo != null)
	print("================================")

# Señal para notificar cuando se completa un corte
signal corte_completado(nombre_ingrediente: String, calidad: int)
signal corte_fallido(nombre_ingrediente: String)

func _input(event):
	# Debug con tecla específica
	if event.is_action_pressed("debug_estacion_cortar"):
		debug_estacion()
	
	# Cerrar minijuego con ESC si está activo
	if event.is_action_pressed("ui_cancel") and minijuego_activo:
		print("🎮 ESC presionado - Cerrando minijuego de corte")
		force_close_minijuego()
		get_viewport().set_input_as_handled()

# Función para resetear la estación
func resetear_estacion():
	if minijuego_activo:
		force_close_minijuego()
	else:
		ingrediente_actual = null
		ocultar_ingrediente_en_estacion()
		print("🔄 Estación de cortar reseteada")

# Función para obtener información de la estación (para UI)
func get_info_estacion() -> String:
	if minijuego_activo:
		return "Cortando: " + (ingrediente_actual.nombre if ingrediente_actual else "?")
	elif ingrediente_actual:
		return "Lista para cortar: " + ingrediente_actual.nombre
	else:
		return "Estación de cortar vacía"

# Función para mostrar feedback visual cuando hay ingrediente válido
func mostrar_feedback_ingrediente_valido():
	# Efecto visual temporal
	if sprite_ingrediente:
		var tween = create_tween()
		tween.tween_property(sprite_ingrediente, "scale", Vector2(1.2, 1.2), 0.1)
		tween.tween_property(sprite_ingrediente, "scale", Vector2(1.0, 1.0), 0.1)

# Función para verificar si está ocupada
func esta_ocupada() -> bool:
	return minijuego_activo or ingrediente_actual != null

# Conectar señales del UI_Cortar si no están conectadas
func _ensure_signals_connected():
	if ui_cortar and not ui_cortar.minijuego_completado.is_connected(_on_minijuego_completado):
		ui_cortar.minijuego_completado.connect(_on_minijuego_completado)
	if ui_cortar and not ui_cortar.minijuego_fallido.is_connected(_on_minijuego_fallido):
		ui_cortar.minijuego_fallido.connect(_on_minijuego_fallido)

# Called when the node is added to the scene
func _enter_tree():
	_ensure_signals_connected()
