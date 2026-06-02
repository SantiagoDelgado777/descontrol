extends Node2D
class_name Nivel1Autonomo

@export var recetas_nivel: Array[PlatoRecipe] = []
var platillos_completados: Array[String] = []
var sistema_tiempo: SistemaTiempoEconomia
var ui_tiempo: Control
var mensaje_resultados: Label = null

func _ready():
	add_to_group("nivel_autonomo")
	# CONFIGURAR MOUSE PARA COCINA
	GLOBAL.set_mouse_for_kitchen_gameplay()
	
	# CARGAR RECETAS DESDE ARCHIVOS .TRES
	cargar_recetas_desde_recursos()
	
	# INICIALIZAR SISTEMA DE TIEMPO
	inicializar_sistema_tiempo()
	
	print("🎮 Nivel 1 - ¡Listo!")
	print("📋 Recetas cargadas:")
	for receta in recetas_nivel:
		print("   - ", receta.nombre, ": ", receta.ingredientes_requeridos)
	debug_ingredientes_globales()
	
	# Notificar a platos Y mesas que las recetas están listas
	await get_tree().process_frame
	notificar_platos_recetas_cargadas()
	notificar_mesas_recetas_cargadas()

# NUEVA FUNCIÓN PARA PLATOS UNIVERSALES
func get_recetas_nivel() -> Array[PlatoRecipe]:
	"""Devuelve las recetas disponibles en el nivel para que los platos las usen"""
	return recetas_nivel.duplicate()

# NUEVA FUNCIÓN PARA NOTIFICAR MESAS
func notificar_mesas_recetas_cargadas():
	"""Notifica a todas las mesas que las recetas están cargadas"""
	var mesas = get_tree().get_nodes_in_group("mesas_confirmacion")
	for mesa in mesas:
		if mesa.has_method("set_recetas_nivel"):
			mesa.set_recetas_nivel(recetas_nivel.duplicate())
			print("📋 Recetas enviadas a mesa: ", mesa.name)

func notificar_platos_recetas_cargadas():
	"""Notifica a todos los platos que las recetas están cargadas"""
	var platos = get_tree().get_nodes_in_group("platos")
	for plato in platos:
		if plato.has_method("set_recetas_nivel"):
			plato.set_recetas_nivel(recetas_nivel.duplicate())
			print("📋 Recetas enviadas a plato: ", plato.name)

func cargar_recetas_desde_recursos():
	# Lista de rutas de recursos .tres
	var rutas_recetas = [
		"res://Resource/scenes/Cocina/Data/Recetas/Receta_Sandwich_Simple.tres",
		"res://Resource/scenes/Cocina/Data/Recetas/Receta_Ensalada_Simple.tres",
		"res://Resource/scenes/Cocina/Data/Recetas/Plato_Mixto.tres",
		"res://Resource/scenes/Cocina/Data/Recetas/Receta_Omelette.tres"
	]
	
	# Cargar cada recurso
	for ruta in rutas_recetas:
		if ResourceLoader.exists(ruta):
			var receta = load(ruta)
			if receta and receta is PlatoRecipe:
				recetas_nivel.append(receta)
				print("✅ Cargada: ", receta.nombre)
			else:
				print("❌ Error cargando: ", ruta)
		else:
			print("⚠️ No existe: ", ruta)
	
	# Si no se cargaron recetas, crear algunas por defecto
	if recetas_nivel.is_empty():
		print("⚠️ No se cargaron recetas, creando por defecto...")
		crear_recetas_por_defecto()

func crear_recetas_por_defecto():
	# Receta por defecto si no hay recursos
	var receta_default = PlatoRecipe.new()
	receta_default.nombre = "Sandwich Simple"
	receta_default.ingredientes_requeridos = ["Cebolla_cortado", "Jitomate_cortado"]
	recetas_nivel = [receta_default]

func inicializar_sistema_tiempo():
	# Crear instancia del sistema de tiempo
	sistema_tiempo = SistemaTiempoEconomia.new()
	sistema_tiempo.tiempo_por_nivel = 120.0  # 2 minutos para probar
	add_child(sistema_tiempo)
	
	# Conectar señales del sistema de tiempo
	sistema_tiempo.tiempo_actualizado.connect(_on_tiempo_actualizado)
	sistema_tiempo.dia_completado.connect(_on_dia_completado)
	sistema_tiempo.platillo_vendido.connect(_on_platillo_vendido)
	
	# Crear UI básica del tiempo
	crear_ui_tiempo_basica()
	
	# Iniciar después de un breve delay
	await get_tree().create_timer(1.0).timeout
	sistema_tiempo.iniciar_nivel()
	print("⏰ Sistema de tiempo iniciado - ", sistema_tiempo.tiempo_por_nivel, " segundos")

func crear_ui_tiempo_basica():
	# Panel de fondo para la UI de tiempo
	var panel_tiempo = Panel.new()
	panel_tiempo.name = "PanelTiempo"
	panel_tiempo.size = Vector2(300, 100)
	panel_tiempo.position = Vector2(10, 10)
	panel_tiempo.add_theme_stylebox_override("panel", create_panel_style())
	add_child(panel_tiempo)
	
	# Label del tiempo
	var label_tiempo = Label.new()
	label_tiempo.name = "LabelTiempo"
	label_tiempo.add_theme_font_size_override("font_size", 32)
	label_tiempo.add_theme_color_override("font_color", Color.WHITE)
	label_tiempo.position = Vector2(20, 20)
	label_tiempo.text = "02:00"
	panel_tiempo.add_child(label_tiempo)
	
	# Label del día
	var label_dia = Label.new()
	label_dia.name = "LabelDia"
	label_dia.add_theme_font_size_override("font_size", 18)
	label_dia.add_theme_color_override("font_color", Color.LIGHT_YELLOW)
	label_dia.position = Vector2(20, 60)
	label_dia.text = "Día: " + sistema_tiempo.obtener_nombre_dia(sistema_tiempo.dia_actual)
	panel_tiempo.add_child(label_dia)
	
	# Label de ganancias
	var label_ganancias = Label.new()
	label_ganancias.name = "LabelGanancias"
	label_ganancias.add_theme_font_size_override("font_size", 16)
	label_ganancias.add_theme_color_override("font_color", Color.LIGHT_GREEN)
	label_ganancias.position = Vector2(150, 60)
	label_ganancias.text = "Ganancias: $0"
	panel_tiempo.add_child(label_ganancias)

func create_panel_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.7)
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_color = Color.GOLD
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_right = 10
	style.corner_radius_bottom_left = 10
	return style

func _on_tiempo_actualizado(segundos_restantes: int):
	var label_tiempo = get_node_or_null("PanelTiempo/LabelTiempo")
	if label_tiempo:
		var minutos = segundos_restantes / 60
		var segundos = segundos_restantes % 60
		label_tiempo.text = "%02d:%02d" % [minutos, segundos]
		
		# Cambiar color según el tiempo
		if segundos_restantes <= 10:
			label_tiempo.modulate = Color.RED
		elif segundos_restantes <= 30:
			label_tiempo.modulate = Color.YELLOW
		else:
			label_tiempo.modulate = Color.WHITE

func _on_dia_completado(platos_vendidos: int, ganancias_totales: int, platos_preparados: int):
	print("🎊 Día completado!")
	print("   Platos preparados: ", platos_preparados)
	print("   Platos vendidos: ", platos_vendidos)
	print("   Ganancias: $", ganancias_totales)
	
	# USAR DINERO GLOBAL
	GLOBAL.add_money_global(ganancias_totales, "cocina_dia")
	
	# Actualizar label de ganancias
	var label_ganancias = get_node_or_null("PanelTiempo/LabelGanancias")
	if label_ganancias:
		label_ganancias.text = "Ganancias: $" + str(ganancias_totales)
	
	# Mostrar mensaje de resultados
	mostrar_resultados(platos_vendidos, ganancias_totales, platos_preparados)
	
	# Desactivar movimiento del jugador
	get_tree().call_group("player", "set_movimiento_activo", false)
	
	# Mouse visible para resultados
	GLOBAL.set_mouse_for_kitchen_ui()
	
	# Programar el cambio al nivel de entrega después de mostrar resultados
	await get_tree().create_timer(5.0).timeout  # Esperar 5 segundos para que el jugador vea los resultados
	
	# Ir al nivel de entrega
	ir_a_nivel_entrega()

func _on_platillo_vendido(nombre_platillo: String, calidad: int, ganancia: int):
	print("💰 Vendido: ", nombre_platillo, " - Calidad: ", calidad, " - +$", ganancia)
	
	# USAR DINERO GLOBAL
	GLOBAL.add_money_global(ganancia, "cocina_platillo")
	
	# Mostrar efecto visual de ganancia
	mostrar_efecto_ganancia(ganancia)

func mostrar_efecto_ganancia(ganancia: int):
	var efecto = Label.new()
	efecto.text = "+$" + str(ganancia)
	efecto.add_theme_font_size_override("font_size", 20)
	efecto.add_theme_color_override("font_color", Color.GREEN)
	
	# Posicionar en el centro de la pantalla
	var viewport_size = get_viewport().get_visible_rect().size
	efecto.position = Vector2(viewport_size.x / 2 - 50, viewport_size.y / 2 - 100)
	efecto.size = Vector2(100, 30)
	
	add_child(efecto)
	
	# Animación
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(efecto, "position:y", efecto.position.y - 100, 1.0)
	tween.tween_property(efecto, "modulate:a", 0.0, 1.0)
	tween.tween_callback(efecto.queue_free).set_delay(1.0)

func mostrar_resultados(platos_vendidos: int, ganancias: int, platos_preparados: int):
	if mensaje_resultados:
		mensaje_resultados.queue_free()
	
	mensaje_resultados = Label.new()
	mensaje_resultados.name = "MensajeResultados"
	
	var texto = "📊 DÍA TERMINADO! 📊\n\n"
	texto += "Platos preparados: " + str(platos_preparados) + "\n"
	texto += "Platos vendidos: " + str(platos_vendidos) + "\n"
	texto += "Ganancias totales: $" + str(ganancias) + "\n\n"
	texto += "Día: " + sistema_tiempo.obtener_nombre_dia(sistema_tiempo.dia_actual) + "\n"
	texto += "Multiplicador: x" + str(sistema_tiempo.multiplicador_dia[sistema_tiempo.dia_actual]) + "\n\n"
	texto += "Presiona R para reiniciar\n"
	texto += "Presiona ESPACIO para continuar al siguiente día"
	
	mensaje_resultados.text = texto
	mensaje_resultados.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mensaje_resultados.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mensaje_resultados.add_theme_font_size_override("font_size", 24)
	mensaje_resultados.add_theme_color_override("font_color", Color.GOLD)
	
	var viewport_size = get_viewport().get_visible_rect().size
	mensaje_resultados.position = Vector2(viewport_size.x / 2 - 300, viewport_size.y / 2 - 200)
	mensaje_resultados.size = Vector2(600, 400)
	
	# Fondo del mensaje
	var fondo_mensaje = ColorRect.new()
	fondo_mensaje.name = "FondoResultados"
	fondo_mensaje.color = Color(0, 0, 0, 0.8)
	fondo_mensaje.size = Vector2(650, 450)
	fondo_mensaje.position = Vector2(viewport_size.x / 2 - 325, viewport_size.y / 2 - 225)
	fondo_mensaje.z_index = -1
	
	add_child(fondo_mensaje)
	add_child(mensaje_resultados)

func notificar_platillo_completado(nombre_platillo: String, calidad: int):
	print("🏆 Platillo completado: ", nombre_platillo)
	
	# Registrar en el sistema de tiempo
	if sistema_tiempo and sistema_tiempo.tiempo_activo:
		sistema_tiempo.registrar_platillo_completado(nombre_platillo, calidad)
	
	if not nombre_platillo in platillos_completados:
		platillos_completados.append(nombre_platillo)
		print("📈 Progreso recetas: ", platillos_completados.size(), "/", recetas_nivel.size())

func verificar_victoria():
	# Esta función ya no termina el nivel automáticamente
	# El nivel termina por tiempo ahora
	var platos = get_tree().get_nodes_in_group("platos")
	var completados = 0
	
	for plato in platos:
		if plato.has_method("esta_completado") and plato.esta_completado():
			completados += 1
	
	print("📊 Progreso platos completados: ", completados, "/", recetas_nivel.size())
	
	# Solo mostrar mensaje si se completan todas las recetas
	if completados >= recetas_nivel.size() and sistema_tiempo.tiempo_activo:
		print("🎉 ¡Todas las recetas completadas! Tiempo restante: ", sistema_tiempo.get_tiempo_formateado())

func ganar_nivel():
	# Esta función ya no se usa para terminar el nivel
	# Se mantiene por compatibilidad pero el tiempo controla el fin del nivel
	print("🎉 ¡Todas las recetas completadas!")

func mostrar_mensaje_ganador():
	# Esta función ya no se usa
	pass

func _input(event):
	# Debug del estado del mouse
	if event.is_action_pressed("debug_mouse"):
		GLOBAL.debug_mouse_state()
	
	if event.is_action_pressed("ui_accept"):  # Barra espaciadora - Debug
		print("=== DEBUG RECETAS ===")
		for i in range(recetas_nivel.size()):
			var receta = recetas_nivel[i]
			print("📝 ", i + 1, ": ", receta.nombre, " - ", receta.ingredientes_requeridos)
		
		# Verificar estado del sistema de tiempo
		if sistema_tiempo:
			print("⏰ Tiempo restante: ", sistema_tiempo.get_tiempo_formateado())
			print("📦 Platos preparados: ", sistema_tiempo.platos_preparados.size())
			print("💰 Ganancias: $", sistema_tiempo.ganancias_totales)
		
		# NUEVO: Debug de mesas y platos
		print("=== DEBUG MESAS Y PLATOS ===")
		var mesas = get_tree().get_nodes_in_group("mesas_confirmacion")
		print("📊 Mesas en escena: ", mesas.size())
		for mesa in mesas:
			if mesa.has_method("get_info_mesa"):
				print("   - ", mesa.name, ": ", mesa.get_info_mesa())
		
		var platos = get_tree().get_nodes_in_group("platos")
		print("📊 Platos en escena: ", platos.size())
		for plato in platos:
			if plato.has_method("get_info_plato"):
				print("   - ", plato.name, ": ", plato.get_info_plato())
	
	if event.is_action_pressed("restart"):  # Tecla R
		reiniciar_nivel()
	
	if event.is_action_pressed("ui_select") and mensaje_resultados:  # Espacio cuando hay resultados
		if not sistema_tiempo.tiempo_activo:
			siguiente_dia()

func siguiente_dia():
	print("🔄 Iniciando siguiente día...")
	
	# Limpiar mensaje de resultados
	if mensaje_resultados:
		mensaje_resultados.queue_free()
	var fondo = get_node_or_null("FondoResultados")
	if fondo:
		fondo.queue_free()
	
	# Verificar si es el último día (puedes ajustar esta lógica)
	var es_ultimo_dia = sistema_tiempo.dia_actual >= 7  # Ejemplo: después del día 7
	
	if es_ultimo_dia:
		print("🏁 Último día completado - Yendo a nivel de entrega")
		ir_a_nivel_entrega()
		return
	
	# Avanzar al siguiente día
	sistema_tiempo.avanzar_dia()
	
	# Actualizar label del día
	var label_dia = get_node_or_null("PanelTiempo/LabelDia")
	if label_dia:
		label_dia.text = "Día: " + sistema_tiempo.obtener_nombre_dia(sistema_tiempo.dia_actual)
	
	# Reiniciar platillos completados
	platillos_completados.clear()
	
	# Limpiar todos los platos
	var platos = get_tree().get_nodes_in_group("platos")
	for plato in platos:
		if plato.has_method("limpiar_plato"):
			plato.limpiar_plato()
	
	# Reactivar movimiento del jugador
	get_tree().call_group("player", "set_movimiento_activo", true)
	
	# Restaurar mouse para gameplay
	GLOBAL.set_mouse_for_kitchen_gameplay()
	
	# Iniciar nuevo día después de breve delay
	await get_tree().create_timer(1.0).timeout
	sistema_tiempo.iniciar_nivel()
	
	print("🎯 Nuevo día iniciado: ", sistema_tiempo.obtener_nombre_dia(sistema_tiempo.dia_actual))

func reiniciar_nivel():
	# Restaurar mouse para gameplay antes de reiniciar
	GLOBAL.set_mouse_for_kitchen_gameplay()
	get_tree().reload_current_scene()

# Función para pausar/reanudar el tiempo (útil para pausas)
func set_tiempo_activo(activo: bool):
	if sistema_tiempo:
		if activo:
			sistema_tiempo.reanudar_tiempo()
		else:
			sistema_tiempo.pausar_tiempo()

# Función para debug rápido
func debug_estado_actual():
	print("=== 🎯 DEBUG ESTADO ACTUAL ===")
	print("Tiempo activo: ", sistema_tiempo.tiempo_activo if sistema_tiempo else "N/A")
	print("Tiempo restante: ", sistema_tiempo.get_tiempo_formateado() if sistema_tiempo else "N/A")
	print("Platos preparados: ", sistema_tiempo.platos_preparados.size() if sistema_tiempo else "N/A")
	print("Platillos completados: ", platillos_completados.size())
	print("Recetas cargadas: ", recetas_nivel.size())
	
	# NUEVO: Información de mesas
	var mesas = get_tree().get_nodes_in_group("mesas_confirmacion")
	print("Mesas de confirmación: ", mesas.size())
	
	# NUEVO: Información de platos
	var platos = get_tree().get_nodes_in_group("platos")
	print("Platos en escena: ", platos.size())
	var platos_completados = 0
	for plato in platos:
		if plato.has_method("esta_completado") and plato.esta_completado():
			platos_completados += 1
	print("Platos completados: ", platos_completados)
	
	print("==============================")

# En Nivel1Autonomo.gd - función para obtener datos
func obtener_datos_cocina() -> Dictionary:
	return {
		"ganancias_totales": sistema_tiempo.ganancias_totales if sistema_tiempo else 0,
		"platillos_completados": platillos_completados.duplicate(),
		"recetas_completadas": recetas_nivel.size(),
		"ingredientes_utilizados": obtener_ingredientes_utilizados()
	}

func obtener_ingredientes_utilizados() -> Array:
	var ingredientes = []
	var platos = get_tree().get_nodes_in_group("platos")
	for plato in platos:
		if plato.has_method("get_ingredientes_actuales"):
			ingredientes.append_array(plato.get_ingredientes_actuales())
	return ingredientes

# Función para manejar cuando se abre/cierra la heladera
func on_heladera_abierta():
	"""Llamar cuando se abre la heladera"""
	GLOBAL.set_mouse_for_kitchen_ui()

func on_heladera_cerrada():
	"""Llamar cuando se cierra la heladera"""
	GLOBAL.set_mouse_for_kitchen_gameplay()

# Función para manejar cuando se inicia/finaliza minijuego de corte
func on_minijuego_corte_iniciado():
	"""Llamar cuando se inicia minijuego de corte"""
	GLOBAL.set_mouse_for_kitchen_minigames()

func on_minijuego_corte_finalizado():
	"""Llamar cuando se finaliza minijuego de corte"""
	GLOBAL.set_mouse_for_kitchen_gameplay()

# Función para manejar cuando se inicia/finaliza minijuego de cocción
func on_minijuego_coccion_iniciado():
	"""Llamar cuando se inicia minijuego de cocción"""
	# Para cocción normalmente se usa teclas, mantener mouse capturado
	GLOBAL.set_mouse_for_kitchen_gameplay()

func on_minijuego_coccion_finalizado():
	"""Llamar cuando se finaliza minijuego de cocción"""
	GLOBAL.set_mouse_for_kitchen_gameplay()

# Función para volver al FPS
func volver_a_fps():
	"""Volver a la escena FPS CON SISTEMA DE COSTOS"""
	print("🔙 Volviendo a escena FPS...")
	
	# 1. VERIFICAR COSTOS DE BUCLE
	if not GLOBAL.pay_bucle_exit_cost("cocina"):
		mostrar_mensaje_error("❌ Dinero insuficiente para salir de Cocina")
		return
	
	if not GLOBAL.pay_bucle_entry_cost("fps"):
		mostrar_mensaje_error("❌ Dinero insuficiente para entrar a FPS")
		return
	
	print("🎫 Costos de bucle pagados exitosamente")
	
	# 2. GUARDADO AUTOMÁTICO DEL BUCLE COCINA
	var datos_cocina = obtener_datos_cocina()
	GLOBAL.set_datos_cocina(datos_cocina)
	GLOBAL.save_current_bucle_state()
	
	# 3. Configurar mouse para FPS
	GLOBAL.set_mouse_for_gameplay()
	
	# 4. Cargar escena FPS
	var escena_fps = "res://Resource/scenes/FPS/Maps/nivel_nieve.tscn"
	if ResourceLoader.exists(escena_fps):
		get_tree().change_scene_to_file(escena_fps)
	else:
		print("❌ No se encuentra la escena FPS: ", escena_fps)

# Función para debug de ingredientes globales
func debug_ingredientes_globales():
	print("=== 🌍 INGREDIENTES GLOBALES ===")
	print("Ingredientes recolectados: ", GLOBAL.get_ingredientes_recolectados())
	print("Total ingredientes: ", GLOBAL.contar_ingredientes())
	print("================================")

# Función para ir al nivel de entrega cuando termine el día
func ir_a_nivel_entrega():
	"""Ir al nivel de entrega de pedidos cuando termine el día de cocina"""
	print("🚚 Terminó el día - Yendo a nivel de entrega...")
	
	# Guardar datos de cocina
	var datos_cocina = obtener_datos_cocina()
	GLOBAL.set_datos_cocina(datos_cocina)
	
	print("💾 Datos de cocina guardados para nivel de entrega:")
	print("   - Ganancias: $", datos_cocina.get("ganancias_totales", 0))
	print("   - Platillos completados: ", datos_cocina.get("platillos_completados", []).size())
	print("   - Recetas completadas: ", datos_cocina.get("recetas_completadas", 0))
	
	# Configurar mouse para gameplay 2D
	GLOBAL.set_mouse_for_kitchen_gameplay()  # O el modo que uses para el nivel 2D
	
	# Cargar escena de nivel de entrega
	var escena_entrega = "res://Resource/scenes/level.tscn"
	if ResourceLoader.exists(escena_entrega):
		print("🎯 Cargando nivel de entrega: ", escena_entrega)
		var escena = load(escena_entrega)
		get_tree().change_scene_to_packed(escena)
	else:
		print("❌ No se encuentra la escena de nivel: ", escena_entrega)
		# Fallback: mostrar mensaje de error
		mostrar_mensaje_error("Error: No se encuentra el nivel de entrega")

func mostrar_mensaje_error(mensaje: String):
	"""Mostrar mensaje de error temporal"""
	var error_label = Label.new()
	error_label.text = mensaje
	error_label.add_theme_font_size_override("font_size", 20)
	error_label.add_theme_color_override("font_color", Color.RED)
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var viewport_size = get_viewport().get_visible_rect().size
	error_label.position = Vector2(viewport_size.x / 2 - 200, viewport_size.y / 2)
	error_label.size = Vector2(400, 50)
	
	add_child(error_label)
	
	# Auto-eliminar después de 3 segundos
	await get_tree().create_timer(3.0).timeout
	error_label.queue_free()

func complete_level(earnings: int):
	"""Completar nivel de cocina y sumar al dinero global"""
	GLOBAL.add_money_global(earnings, "cocina_nivel")
	print("🍳 Cocina - Ganancias añadidas al dinero global: +$" + str(earnings))

func get_current_earnings() -> int:
	"""Obtener ganancias actuales para mostrar en UI"""
	return GLOBAL.get_global_money()

func cargar_estado_desde_guardado(estado_data: Dictionary):
	"""Carga el estado guardado del nivel de cocina"""
	print("🔄 Cargando estado guardado de cocina...")
	
	if estado_data.has("ganancias_totales"):
		# Restaurar ganancias en el sistema de tiempo si existe
		if sistema_tiempo and "ganancias_totales" in sistema_tiempo:
			sistema_tiempo.ganancias_totales = estado_data["ganancias_totales"]
	
	if estado_data.has("platillos_completados"):
		platillos_completados = estado_data["platillos_completados"].duplicate()
		print("🍳 Platillos completados restaurados: ", platillos_completados.size())
	
	if estado_data.has("recetas_completadas"):
		print("📋 Recetas completadas: ", estado_data["recetas_completadas"])
	
	# Actualizar UI si es necesario
	actualizar_ui_desde_guardado()

func actualizar_ui_desde_guardado():
	"""Actualiza la UI después de cargar un estado guardado"""
	# Actualizar label de ganancias si existe
	var label_ganancias = get_node_or_null("PanelTiempo/LabelGanancias")
	if label_ganancias and sistema_tiempo and "ganancias_totales" in sistema_tiempo:
		label_ganancias.text = "Ganancias: $" + str(sistema_tiempo.ganancias_totales)
	
	print("🎨 UI de cocina actualizada desde guardado")
