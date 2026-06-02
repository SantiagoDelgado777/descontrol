# Crea un nuevo script llamado F1Handler.gd y añádelo a la escena principal
extends Node

var debug_console = null

func _ready():
	print("🎮 [F1 HANDLER] Inicializando...")
	
	# Esperar a que la consola se cargue
	await get_tree().process_frame
	
	# Buscar consola
	debug_console = get_tree().get_first_node_in_group("DebugConsole")
	
	if debug_console:
		print("✅ Consola encontrada para manejo de F1")
	else:
		print("⚠️ Consola no encontrada")

func _input(event):
	# Solo manejar F1 para abrir/cerrar consola
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		print("🎮 F1 presionado - Buscando consola...")
		
		# Si no tenemos referencia, buscar de nuevo
		if not debug_console or not is_instance_valid(debug_console):
			debug_console = get_tree().get_first_node_in_group("DebugConsole")
		
		# Si encontramos la consola, alternarla
		if debug_console and debug_console.has_method("toggle_console"):
			print("✅ Alternando consola desde F1 handler")
			debug_console.toggle_console()
			get_viewport().set_input_as_handled()
		else:
			print("❌ Consola no disponible")
