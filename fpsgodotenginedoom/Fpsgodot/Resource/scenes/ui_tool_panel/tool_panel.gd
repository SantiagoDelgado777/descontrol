extends VBoxContainer

signal tool_selected(tool_name)
signal texture_selected(texture_type, texture_name)

func _ready():
	# Configurar botones de herramientas
	$Tools/LineTool.icon = load("res://addons/editor_mapping/icons/line.png")
	$Tools/CurveTool.icon = load("res://addons/editor_mapping/icons/curve.png")
	$Tools/RectangleTool.icon = load("res://addons/editor_mapping/icons/rectangle.png")
	$Tools/EllipseTool.icon = load("res://addons/editor_mapping/icons/ellipse.png")
	$Tools/GridTool.icon = load("res://addons/editor_mapping/icons/grid.png")
	$Tools/VertexTool.icon = load("res://addons/editor_mapping/icons/vertex.png")
	$Tools/SelectTool.icon = load("res://addons/editor_mapping/icons/select.png")
project.godot
func _on_tool_button_pressed(tool_name: String):
	tool_selected.emit(tool_name)

func _on_floor_texture_pressed():
	emit_signal("texture_selected", "sector_floor", "")

func _on_ceiling_texture_pressed():
	emit_signal("texture_selected", "sector_ceiling", "")

func _on_upper_texture_pressed():
	emit_signal("texture_selected", "sidedef_upper", "")

func _on_middle_texture_pressed():
	emit_signal("texture_selected", "sidedef_middle", "")

func _on_lower_texture_pressed():
	emit_signal("texture_selected", "sidedef_lower", "")
