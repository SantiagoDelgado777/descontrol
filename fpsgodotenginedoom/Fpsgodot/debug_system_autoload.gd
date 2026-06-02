extends Node
#class_name DebugConsoleSystem

# Singleton global para debugging
var debug_console = null
var console_loaded = false
var console_scene_path = "res://debug_console.tscn"

# Señal para notificar cuando la consola está lista
signal console_ready(console_node)

func _ready():
	if Engine.is_editor_hint():
		return
	
	print("🎮 [DEBUG SYSTEM] Inicializando sistema de debug...")
	
	# 🔥 IMPORTANTE: Solo cargar si no hay otra instancia
	if is_duplicate_singleton():
		print("⚠️ Ya existe una instancia de DebugSystem - eliminando duplicado")
		queue_free()
		return
	
	# 🔥 Configurar como singleton
	setup_as_singleton()
	
	# 🔥 Cargar consola diferida
	call_deferred("load_console")

func _input(event):
	# ELIMINA o COMENTA todo el manejo de F1 para la consola
	# La consola ahora maneja su propio input
	pass
	
	# Si necesitas detectar F1 para algo más, hazlo así:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		# En lugar de alternar la consola directamente, busca si existe
		var console = get_tree().get_first_node_in_group("DebugConsole")
		if console:
			print("🎮 F1 detectado por DebugSystem - Redirigiendo a consola...")
			# NO llames a toggle_console aquí - déjalo que la consola lo maneje
		else:
			print("⚠️ Consola no encontrada - F1 ignorado")
		return

func _load_debug_console():
	"""Carga la consola de debug UNA SOLA VEZ"""
	
	# Primero verificar si ya existe
	var existing_console = get_tree().get_first_node_in_group("DebugConsole")
	if existing_console:
		print("✅ Consola ya existe, usando la instancia actual")
		return existing_console
	
	# Intentar cargar la escena
	var console_scene = load("res://debug_console.tscn")
	if console_scene:
		var console_instance = console_scene.instantiate()
		get_tree().root.add_child(console_instance)
		print("✅ Consola cargada exitosamente")
		return console_instance
	else:
		print("❌ No se pudo cargar la consola")
		return null

func is_duplicate_singleton() -> bool:
	"""Verifica si ya existe una instancia de DebugSystem"""
	var tree = Engine.get_main_loop() as SceneTree
	if not tree:
		return false
	
	# Buscar todas las instancias de DebugSystem
	var all_nodes = tree.root.get_children()
	var debug_systems = []
	
	for node in all_nodes:
		if node.get_script() == get_script() and node != self:
			debug_systems.append(node)
	
	return debug_systems.size() > 0

func setup_as_singleton():
	"""Configura este nodo como singleton global"""
	name = "DebugSystem"
	add_to_group("DebugSystem")
	
	# 🔥 FORZAR que se mantenga entre escenas
	process_mode = Node.PROCESS_MODE_ALWAYS

func load_console():
	"""Carga la consola de forma segura"""
	print("🔄 Cargando consola de debug...")
	
	# Esperar un frame
	await get_tree().process_frame
	
	# 🔥 VERIFICAR si ya existe una consola
	var existing_console = find_existing_console()
	if existing_console:
		print("✅ Usando consola existente")
		debug_console = existing_console
		console_loaded = true
		console_ready.emit(debug_console)
		return
	
	# 🔥 CARGAR NUEVA CONSOLA
	var console_scene = load(console_scene_path)
	if console_scene:
		debug_console = console_scene.instantiate()
		debug_console.name = "DebugConsole"
		
		# 🔥 AGREGAR a la raíz, NO como hijo de este autoload
		get_tree().root.add_child(debug_console)
		get_tree().root.move_child(debug_console, -1)  # Mover al final (arriba de todo)
		
		console_loaded = true
		console_ready.emit(debug_console)
		
		print("✅ Consola creada en: ", debug_console.get_path())
	else:
		print("❌ No se pudo cargar la consola desde: ", console_scene_path)

func find_existing_console():
	"""Busca una consola ya existente en el árbol"""
	# Buscar por nombre exacto
	var console = get_tree().root.get_node_or_null("DebugConsole")
	if console:
		return console
	
	# Buscar en grupo
	var consoles = get_tree().get_nodes_in_group("DebugConsole")
	if consoles.size() > 0:
		return consoles[0]
	
	# Buscar por clase
	for node in get_tree().root.get_children():
		if node is CanvasLayer and node.has_method("toggle_console"):
			return node
	
	return null

# 🔥 MÉTODO SIMPLIFICADO para input
func _unhandled_input(event):
	"""Maneja inputs no procesados por otros nodos"""
	# Solo procesar F1 si no está siendo usado por otros nodos
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F1:
			print("🎮 F1 detectado por DebugSystem - Alternando consola")
			toggle_console()
			get_viewport().set_input_as_handled()

func toggle_console():
	"""Alterna la visibilidad de la consola"""
	if not console_loaded or not debug_console:
		print("⚠️ Consola no disponible - cargando...")
		load_console()
		return
	
	if debug_console.has_method("toggle_console"):
		debug_console.toggle_console()
	else:
		print("❌ Consola no tiene método toggle_console")

# 🔥 MÉTODOS PÚBLICOS PARA OTROS SCRIPTS
func execute_command(cmd: String, args: Array = []):
	"""Ejecuta un comando en la consola"""
	if not debug_console:
		return "Consola no disponible"
	
	var full_cmd = cmd
	if args.size() > 0:
		full_cmd += " " + " ".join(args)
	
	if debug_console.has_method("_execute_command"):
		debug_console._execute_command(full_cmd)
		return "Comando ejecutado: " + full_cmd
	
	return "No se pudo ejecutar comando"

func print_to_console(text: String):
	"""Imprime texto en la consola"""
	if debug_console and debug_console.has_method("_add_output"):
		debug_console._add_output(text)
	else:
		print("[CONSOLA] " + text)

func is_console_visible() -> bool:
	"""Verifica si la consola está visible"""
	if debug_console and debug_console.has_method("is_console_visible"):
		return debug_console.is_console_visible()
	return false

# 🔥 MÉTODO para obtener referencia desde cualquier lugar
static func get_debug_system():
	"""Obtiene la instancia del DebugSystem"""
	var tree = Engine.get_main_loop() as SceneTree
	if not tree:
		return null
	
	# Buscar por nombre
	var debug_system = tree.root.get_node_or_null("DebugSystem")
	if debug_system:
		return debug_system
	
	# Buscar por grupo
	var debug_systems = tree.root.get_nodes_in_group("DebugSystem")
	if debug_systems.size() > 0:
		return debug_systems[0]
	
	# Buscar por script
	for node in tree.root.get_children():
		if node.get_script() and node.get_script().resource_path == "res://debug_system_autoload.gd":
			return node
	
	return null
