# F1Handler.gd - Manejador único de F1
extends Node

var debug_console = null

func _ready():
	print("🎮 [F1 HANDLER] Inicializando...")
	
	# Precargar la consola automáticamente
	call_deferred("_preload_console")

func _preload_console():
	"""Precarga la consola en background"""
	print("🔄 Precargando consola...")
	
	# Buscar consola existente primero
	debug_console = get_tree().get_first_node_in_group("DebugConsole")
	
	if not debug_console:
		# Crear nueva consola
		var console_scene = load("res://debug_console.tscn")
		if console_scene:
			debug_console = console_scene.instantiate()
			debug_console.name = "DebugConsole"
			get_tree().root.add_child(debug_console)
			print("✅ Consola creada y lista")
		else:
			print("❌ No se pudo cargar la consola")

func _input(event):
	# Solo manejar F1 globalmente
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		print("🎮 F1 presionado - Alternando consola de chat")
		
		# Si no tenemos consola, intentar encontrarla
		if not debug_console or not is_instance_valid(debug_console):
			debug_console = get_tree().get_first_node_in_group("DebugConsole")
		
		# Si tenemos consola, alternarla
		if debug_console and debug_console.has_method("toggle_console"):
			debug_console.toggle_console()
			# IMPORTANTE: Marcar como manejado para que no interfiera con player
			get_viewport().set_input_as_handled()
		else:
			print("⚠️ Consola no disponible")
