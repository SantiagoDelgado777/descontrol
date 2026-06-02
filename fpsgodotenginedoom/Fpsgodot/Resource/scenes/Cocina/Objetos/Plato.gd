extends Node2D
class_name Plato

@export var textura_platillo: Texture2D  # Textura base del plato vacío

var ingredientes_actuales: Array[String] = []
var calidades_ingredientes: Array[int] = []
var platillo_completado: bool = false
var recetas_nivel: Array[PlatoRecipe] = []
var receta_actual: PlatoRecipe = null  # Receta que se completó

@onready var sprite = $Sprite2D
@onready var area_deteccion = $Area2D

enum Calidad {
	OPTIMO = 0,
	ACEPTABLE = 1,  
	CRUDO = 2,
	QUEMADO = 3,
	PASADO = 4
}

func _ready():
	# AÑADIR AL GRUPO
	add_to_group("platos")
	if area_deteccion:
		area_deteccion.add_to_group("platos")
	
	# CONECTAR SEÑALES DEL AREA2D
	if area_deteccion:
		area_deteccion.area_entered.connect(_on_area_entered)
		area_deteccion.body_entered.connect(_on_body_entered)
	
	# LAS RECETAS SE RECIBIRÁN MEDIANTE set_recetas_nivel()
	print("🍽️ Plato UNIVERSAL INICIALIZADO: ", name)
	print("   - Esperando recetas del nivel...")
	
	limpiar_plato()

# NUEVA FUNCIÓN PARA RECIBIR RECETAS
func set_recetas_nivel(recetas: Array[PlatoRecipe]):
	"""Recibe las recetas del nivel (llamado por Nivel1Autonomo)"""
	recetas_nivel = recetas
	print("🍽️ Plato ", name, " recibió ", recetas_nivel.size(), " recetas")
	for receta in recetas_nivel:
		print("   - ", receta.nombre, ": ", receta.ingredientes_requeridos)

func _on_area_entered(area):
	print("🥘 AREA entró en plato ", name, ": ", area.name)
	print("   - Grupos: ", area.get_groups())
	
	# Solo procesar ingredientes
	if area.is_in_group("ingrediente"):
		print("🎯 INGREDIENTE detectado: ", area.nombre)

func _on_body_entered(body):
	print("👤 CUERPO entró en plato ", name, ": ", body.name)
	print("   - Grupos: ", body.get_groups())
	
	if body.is_in_group("player"):
		print("🎯 JUGADOR detectado en plato")

func agregar_ingrediente(ingrediente: Node) -> bool:
	if platillo_completado:
		print("❌ Plato ya completado - no se puede agregar")
		return false
	
	if not ingrediente or not is_instance_valid(ingrediente):
		print("❌ Ingrediente no válido")
		return false
	
	if not ingrediente.visible:
		print("❌ Ingrediente no visible")
		return false
	
	print("🍽️ AGREGANDO A PLATO: ", ingrediente.nombre)
	print("   - Estado: ", ingrediente.estado)
	print("   - Calidad: ", ingrediente.get_calidad() if ingrediente.has_method("get_calidad") else "N/A")
	
	# VERIFICAR SI EL INGREDIENTE (EN CUALQUIER ESTADO) YA ESTÁ EN EL PLATO
	for id_existente in ingredientes_actuales:
		var nombre_existente = extraer_nombre_base(id_existente)
		if nombre_existente == ingrediente.nombre:
			print("❌ El plato ya tiene ", ingrediente.nombre, " (no se permiten diferentes estados)")
			
			# Efecto visual de rechazo
			if sprite:
				var tween = create_tween()
				tween.tween_property(sprite, "modulate", Color.RED, 0.1)
				tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
			
			# Devolver el ingrediente
			if ingrediente.has_node("CollisionShape2D"):
				ingrediente.get_node("CollisionShape2D").disabled = false
			
			ingrediente.global_position = global_position + Vector2(50, 0)
			ingrediente.show()
			
			return false
	
	# ACEPTAR INGREDIENTES CRUDOS Y PROCESADOS
	var id_ingrediente = ingrediente.get_id_completo()
	var calidad_ingrediente = ingrediente.get_calidad() if ingrediente.has_method("get_calidad") else 0
	
	ingredientes_actuales.append(id_ingrediente)
	calidades_ingredientes.append(calidad_ingrediente)
	
	print("✅ AGREGADO: ", id_ingrediente, " (Calidad: ", calidad_ingrediente, ")")
	print("📦 Plato ahora contiene: ", ingredientes_actuales)
	
	# Hacer que el ingrediente se quede en el plato
	if ingrediente.get_parent():
		ingrediente.get_parent().remove_child(ingrediente)
	
	add_child(ingrediente)
	
	# Posicionar el ingrediente encima del plato con offset
	var offset_x = (ingredientes_actuales.size() - 1) * 25
	ingrediente.global_position = global_position + Vector2(offset_x - 30, -20)
	ingrediente.z_index = 5
	
	# Desactivar colisiones del ingrediente
	if ingrediente.has_node("CollisionShape2D"):
		ingrediente.get_node("CollisionShape2D").disabled = true
	
	# Efecto visual
	actualizar_visual_plato()
	
	# ⚠️ ELIMINADA LA VERIFICACIÓN AUTOMÁTICA DE RECETAS
	# Las recetas solo se verificarán cuando el plato esté en la mesa de confirmación
	print("🔍 Ingrediente agregado - Lleva el plato a la mesa de confirmación para completar la receta")
	
	return true

# NUEVO SISTEMA MEJORADO DE VERIFICACIÓN DE RECETAS
func verificar_todas_recetas() -> bool:
	"""Verifica todas las recetas disponibles - SOLO se llama desde la mesa de confirmación"""
	if platillo_completado:
		return false
	
	print("🔍 Verificando recetas CREATIVAS para plato: ", name)
	print("   - Ingredientes actuales: ", ingredientes_actuales)
	print("   - Estados disponibles: ", obtener_estados_unicos())
	
	# PRIMERO: Verificar recetas principales (exact match)
	for receta in recetas_nivel:
		if ingredientes_coinciden_exactamente(ingredientes_actuales, receta.ingredientes_requeridos):
			completar_platillo_principal(receta)
			return true
	
	# SEGUNDO: Verificar recetas alternativas por nombre base (sin estado)
	for receta in recetas_nivel:
		if ingredientes_coinciden_por_nombre(ingredientes_actuales, receta.ingredientes_requeridos):
			completar_platillo_alternativo_creativo(receta)
			return true
	
	# TERCERO: Verificar si hay suficientes ingredientes para receta improvisada
	var receta_improvisada = generar_receta_improvisada()
	if receta_improvisada:
		completar_platillo_improvisado(receta_improvisada)
		return true
	
	print("❌ No se encontró receta válida")
	return false

# NUEVA FUNCIÓN: Coincidencia exacta (con estados)
func ingredientes_coinciden_exactamente(actuales: Array[String], requeridos: Array[String]) -> bool:
	"""Coincidencia EXACTA - mismos ingredientes y mismos estados"""
	for ingrediente in requeridos:
		if not actuales.has(ingrediente):
			return false
	return true

# NUEVA FUNCIÓN: Coincidencia por nombre base (ignorando estado)
func ingredientes_coinciden_por_nombre(actuales: Array[String], requeridos: Array[String]) -> bool:
	"""Coincidencia por NOMBRE BASE - mismos ingredientes pero estados diferentes"""
	var nombres_actuales = obtener_nombres_base(actuales)
	var nombres_requeridos = obtener_nombres_base(requeridos)
	
	for nombre in nombres_requeridos:
		if not nombres_actuales.has(nombre):
			return false
	return true

# FUNCIONES CORREGIDAS PARA GODOT 4.4.1
func obtener_nombres_base(ingredientes: Array[String]) -> Array[String]:
	var nombres: Array[String] = []
	for ingrediente in ingredientes:
		var nombre_base = extraer_nombre_base(ingrediente)
		nombres.append(nombre_base)
	return nombres

func obtener_estados_unicos() -> Array[String]:
	var estados: Array[String] = []
	for ingrediente in ingredientes_actuales:
		var estado = extraer_estado(ingrediente)
		if estado != "" and not estados.has(estado):
			estados.append(estado)
	return estados

# FUNCIONES AUXILIARES CORREGIDAS
func extraer_nombre_base(id_ingrediente: String) -> String:
	var partes: PackedStringArray = id_ingrediente.split("_")
	if partes.size() > 0:
		return String(partes[0])  # Convertir explícitamente a String
	return id_ingrediente

func extraer_estado(id_ingrediente: String) -> String:
	var partes: PackedStringArray = id_ingrediente.split("_")
	if partes.size() > 1:
		return String(partes[1])  # Convertir explícitamente a String
	return ""

# NUEVA FUNCIÓN: Generar receta improvisada
func generar_receta_improvisada() -> Dictionary:
	"""Genera una receta improvisada basada en los ingredientes actuales"""
	if ingredientes_actuales.size() < 2:
		return {}
	
	var nombres_base = obtener_nombres_base(ingredientes_actuales)
	var nombre_platillo = "Mezcla de " + ", ".join(nombres_base)
	
	# Calcular calidad promedio para determinar el tipo de platillo
	var calidad_promedio = calcular_calidad_promedio()
	
	var descripcion = ""
	if calidad_promedio <= Calidad.ACEPTABLE:
		descripcion = "Una deliciosa creación del chef"
	else:
		descripcion = "Una mezcla experimental interesante"
	
	return {
		"nombre": nombre_platillo,
		"textura": textura_platillo,  # Usar textura base del plato
		"es_improvisado": true,
		"descripcion": descripcion,
		"calidad_base": calidad_promedio
	}

# NUEVA FUNCIÓN: Completar platillo alternativo creativo
func completar_platillo_alternativo_creativo(receta: PlatoRecipe):
	"""Completa un platillo cuando los ingredientes coinciden por nombre pero no por estado"""
	platillo_completado = true
	
	var nombre_platillo = receta.nombre + " (Variante)"
	var calidad_final = calcular_calidad_platillo()
	
	print("🍳 ¡Receta alternativa completada: ", nombre_platillo, "!")
	print("   - Estados utilizados: ", obtener_estados_unicos())
	print("   - Calidad: ", get_icono_calidad(calidad_final))
	
	# Mostrar el platillo resultante
	mostrar_platillo(receta.textura_platillo, nombre_platillo)
	
	# Notificar al nivel
	var nivel = get_tree().current_scene
	if nivel and nivel.has_method("notificar_platillo_completado"):
		nivel.notificar_platillo_completado(nombre_platillo, calidad_final)
	
	# Efecto visual especial para recetas alternativas
	crear_efecto_alternativo(calidad_final)

# NUEVA FUNCIÓN: Completar platillo improvisado
func completar_platillo_improvisado(datos_platillo: Dictionary):
	"""Completa un platillo improvisado creado a partir de los ingredientes disponibles"""
	platillo_completado = true
	
	var calidad_final = datos_platillo.get("calidad_base", Calidad.ACEPTABLE)
	
	print("🎨 ¡Receta improvisada creada: ", datos_platillo["nombre"], "!")
	print("   - Descripción: ", datos_platillo["descripcion"])
	print("   - Calidad: ", get_icono_calidad(calidad_final))
	
	# Mostrar el platillo resultante
	mostrar_platillo(datos_platillo["textura"], datos_platillo["nombre"])
	
	# Notificar al nivel
	var nivel = get_tree().current_scene
	if nivel and nivel.has_method("notificar_platillo_completado"):
		nivel.notificar_platillo_completado(datos_platillo["nombre"], calidad_final)
	
	# Efecto visual especial para recetas improvisadas
	crear_efecto_improvisado(calidad_final)

# FUNCIONES EXISTENTES ACTUALIZADAS
func completar_platillo_principal(receta: PlatoRecipe):
	platillo_completado = true
	receta_actual = receta
	
	# CALCULAR CALIDAD FINAL DEL PLATILLO
	var calidad_final = calcular_calidad_platillo()
	
	# USAR TEXTURAS ESPECÍFICAS SEGÚN CALIDAD
	var textura_a_usar = receta.textura_platillo
	
	match calidad_final:
		Calidad.OPTIMO:
			print("⭐ ¡Platillo PERFECTO! Todos los ingredientes óptimos")
			if receta.textura_platillo:
				textura_a_usar = receta.textura_platillo
		Calidad.ACEPTABLE:
			print("✅ ¡Platillo ACEPTABLE! Algunos ingredientes regulares")
			if receta.textura_platillo:
				textura_a_usar = receta.textura_platillo
		Calidad.CRUDO:
			print("🥶 ¡Platillo CRUDO! Demasiados ingredientes crudos/mal cocidos")
			if receta.textura_crudo:
				textura_a_usar = receta.textura_crudo
			else:
				textura_a_usar = receta.textura_platillo
		Calidad.QUEMADO:
			print("🔥 ¡Platillo QUEMADO! Demasiados ingredientes quemados")
			if receta.textura_quemado:
				textura_a_usar = receta.textura_quemado
			else:
				textura_a_usar = receta.textura_platillo
		Calidad.PASADO:
			print("💀 ¡Platillo PASADO! Demasiados ingredientes en mal estado")
			if receta.textura_platillo:
				textura_a_usar = receta.textura_platillo
	
	mostrar_platillo(textura_a_usar, receta.nombre)
	
	# Notificar al nivel CON CALIDAD
	var nivel = get_tree().current_scene
	if nivel and nivel.has_method("notificar_platillo_completado"):
		nivel.notificar_platillo_completado(receta.nombre, calidad_final)
	
	# Efectos especiales según calidad
	crear_efecto_exito(calidad_final)
	
	print("🎉 ¡Receta completada: ", receta.nombre, "!")

func calcular_calidad_platillo() -> int:
	if calidades_ingredientes.is_empty():
		return Calidad.OPTIMO
	
	var suma_calidades = 0
	var ingredientes_quemados = 0
	var ingredientes_crudos = 0
	var ingredientes_pasados = 0
	
	for calidad in calidades_ingredientes:
		suma_calidades += calidad
		if calidad == Calidad.QUEMADO:
			ingredientes_quemados += 1
		elif calidad == Calidad.CRUDO:
			ingredientes_crudos += 1
		elif calidad == Calidad.PASADO:
			ingredientes_pasados += 1
	
	# Si hay muchos ingredientes quemados -> platillo quemado
	if ingredientes_quemados >= calidades_ingredientes.size() / 2:
		return Calidad.QUEMADO
	
	# Si hay muchos ingredientes crudos -> platillo crudo
	if ingredientes_crudos >= calidades_ingredientes.size() / 2:
		return Calidad.CRUDO
	
	# Si hay muchos ingredientes pasados -> platillo pasado
	if ingredientes_pasados >= calidades_ingredientes.size() / 2:
		return Calidad.PASADO
	
	# Calcular calidad promedio
	var calidad_promedio = suma_calidades / calidades_ingredientes.size()
	
	if calidad_promedio <= 0.5:  # Mayoría óptimos
		return Calidad.OPTIMO
	elif calidad_promedio <= 1.5:  # Mayoría aceptables
		return Calidad.ACEPTABLE
	else:  # Muchos de baja calidad pero no mayoría
		return Calidad.ACEPTABLE

# NUEVA FUNCIÓN: Calcular calidad promedio simple
func calcular_calidad_promedio() -> int:
	if calidades_ingredientes.is_empty():
		return Calidad.OPTIMO
	
	var suma = 0
	for calidad in calidades_ingredientes:
		suma += calidad
	
	return int(suma / calidades_ingredientes.size())

# NUEVAS FUNCIONES DE EFECTO VISUAL
func crear_efecto_alternativo(calidad: int):
	"""Efecto visual para recetas alternativas"""
	if sprite:
		var tween = create_tween()
		tween.set_parallel(true)
		
		# Animación de brillo dorado
		tween.tween_property(sprite, "modulate", Color.GOLD, 0.3)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
		
		# Efecto de rotación suave
		tween.tween_property(sprite, "rotation_degrees", 5, 0.15)
		tween.tween_property(sprite, "rotation_degrees", -5, 0.15)
		tween.tween_property(sprite, "rotation_degrees", 0, 0.15)

func crear_efecto_improvisado(calidad: int):
	"""Efecto visual para recetas improvisadas"""
	if sprite:
		var tween = create_tween()
		tween.set_parallel(true)
		
		# Colores cambiantes (efecto arcoíris)
		tween.tween_property(sprite, "modulate", Color(1.0, 0.5, 0.5), 0.2)  # Rojo
		tween.tween_property(sprite, "modulate", Color(1.0, 1.0, 0.5), 0.2)  # Amarillo
		tween.tween_property(sprite, "modulate", Color(0.5, 1.0, 0.5), 0.2)  # Verde
		tween.tween_property(sprite, "modulate", Color(0.5, 0.5, 1.0), 0.2)  # Azul
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)  # Normal

# FUNCIONES EXISTENTES MANTENIDAS
func actualizar_visual_plato():
	if sprite:
		var tween = create_tween()
		tween.tween_property(sprite, "scale", Vector2(1.1, 1.1), 0.1)
		tween.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.1)

func crear_efecto_exito(calidad: int):
	# Efecto visual simple sin partículas
	if sprite:
		var tween = create_tween()
		tween.set_parallel(true)
		
		# Animación de escala
		tween.tween_property(sprite, "scale", Vector2(1.3, 1.3), 0.2)
		tween.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.3)
		
		# Cambio de color según calidad
		match calidad:
			Calidad.OPTIMO:
				tween.tween_property(sprite, "modulate", Color.GOLD, 0.1)
				tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
			Calidad.ACEPTABLE:
				tween.tween_property(sprite, "modulate", Color.GREEN, 0.1)
				tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
			Calidad.CRUDO:
				tween.tween_property(sprite, "modulate", Color.SKY_BLUE, 0.1)
				tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
			Calidad.QUEMADO:
				tween.tween_property(sprite, "modulate", Color.DARK_RED, 0.1)
				tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
			Calidad.PASADO:
				tween.tween_property(sprite, "modulate", Color.DARK_GRAY, 0.1)
				tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)

func mostrar_platillo(textura: Texture2D, nombre_platillo: String):
	if sprite:
		sprite.texture = textura
		sprite.modulate = Color.WHITE
		sprite.scale = Vector2(1.2, 1.2)  # Efecto de aparición
	
	# Efecto visual
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.5)
	tween.set_ease(Tween.EASE_OUT)
	
	print("🖼️ Mostrando platillo: ", nombre_platillo)

func limpiar_plato():
	# Eliminar todos los ingredientes hijos
	for child in get_children():
		if child.is_in_group("ingrediente"):
			child.queue_free()
	
	ingredientes_actuales.clear()
	calidades_ingredientes.clear()
	platillo_completado = false
	receta_actual = null
	
	if sprite:
		sprite.texture = textura_platillo
		sprite.modulate = Color.WHITE
	
	print("🧹 ", name, " limpiado - Ahora contiene: ", ingredientes_actuales)

# NUEVA FUNCIÓN: Obtener icono de calidad
func get_icono_calidad(calidad: int) -> String:
	match calidad:
		Calidad.OPTIMO: return "⭐"
		Calidad.ACEPTABLE: return "✅"
		Calidad.CRUDO: return "🥶"
		Calidad.QUEMADO: return "🔥"
		Calidad.PASADO: return "💀"
		_: return "❓"

# FUNCIONES PARA NIVEL AUTÓNOMO
func get_ingredientes_actuales() -> Array[String]:
	return ingredientes_actuales.duplicate()

func esta_completado() -> bool:
	return platillo_completado

func get_nombre_receta() -> String:
	return receta_actual.nombre if receta_actual else "Sin receta"

func puede_agregar_ingrediente(ingrediente: Node) -> bool:
	if not ingrediente or platillo_completado:
		return false
	
	# Verificar por NOMBRE del ingrediente (sin importar el estado)
	for id_existente in ingredientes_actuales:
		var nombre_existente = extraer_nombre_base(id_existente)
		if nombre_existente == ingrediente.nombre:
			print("❌ El plato ya tiene ", ingrediente.nombre, " (en estado diferente)")
			return false
	
	return true

# NUEVA FUNCIÓN: Obtener información del estado del plato
func get_info_plato() -> String:
	var info = "Plato: " + name + "\n"
	info += "Completado: " + ("Sí" if platillo_completado else "No") + "\n"
	info += "Ingredientes: " + str(ingredientes_actuales.size()) + "\n"
	
	if platillo_completado and receta_actual:
		info += "Receta: " + receta_actual.nombre + "\n"
	elif ingredientes_actuales.size() > 0:
		info += "Ingredientes actuales:\n"
		for i in range(ingredientes_actuales.size()):
			var calidad_texto = get_icono_calidad(calidades_ingredientes[i])
			info += "  - " + ingredientes_actuales[i] + " " + calidad_texto + "\n"
	else:
		info += "Plato vacío"
	
	return info

# NUEVA FUNCIÓN: Verificar si puede ser transportado
func puede_ser_transportado() -> bool:
	# Los platos pueden ser transportados si no están completados
	# o si están completados pero el jugador quiere moverlos
	return true

# NUEVA FUNCIÓN: Resetear para reutilizar (si se necesita)
func resetear_para_reuso():
	"""Resetea el plato para ser reutilizado (mantiene ingredientes pero permite modificar)"""
	if platillo_completado:
		platillo_completado = false
		receta_actual = null
		print("🔄 Plato ", name, " reseteado para reuso")

# Función para debug
func _input(event):
	if event.is_action_pressed("ui_select"):  # F1
		print("=== DEBUG PLATO UNIVERSAL ", name, " ===")
		print("Ingredientes actuales: ", ingredientes_actuales)
		print("Calidades ingredientes: ", calidades_ingredientes)
		print("Platillo completado: ", platillo_completado)
		print("Receta actual: ", receta_actual.nombre if receta_actual else "null")
		print("Recetas cargadas: ", recetas_nivel.size())
		print("Puede ser transportado: ", puede_ser_transportado())
		print("Estados únicos: ", obtener_estados_unicos())
		print("Nombres base: ", obtener_nombres_base(ingredientes_actuales)) 
