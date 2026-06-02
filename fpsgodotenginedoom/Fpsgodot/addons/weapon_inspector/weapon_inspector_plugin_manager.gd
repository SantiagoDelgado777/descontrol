# res://addons/weapon_inspector/weapon_inspector_plugin_manager.gd
@tool
extends EditorPlugin

var inspector_plugin = null
var dock_panel = null

func _enter_tree():
	print("🔫 Weapon Inspector Plugin activado")
	
	# Cargar el plugin del inspector
	var inspector_script_path = "res://addons/weapon_inspector/weapon_inspector_plugin.gd"
	if ResourceLoader.exists(inspector_script_path):
		var script = load(inspector_script_path)
		if script:
			inspector_plugin = script.new()
			add_inspector_plugin(inspector_plugin)
			print("✅ Plugin de inspector de armas cargado")
	
	# Intentar cargar el panel dock si existe
	var dock_script_path = "res://addons/weapon_inspector/weapon_dock_panel.gd"
	if ResourceLoader.exists(dock_script_path):
		var dock_script = load(dock_script_path)
		if dock_script:
			dock_panel = dock_script.new()
			dock_panel.name = "WeaponEditor"
			add_control_to_dock(DOCK_SLOT_RIGHT_BL, dock_panel)
			print("✅ Panel dock de armas cargado")
	
	# Conectar señales de selección
	var selection = get_editor_interface().get_selection()
	selection.selection_changed.connect(_on_selection_changed)

func _exit_tree():
	print("👋 Weapon Inspector Plugin desactivado")
	
	# Remover plugin del inspector
	if inspector_plugin:
		remove_inspector_plugin(inspector_plugin)
		inspector_plugin = null
	
	# Remover panel dock
	if dock_panel:
		remove_control_from_docks(dock_panel)
		dock_panel.queue_free()
		dock_panel = null

func _on_selection_changed():
	# Actualizar cuando cambia la selección
	var selection = get_editor_interface().get_selection()
	var selected_nodes = selection.get_selected_nodes()
	
	if selected_nodes.size() > 0:
		var selected = selected_nodes[0]
		if selected.get_script():
			var script_path = selected.get_script().resource_path
			if script_path == "res://Resource/scenes/play.gd":
				# Configurar el panel dock si existe
				if dock_panel and dock_panel.has_method("setup"):
					dock_panel.setup(selected)
					print("🔧 Weapon Editor configurado con player seleccionado")

func get_plugin_name():
	return "Weapon Inspector"
