@tool
extends EditorPlugin

func _enter_tree():
	print("✅ Player Manager Plugin activado")
	var btn = Button.new()
	btn.text = "🎮 Player Manager"
	btn.pressed.connect(func(): print("Plugin funcionando"))
	add_control_to_container(CONTAINER_TOOLBAR, btn)

func _exit_tree():
	print("👋 Player Manager Plugin desactivado")
