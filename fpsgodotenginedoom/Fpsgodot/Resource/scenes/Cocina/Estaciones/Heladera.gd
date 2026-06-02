extends Area2D
class_name Heladera

# CAMBIO: Usar diccionario para stock en lugar de array
@export var ingredientes_base: Dictionary = {}  # {"Cebolla": 2, "Jitomate": 1}

var stock_ingredientes: Dictionary = {}  # {"Cebolla": 15} significa 15 en el stack
var jugador_cercano: Node = null
var menu_activo: bool = false

# Referencia al nivel para notificar cambios de mouse
var nivel_autonomo: Nivel1Autonomo

func _ready():
	add_to_group("heladera")
	print("🧊 Heladera inicializada en posición: ", global_position)
	
	# Obtener referencia al nivel autonomo
	nivel_autonomo = get_tree().get_first_node_in_group("nivel_autonomo")
	if not nivel_autonomo:
		print("⚠️ No se encontró Nivel1Autonomo en grupo")
	
	# Cargar ingredientes recolectados del FPS
	cargar_ingredientes_globales()
	
	# CONECTAR SEÑALES
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)

# MODIFICADA: Función para cargar ingredientes con sistema de stacks
func cargar_ingredientes_globales():
	# Limpiar stock actual
	stock_ingredientes.clear()
	
	# Cargar ingredientes base (si los hay)
	for ingrediente in ingredientes_base:
		stock_ingredientes[ingrediente] = ingredientes_base[ingrediente]
	
	# Cargar ingredientes del sistema de stacks de GLOBAL
	if GLOBAL and GLOBAL.has_method("get_stack_info"):
		print("🌍 Cargando ingredientes del sistema de stacks...")
		
		# Obtener todos los ingredientes disponibles
		var ingredientes_disponibles = GLOBAL.get_ingredientes_recolectados()
		
		for ingrediente in ingredientes_disponibles:
			var cantidad = GLOBAL.get_cantidad_ingrediente(ingrediente)
			
			if cantidad > 0:
				stock_ingredientes[ingrediente] = cantidad
				print("   📦 ", ingrediente, ": ", cantidad, "/64")
	
	print("🧊 Heladera final - Stock con stacks: ", stock_ingredientes)
	
	# Si no hay ingredientes, mostrar mensaje
	if stock_ingredientes.is_empty():
		print("⚠️ Heladera vacía - No hay ingredientes recolectados")

# MODIFICADA: Función para usar ingrediente con sistema de stacks
func usar_ingrediente(nombre_ingrediente: String) -> bool:
	if not tiene_ingrediente(nombre_ingrediente):
		return false
	
	# Usar el sistema de stacks de GLOBAL
	if GLOBAL and GLOBAL.has_method("usar_ingrediente"):
		var exito = GLOBAL.usar_ingrediente(nombre_ingrediente, 1)
		if exito:
			print("📦 Ingrediente usado del stack: ", nombre_ingrediente)
			# Actualizar stock local
			var cantidad_actual = GLOBAL.get_cantidad_ingrediente(nombre_ingrediente)
			if cantidad_actual > 0:
				stock_ingredientes[nombre_ingrediente] = cantidad_actual
			else:
				stock_ingredientes.erase(nombre_ingrediente)
			return true
		else:
			print("❌ No se pudo usar ingrediente del stack: ", nombre_ingrediente)
			return false
	
	# Fallback al sistema antiguo
	stock_ingredientes[nombre_ingrediente] -= 1
	if stock_ingredientes[nombre_ingrediente] <= 0:
		stock_ingredientes.erase(nombre_ingrediente)
	return true

# MODIFICADA: Función para verificar ingrediente
func tiene_ingrediente(nombre_ingrediente: String) -> bool:
	if GLOBAL and GLOBAL.has_method("tiene_ingrediente"):
		return GLOBAL.tiene_ingrediente(nombre_ingrediente, 1)
	else:
		return nombre_ingrediente in stock_ingredientes and stock_ingredientes[nombre_ingrediente] > 0

# MODIFICADA: Función interactuar para verificar stock
func interactuar():
	print("🎯 HELADERA - interactuar() llamado")
	print("   - Jugador cercano: ", jugador_cercano != null)
	print("   - Menu activo: ", menu_activo)
	print("   - Stock disponible: ", stock_ingredientes)
	
	if not jugador_cercano:
		print("❌ No hay jugador cercano")
		return
	
	if menu_activo:
		print("❌ Menú ya activo")
		return
	
	if stock_ingredientes.is_empty():
		print("❌ Heladera vacía - no hay ingredientes")
		mostrar_mensaje_heladera_vacia()
		return
	
	print("🧊 Abriendo heladera...")
	
	# Notificar al nivel que se abre la heladera
	if nivel_autonomo and nivel_autonomo.has_method("on_heladera_abierta"):
		nivel_autonomo.on_heladera_abierta()
	else:
		GLOBAL.set_mouse_for_kitchen_ui()
	
	mostrar_menu_ingredientes_con_stock()

# MODIFICADA: Función para mostrar menú con sistema de stacks
func mostrar_menu_ingredientes_con_stock():
	menu_activo = true
	print("📱 Creando menú con sistema de stacks...")
	
	# Actualizar stock primero
	cargar_ingredientes_globales()
	
	print("   - Stock a mostrar: ", stock_ingredientes)
	
	# Crear panel
	var panel = Panel.new()
	panel.name = "MenuHeladeraStock"
	panel.size = Vector2(450, 550)  # Más grande para mostrar stacks completos
	
	# Centrar en pantalla
	var viewport_size = get_viewport().get_visible_rect().size
	panel.position = Vector2(viewport_size.x / 2 - 225, viewport_size.y / 2 - 275)
	panel.z_index = 1000
	
	# Estilo del panel
	var estilo_panel = StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.1, 0.1, 0.3, 0.95)
	estilo_panel.border_width_bottom = 2
	estilo_panel.border_width_left = 2
	estilo_panel.border_width_right = 2
	estilo_panel.border_width_top = 2
	estilo_panel.border_color = Color.WHITE
	panel.add_theme_stylebox_override("panel", estilo_panel)
	
	# Añadir título mejorado
	var label = Label.new()
	label.text = "🧊 HELADERA\nSistema de Stacks (Máx: 64)"
	label.position = Vector2(20, 20)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.size = Vector2(410, 50)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	
	# Añadir botones con información de stacks
	var y_offset = 80
	for ingrediente in stock_ingredientes:
		var cantidad = stock_ingredientes[ingrediente]
		var porcentaje = float(cantidad) / 64.0
		var stack_info = GLOBAL.get_stack_info(ingrediente) if GLOBAL and GLOBAL.has_method("get_stack_info") else {}
		
		# Crear contenedor horizontal para cada ingrediente
		var contenedor = HBoxContainer.new()
		contenedor.position = Vector2(25, y_offset)
		contenedor.size = Vector2(400, 45)
		
		# Botón del ingrediente con información de stack
		var boton = Button.new()
		boton.text = "➕ " + ingrediente
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton.custom_minimum_size = Vector2(250, 40)
		
		# Estilo del botón basado en cuán lleno está el stack
		var estilo_boton = StyleBoxFlat.new()
		
		# Color del fondo según el porcentaje del stack
		if porcentaje >= 0.9:  # 90% o más
			estilo_boton.bg_color = Color(0.8, 0.2, 0.2, 0.9)  # Rojo cuando está casi lleno
		elif porcentaje >= 0.7:  # 70% o más
			estilo_boton.bg_color = Color(0.8, 0.6, 0.2, 0.8)  # Naranja
		elif porcentaje >= 0.4:  # 40% o más
			estilo_boton.bg_color = Color(0.3, 0.5, 0.8, 0.8)  # Azul medio
		else:  # Menos del 40%
			estilo_boton.bg_color = Color(0.2, 0.7, 0.3, 0.8)  # Verde cuando hay mucho espacio
		
		estilo_boton.border_color = Color.WHITE
		estilo_boton.border_width_bottom = 1
		estilo_boton.border_width_left = 1
		estilo_boton.border_width_right = 1
		estilo_boton.border_width_top = 1
		estilo_boton.corner_radius_top_left = 5
		estilo_boton.corner_radius_top_right = 5
		estilo_boton.corner_radius_bottom_left = 5
		estilo_boton.corner_radius_bottom_right = 5
		boton.add_theme_stylebox_override("normal", estilo_boton)
		
		# Efecto hover
		var estilo_hover = estilo_boton.duplicate()
		estilo_hover.border_color = Color.YELLOW
		estilo_hover.border_width_bottom = 2
		estilo_hover.border_width_left = 2
		estilo_hover.border_width_right = 2
		estilo_hover.border_width_top = 2
		boton.add_theme_stylebox_override("hover", estilo_hover)
		
		boton.pressed.connect(_on_ingrediente_seleccionado_stock.bind(ingrediente))
		contenedor.add_child(boton)
		
		# Contenedor para la información del stack
		var info_container = VBoxContainer.new()
		info_container.size = Vector2(120, 40)
		
		# Label de cantidad con color según el stack
		var label_cantidad = Label.new()
		label_cantidad.text = str(cantidad) + "/64"
		label_cantidad.add_theme_font_size_override("font_size", 14)
		
		if cantidad >= 64:
			label_cantidad.add_theme_color_override("font_color", Color.RED)
		elif cantidad >= 45:
			label_cantidad.add_theme_color_override("font_color", Color.YELLOW)
		else:
			label_cantidad.add_theme_color_override("font_color", Color.GREEN)
			
		label_cantidad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info_container.add_child(label_cantidad)
		
		# Barra de progreso visual (simplificada)
		var barra_progreso = ColorRect.new()
		barra_progreso.size = Vector2(120, 6)
		barra_progreso.position = Vector2(0, 25)
		
		# Color de la barra según el porcentaje
		if porcentaje >= 0.9:
			barra_progreso.color = Color.RED
		elif porcentaje >= 0.7:
			barra_progreso.color = Color.ORANGE
		elif porcentaje >= 0.4:
			barra_progreso.color = Color.BLUE
		else:
			barra_progreso.color = Color.GREEN
		
		# Ajustar el ancho de la barra según el porcentaje
		barra_progreso.size = Vector2(120 * porcentaje, 6)
		
		# Fondo de la barra
		var barra_fondo = ColorRect.new()
		barra_fondo.size = Vector2(120, 6)
		barra_fondo.position = Vector2(0, 25)
		barra_fondo.color = Color(0.3, 0.3, 0.3, 0.7)
		
		info_container.add_child(barra_fondo)
		info_container.add_child(barra_progreso)
		contenedor.add_child(info_container)
		
		panel.add_child(contenedor)
		y_offset += 50
	
	# Si no hay ingredientes, mostrar mensaje
	if stock_ingredientes.is_empty():
		var mensaje_vacio = Label.new()
		mensaje_vacio.text = "No hay ingredientes\nRecolecta en la misión"
		mensaje_vacio.position = Vector2(125, 200)
		mensaje_vacio.add_theme_font_size_override("font_size", 18)
		mensaje_vacio.add_theme_color_override("font_color", Color.YELLOW)
		mensaje_vacio.size = Vector2(200, 100)
		mensaje_vacio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel.add_child(mensaje_vacio)
	
	# Botón cerrar
	var boton_cerrar = Button.new()
	boton_cerrar.text = "❌ CERRAR"
	boton_cerrar.position = Vector2(175, 480)
	boton_cerrar.size = Vector2(100, 30)
	
	# Estilo botón cerrar
	var estilo_cerrar = StyleBoxFlat.new()
	estilo_cerrar.bg_color = Color(0.5, 0.1, 0.1)
	estilo_cerrar.border_color = Color.WHITE
	estilo_cerrar.border_width_bottom = 1
	estilo_cerrar.border_width_left = 1
	estilo_cerrar.border_width_right = 1
	estilo_cerrar.border_width_top = 1
	estilo_cerrar.corner_radius_top_left = 5
	estilo_cerrar.corner_radius_top_right = 5
	estilo_cerrar.corner_radius_bottom_left = 5
	estilo_cerrar.corner_radius_bottom_right = 5
	boton_cerrar.add_theme_stylebox_override("normal", estilo_cerrar)
	
	boton_cerrar.pressed.connect(_on_cerrar_menu_stock.bind(panel))
	panel.add_child(boton_cerrar)
	
	# Añadir a la escena raíz
	get_tree().root.add_child(panel)
	
	print("✅ Menú con sistema de stacks creado y añadido a escena raíz")
	print("   - Ingredientes mostrados: ", stock_ingredientes.size())
	
	# Pausar jugador
	get_tree().call_group("player", "set_movimiento_activo", false)

# MODIFICADA: Función para seleccionar ingrediente con sistema de stacks
func _on_ingrediente_seleccionado_stock(nombre_ingrediente: String):
	print("✅ Ingrediente seleccionado: ", nombre_ingrediente)
	
	# Verificar que todavía hay stock
	if not tiene_ingrediente(nombre_ingrediente):
		mostrar_mensaje_sin_stock(nombre_ingrediente)
		return
	
	# Usar ingrediente del sistema de stacks
	if usar_ingrediente(nombre_ingrediente):
		crear_ingrediente_simple(nombre_ingrediente)
		cerrar_menu_stock()
	else:
		mostrar_mensaje_sin_stock(nombre_ingrediente)

# NUEVA: Función para mostrar información de stacks
func mostrar_info_stacks():
	print("=== 📊 INFORMACIÓN DE STACKS ===")
	if GLOBAL and GLOBAL.has_method("debug_stacks_ingredientes"):
		GLOBAL.debug_stacks_ingredientes()
	else:
		print("❌ Sistema de stacks no disponible")
	print("================================")

# El resto de funciones se mantienen igual...
# ... (solo asegúrate de que todas las funciones existentes estén presentes)

func _on_cerrar_menu_stock(panel: Control):
	print("🔒 Cerrando menú desde botón")
	cerrar_menu_stock()

func cerrar_menu_stock():
	menu_activo = false
	
	# Buscar y eliminar el menú
	var menu = get_tree().root.get_node_or_null("MenuHeladeraStock")
	if menu:
		menu.queue_free()
		print("🗑️ Menú eliminado")
	else:
		print("⚠️ No se encontró el menú para eliminar")
	
	# Reactivar movimiento
	get_tree().call_group("player", "set_movimiento_activo", true)
	
	# Notificar al nivel que se cierra la heladera
	if nivel_autonomo and nivel_autonomo.has_method("on_heladera_cerrada"):
		nivel_autonomo.on_heladera_cerrada()
	else:
		GLOBAL.set_mouse_for_kitchen_gameplay()
	
	print("✅ Heladera cerrada - Jugador reactivado")

func mostrar_mensaje_sin_stock(nombre_ingrediente: String):
	var mensaje = Label.new()
	mensaje.text = "❌ No hay stock de " + nombre_ingrediente
	mensaje.add_theme_font_size_override("font_size", 14)
	mensaje.add_theme_color_override("font_color", Color.RED)
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var offset_pos = Vector2(-80, -40)
	mensaje.position = global_position + offset_pos
	mensaje.size = Vector2(160, 30)
	
	get_parent().add_child(mensaje)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(mensaje, "position:y", mensaje.position.y - 20, 1.5)
	tween.tween_property(mensaje, "modulate:a", 0.0, 1.5)
	tween.tween_callback(mensaje.queue_free).set_delay(1.5)

# MODIFICADA: Función para obtener cantidad de ingredientes
func get_cantidad_ingredientes() -> int:
	var total = 0
	for ingrediente in stock_ingredientes:
		total += stock_ingredientes[ingrediente]
	return total

# MODIFICADA: Función para actualizar la heladera
func actualizar_ingredientes():
	print("🔄 Actualizando stock de la heladera...")
	cargar_ingredientes_globales()

# MODIFICADA: Función para debug
func debug_heladera():
	print("=== 🧊 DEBUG HELADERA ===")
	print("Posición: ", global_position)
	print("Jugador cercano: ", jugador_cercano != null)
	print("Menu activo: ", menu_activo)
	print("Stock disponible: ", stock_ingredientes)
	print("Nivel autonomo: ", nivel_autonomo != null)
	mostrar_info_stacks()
	print("==========================")

# NUEVAS FUNCIONES: Detectar Area2D del jugador
func _on_area_entered(area):
	if area.is_in_group("player") or (area.get_parent() and area.get_parent().is_in_group("player")):
		print("👤 Jugador (Area2D) cerca de heladera")
		jugador_cercano = area.get_parent()  # El padre del Area2D es el jugador

func _on_area_exited(area):
	if area.is_in_group("player") or (area.get_parent() and area.get_parent().is_in_group("player")):
		print("👤 Jugador (Area2D) se alejó de heladera")
		jugador_cercano = null

# Funciones existentes modificadas
func _on_body_entered(body):
	if body.is_in_group("player"):
		print("👤 Jugador (Body) cerca de heladera")
		jugador_cercano = body

func _on_body_exited(body):
	if body.is_in_group("player"):
		print("👤 Jugador (Body) se alejó de heladera")
		jugador_cercano = null

func mostrar_mensaje_heladera_vacia():
	# Mostrar mensaje temporal
	var mensaje = Label.new()
	mensaje.text = "❌ Heladera vacía\nRecolecta ingredientes en la misión"
	mensaje.add_theme_font_size_override("font_size", 16)
	mensaje.add_theme_color_override("font_color", Color.YELLOW)
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Posicionar arriba de la heladera
	var offset_pos = Vector2(-80, -60)
	mensaje.position = global_position + offset_pos
	mensaje.size = Vector2(160, 40)
	
	get_parent().add_child(mensaje)
	
	# Animación flotante hacia arriba y desvanecimiento
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(mensaje, "position:y", mensaje.position.y - 30, 2.0)
	tween.tween_property(mensaje, "modulate:a", 0.0, 2.0)
	tween.tween_callback(mensaje.queue_free).set_delay(2.0)

func crear_ingrediente_simple(nombre_ingrediente: String):
	print("🎯 Creando ingrediente: ", nombre_ingrediente)
	
	# Buscar la escena del ingrediente
	var ingrediente_scene_path = "res://Resource/scenes/Cocina/Objetos/ingrediente.tscn"
	
	if ResourceLoader.exists(ingrediente_scene_path):
		print("📦 Cargando ingrediente desde escena...")
		var ingrediente_scene = load(ingrediente_scene_path)
		var nuevo_ingrediente = ingrediente_scene.instantiate()
		
		# Configurar propiedades básicas
		if nuevo_ingrediente.has_method("set_nombre"):
			nuevo_ingrediente.set_nombre(nombre_ingrediente)
		else:
			nuevo_ingrediente.nombre = nombre_ingrediente
		
		if nuevo_ingrediente.has_method("set_estado"):
			nuevo_ingrediente.set_estado("crudo")
		else:
			nuevo_ingrediente.estado = "crudo"
		
		# Posicionar frente a la heladera
		nuevo_ingrediente.global_position = global_position + Vector2(60, 0)
		
		# Añadir a la escena
		get_parent().add_child(nuevo_ingrediente)
		
		print("✅ Ingrediente creado: ", nombre_ingrediente)
		
		# Mostrar mensaje de éxito
		mostrar_mensaje_exito(nombre_ingrediente)
		
	else:
		print("❌ No se encuentra la escena del ingrediente, creando fallback...")
		crear_ingrediente_fallback(nombre_ingrediente)

func mostrar_mensaje_exito(nombre_ingrediente: String):
	# Mostrar mensaje temporal de éxito
	var mensaje = Label.new()
	mensaje.text = "✅ " + nombre_ingrediente + " obtenido"
	mensaje.add_theme_font_size_override("font_size", 14)
	mensaje.add_theme_color_override("font_color", Color.GREEN)
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Posicionar arriba de la heladera
	var offset_pos = Vector2(-60, -40)
	mensaje.position = global_position + offset_pos
	mensaje.size = Vector2(120, 30)
	
	get_parent().add_child(mensaje)
	
	# Animación flotante hacia arriba y desvanecimiento
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(mensaje, "position:y", mensaje.position.y - 20, 1.5)
	tween.tween_property(mensaje, "modulate:a", 0.0, 1.5)
	tween.tween_callback(mensaje.queue_free).set_delay(1.5)

func crear_ingrediente_fallback(nombre_ingrediente: String):
	# Crear ingrediente básico como fallback
	var nuevo_ingrediente = Area2D.new()
	nuevo_ingrediente.name = nombre_ingrediente
	
	# Sprite básico
	var sprite = Sprite2D.new()
	sprite.texture = load("res://icon.svg")  # Usar icono por defecto
	sprite.modulate = Color.YELLOW
	sprite.scale = Vector2(0.5, 0.5)
	nuevo_ingrediente.add_child(sprite)
	
	# CollisionShape
	var collision = CollisionShape2D.new()
	collision.shape = RectangleShape2D.new()
	collision.shape.size = Vector2(32, 32)
	nuevo_ingrediente.add_child(collision)
	
	# Añadir al grupo de ingredientes
	nuevo_ingrediente.add_to_group("ingrediente")
	
	# Propiedades básicas
	nuevo_ingrediente.set("nombre", nombre_ingrediente)
	nuevo_ingrediente.set("estado", "crudo")
	
	# Posicionar
	nuevo_ingrediente.global_position = global_position + Vector2(60, 0)
	
	# Añadir a la escena
	get_parent().add_child(nuevo_ingrediente)
	
	print("🔄 Ingrediente fallback creado: ", nombre_ingrediente)

# Función para forzar el cierre del menú (útil para ESC)
func force_close_menu():
	if menu_activo:
		print("🔒 Forzando cierre del menú de heladera")
		cerrar_menu_stock()

# Señal para notificar cuando se toma un ingrediente
signal ingrediente_tomado(nombre_ingrediente: String)

func _input(event):
	# Debug con tecla específica
	if event.is_action_pressed("debug_heladera"):
		debug_heladera()
	
	# Cerrar con ESC si el menú está abierto
	if event.is_action_pressed("ui_cancel") and menu_activo:
		print("🎮 ESC presionado - Cerrando heladera")
		force_close_menu()
		get_viewport().set_input_as_handled()
