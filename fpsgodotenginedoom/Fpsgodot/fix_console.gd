# fix_console.gd - Adjunta a un nodo temporal en tu escena
extends Node

func _ready():
	print("🔧 FIX CONSOLA - Iniciando...")
	
	# Esperar 2 segundos
	await get_tree().create_timer(2.0).timeout
	
	# 1. Eliminar todas las consolas duplicadas
	var all_consoles = get_tree().get_nodes_in_group("DebugConsole")
	print("📊 Consolas encontradas: ", all_consoles.size())
	
	# Mantener solo la primera
	if all_consoles.size() > 1:
		print("🗑️ Eliminando ", all_consoles.size() - 1, " duplicados...")
		for i in range(1, all_consoles.size()):
			all_consoles[i].queue_free()
	
	# 2. Asegurar que haya una consola
	if all_consoles.size() == 0:
		print("➕ Creando nueva consola...")
		var console_scene = load("res://addons/player_inspector/debug_console.tscn")
		if console_scene:
			var console = console_scene.instantiate()
			console.name = "DebugConsole"
			get_tree().root.add_child(console)
			print("✅ Nueva consola creada")
	
	# 3. Hacerla visible
	var console = get_tree().root.get_node_or_null("DebugConsole")
	if console:
		console.visible = true
		print("👀 Consola visible: ", console.visible)
		
		# Mover a posición visible
		if console is CanvasLayer:
			console.layer = 100  # Capa alta
			print("🎯 Capa establecida: 100")
	
	print("✅ Fix completado - Presiona F1 para probar")
