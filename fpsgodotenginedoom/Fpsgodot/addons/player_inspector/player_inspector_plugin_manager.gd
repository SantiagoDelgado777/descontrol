# res://addons/player_inspector/player_inspector_plugin_manager.gd
@tool
extends EditorPlugin

var inspector_plugin = null
var dock_panel = null
var dock_button: Button = null

func _enter_tree():
	print("🎮 Player Inspector Plugin Manager activado")
	
	# Cargar el plugin del inspector directamente
	var inspector_script = load("res://addons/player_inspector/player_inspector_plugin.gd")
	if inspector_script:
		inspector_plugin = inspector_script.new()
		add_inspector_plugin(inspector_plugin)
		print("✅ Player Inspector Plugin cargado")
	
	# Cargar el panel dock
	var dock_script = load("res://addons/player_inspector/player_dock_panel.gd")
	if dock_script:
		dock_panel = dock_script.new()
		dock_panel.name = "PlayerManager"
		
		# Agregar panel dock
		add_control_to_dock(DOCK_SLOT_RIGHT_BL, dock_panel)
		make_bottom_panel_item_visible(dock_panel)
		print("✅ Player Dock Panel cargado")
	
	# Crear botón en la barra de herramientas
	dock_button = Button.new()
	dock_button.text = "🎮 Player Manager"
	dock_button.tooltip_text = "Abrir gestor completo del jugador"
	dock_button.pressed.connect(_toggle_player_manager)
	add_control_to_container(CONTAINER_TOOLBAR, dock_button)
	
	# Conectar señales de selección
	var selection = get_editor_interface().get_selection()
	selection.selection_changed.connect(_on_selection_changed)

func _exit_tree():
	print("👋 Player Inspector Plugin Manager desactivado")
	
	# Remover plugin del inspector
	if inspector_plugin:
		remove_inspector_plugin(inspector_plugin)
		inspector_plugin = null
	
	# Remover panel dock
	if dock_panel:
		remove_control_from_docks(dock_panel)
		dock_panel.queue_free()
		dock_panel = null
	
	# Remover botón
	if dock_button:
		remove_control_from_container(CONTAINER_TOOLBAR, dock_button)
		dock_button.queue_free()
		dock_button = null

func _toggle_player_manager():
	# Alternar visibilidad del panel dock
	if dock_panel:
		make_bottom_panel_item_visible(dock_panel)

func _on_selection_changed():
	# Actualizar cuando cambia la selección
	if not dock_panel:
		return
	
	
	var selection = get_editor_interface().get_selection()
	var selected_nodes = selection.get_selected_nodes()
	
	if selected_nodes.size() > 0:
		var selected = selected_nodes[0]
		if selected.get_script():
			var script_path = selected.get_script().resource_path
			if script_path == "res://Resource/scenes/play.gd":
				# Configurar el panel dock con el player seleccionado
				if dock_panel.has_method("setup"):
					dock_panel.setup(selected)
					print("🎮 Player Manager configurado con jugador seleccionado")
				
				# Resaltar el botón si el player está seleccionado
				if dock_button:
					dock_button.add_theme_color_override("font_color", Color(0.2, 0.8, 0.2))
				return
	
	# Resetear color del botón
	if dock_button:
		dock_button.add_theme_color_override("font_color", Color(1, 1, 1))

func get_plugin_name():
	return "Player Inspector"
