extends PopupPanel
class_name TextureBrowser

signal texture_chosen(texture_path, texture_type)

var current_texture_type: String = ""
var is_for_sector: bool = true
var textures_list: Array = []
var flats_list: Array = []

@onready var texture_grid = $ScrollContainer/GridContainer
@onready var search_box = $VBoxContainer/SearchBox

func show_browser(for_sector: bool, texture_type: String):
	is_for_sector = for_sector
	current_texture_type = texture_type
	
	if for_sector:
		load_flats()
	else:
		load_textures()
	
	populate_grid()
	popup_centered()

func load_textures():
	# Cargar texturas desde directorio
	textures_list.clear()
	var dir = "res://textures/walls/"
	if DirAccess.dir_exists_absolute(dir):
		var files = DirAccess.get_files_at(dir)
		for file in files:
			if file.get_extension() in ["png", "jpg", "jpeg", "bmp"]:
				textures_list.append(dir + file)

func load_flats():
	# Cargar flats desde directorio
	flats_list.clear()
	var dir = "res://textures/flats/"
	if DirAccess.dir_exists_absolute(dir):
		var files = DirAccess.get_files_at(dir)
		for file in files:
			if file.get_extension() in ["png", "jpg", "jpeg", "bmp"]:
				flats_list.append(dir + file)

func populate_grid():
	# Limpiar grid
	for child in texture_grid.get_children():
		child.queue_free()
	
	var list_to_use = flats_list if is_for_sector else textures_list
	
	for texture_path in list_to_use:
		var button = TextureRect.new()
		button.texture = load(texture_path)
		button.custom_minimum_size = Vector2(64, 64)
		button.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		button.stretch_mode = TextureRect.STRETCH_SCALE
		
		var container = Button.new()
		container.add_child(button)
		container.pressed.connect(
			_on_texture_selected.bind(texture_path)
		)
		
		texture_grid.add_child(container)

func _on_texture_selected(texture_path: String):
	texture_chosen.emit(texture_path, current_texture_type)
	hide()
