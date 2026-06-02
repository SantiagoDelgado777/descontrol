# test_console_fix.gd - Adjunta a cualquier nodo
extends Node

func _ready():
	print("🧪 TEST CONSOLE FIX")
	print("Presiona F1 para abrir/cerrar consola")
	print("Presiona Shift+Esc para desbloquear emergencia")

func _input(event):
	# DEBUG: Mostrar estado
	if event is InputEventKey and event.pressed and event.keycode == KEY_F2:
		print("=== 📊 DEBUG STATUS ===")
		print("Juego pausado:", get_tree().paused)
		print("Mouse mode:", Input.get_mouse_mode())
		
		var console = get_tree().root.get_node_or_null("DebugConsole")
		if console:
			print("Consola encontrada:", console.name)
			print("Consola visible:", console.visible)
			print("Tiene toggle_console:", console.has_method("toggle_console"))
		else:
			print("❌ Consola no encontrada")
		
		print("=====================")
