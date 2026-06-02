extends Node

func save_map_dialog():
	var dialog = FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = ["*.wad ; WAD Files"]
	dialog.title = "Save WAD File"
	
	dialog.file_selected.connect(_on_save_file_selected)
	add_child(dialog)
	dialog.popup_centered()

func load_map_dialog():
	var dialog = FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = ["*.wad ; WAD Files"]
	dialog.title = "Load WAD File"
	
	dialog.file_selected.connect(_on_load_file_selected)
	add_child(dialog)
	dialog.popup_centered()

func _on_save_file_selected(path: String):
	# Lógica para guardar
	pass

func _on_load_file_selected(path: String):
	# Lógica para cargar
	pass
