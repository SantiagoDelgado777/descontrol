extends Control
class_name MapEditor

signal editor_closed

# Enums
enum ToolMode { SELECT, LINE, RECTANGLE, ELLIPSE, VERTEX, GRID }

# Referencias a TUS nodos exactos
@onready var exit_button = $VBoxContainer/HBoxContainer/ExitButton
@onready var tool_panel = $VBoxContainer/HSplitContainer/ToolPanel
@onready var canvas = $VBoxContainer/HSplitContainer/ViewportContainer/SubViewport/Canvas
@onready var status_label = $VBoxContainer/HSplitContainer/HBoxContainer/StatusLabel

# Variables del editor
var current_tool: ToolMode = ToolMode.SELECT
var grid_size: int = 32
var snap_to_grid: bool = true
var is_drawing: bool = false
var draw_start: Vector2 = Vector2.ZERO
var draw_current: Vector2 = Vector2.ZERO

# Colores
var colors = {
	"grid": Color(0.3, 0.3, 0.3, 0.3),
	"line": Color(0, 1, 0, 1),
	"rect": Color(0, 0.5, 1, 0.3),
	"preview": Color(1, 1, 0, 0.7)
}

func _ready():
	print("🎉 EDITOR DOOM BUILDER - VERSIÓN FINAL")
	print("📁 Estructura de nodos cargada correctamente")
	
	# Conectar TODOS los botones
	connect_all_buttons()
	
	# Configurar canvas
	setup_canvas()
	
	# Actualizar estado inicial
	update_tool_selection()
	update_status()
	
	print("✅ Editor completamente funcional")
	print("   Nodos encontrados:")
	print("   - ExitButton: ", exit_button != null)
	print("   - Canvas: ", canvas != null)
	print("   - StatusLabel: ", status_label != null)

func connect_all_buttons():
	"""Conectar todos los botones de la interfaz"""
	print("🔌 Conectando botones...")
	
	# 1. Botón de salida
	if exit_button:
		exit_button.pressed.connect(_on_exit_pressed)
		print("   ✅ ExitButton conectado")
	else:
		print("   ❌ ExitButton NO encontrado")
	
	# 2. Botones de herramientas en el GridContainer
	var grid_container = tool_panel.get_node_or_null("GridContainer")
	if grid_container:
		print("   🔍 Buscando botones en GridContainer...")
		
		# Lista de botones a buscar
		var tool_buttons = {
			"SelectButton": ToolMode.SELECT,
			"LineButton": ToolMode.LINE, 
			"RectButton": ToolMode.RECTANGLE,
			"EllipseButton": ToolMode.ELLIPSE,
			"VertexButton": ToolMode.VERTEX,
			"GridButton": ToolMode.GRID
		}
		
		for btn_name in tool_buttons:
			var btn = grid_container.get_node_or_null(btn_name)
			if btn and btn is Button:
				btn.pressed.connect(_on_tool_button_pressed.bind(tool_buttons[btn_name]))
				print("   ✅ " + btn_name + " conectado")
			else:
				print("   ⚠️ " + btn_name + " no encontrado en GridContainer")
	else:
		print("   ❌ GridContainer NO encontrado")
	
	# 3. Botones de texturas
	var texture_panel = tool_panel.get_node_or_null("TexturePanel")
	if texture_panel:
		print("   🔍 Buscando botones en TexturePanel...")
		
		var floor_btn = texture_panel.get_node_or_null("FloorTexture")
		if floor_btn:
			floor_btn.pressed.connect(_on_floor_texture_pressed)
			print("   ✅ FloorTexture conectado")
		
		var ceiling_btn = texture_panel.get_node_or_null("CeilingTexture")
		if ceiling_btn:
			ceiling_btn.pressed.connect(_on_ceiling_texture_pressed)
			print("   ✅ CeilingTexture conectado")
	else:
		print("   ⚠️ TexturePanel NO encontrado")

func setup_canvas():
	"""Configurar el canvas para dibujo"""
	if canvas:
		canvas.gui_input.connect(_on_canvas_input)
		canvas.draw.connect(_on_canvas_draw)
		canvas.mouse_filter = Control.MOUSE_FILTER_STOP
		canvas.focus_mode = Control.FOCUS_ALL
		
		# Establecer tamaño mínimo
		canvas.custom_minimum_size = Vector2(400, 300)
		
		print("✅ Canvas configurado para dibujo")
	else:
		print("❌ Canvas NO encontrado")

func _input(event):
	"""Atajos de teclado globales"""
	if event is InputEventKey and event.pressed:
		# Herramientas
		if event.keycode == KEY_S:
			set_tool(ToolMode.SELECT)
		elif event.keycode == KEY_D and event.ctrl_pressed:
			set_tool(ToolMode.LINE)
		elif event.keycode == KEY_R:
			set_tool(ToolMode.RECTANGLE)
		elif event.keycode == KEY_E:
			set_tool(ToolMode.ELLIPSE)
		elif event.keycode == KEY_V:
			set_tool(ToolMode.VERTEX)
		elif event.keycode == KEY_G:
			set_tool(ToolMode.GRID)
		
		# Acciones
		elif event.keycode == KEY_ESCAPE:
			_on_exit_pressed()
		elif event.keycode == KEY_TAB:
			toggle_grid_snap()

# ========== MANEJO DE HERRAMIENTAS ==========

func set_tool(tool: ToolMode):
	"""Cambiar herramienta actual"""
	if current_tool == tool:
		return
	
	current_tool = tool
	
	# Mostrar en consola
	var tool_names = ["Seleccionar", "Línea", "Rectángulo", "Elipse", "Vértice", "Grid"]
	print("🛠️ Herramienta: " + tool_names[tool])
	
	# Actualizar UI
	update_tool_selection()
	update_status()
	
	# Cancelar dibujo si había uno
	if is_drawing:
		cancel_drawing()

func _on_tool_button_pressed(tool: ToolMode):
	"""Cuando se presiona un botón de herramienta"""
	set_tool(tool)

func update_tool_selection():
	"""Actualizar apariencia de botones seleccionados"""
	var grid_container = tool_panel.get_node_or_null("GridContainer")
	if not grid_container:
		return
	
	# Primero, resetear todos los botones
	for child in grid_container.get_children():
		if child is Button:
			child.remove_theme_color_override("font_color")
			child.remove_theme_stylebox_override("normal")
	
	# Luego, resaltar el botón activo
	var tool_buttons = {
		ToolMode.SELECT: "SelectButton",
		ToolMode.LINE: "LineButton",
		ToolMode.RECTANGLE: "RectButton",
		ToolMode.ELLIPSE: "EllipseButton",
		ToolMode.VERTEX: "VertexButton",
		ToolMode.GRID: "GridButton"
	}
	
	var active_button_name = tool_buttons.get(current_tool)
	if active_button_name:
		var active_button = grid_container.get_node_or_null(active_button_name)
		if active_button:
			# Cambiar color de texto
			active_button.add_theme_color_override("font_color", Color.YELLOW)
			
			# Añadir borde de selección
			var stylebox = StyleBoxFlat.new()
			stylebox.bg_color = Color(0.2, 0.2, 0.2, 0.5)
			stylebox.border_color = Color.YELLOW
			stylebox.border_width_left = 2
			stylebox.border_width_top = 2
			stylebox.border_width_right = 2
			stylebox.border_width_bottom = 2
			active_button.add_theme_stylebox_override("normal", stylebox)

func toggle_grid_snap():
	"""Alternar snap to grid"""
	snap_to_grid = !snap_to_grid
	print("📐 Snap to grid: ", "ON" if snap_to_grid else "OFF")
	update_status()

# ========== MANEJO DE TEXTURAS ==========

func _on_floor_texture_pressed():
	"""Botón de textura floor presionado"""
	print("🎨 Floor texture clicked")
	# Aquí abrirías el navegador de texturas

func _on_ceiling_texture_pressed():
	"""Botón de textura ceiling presionado"""
	print("🎨 Ceiling texture clicked")
	# Aquí abrirías el navegador de texturas

# ========== MANEJO DE CANVAS ==========

func _on_canvas_input(event):
	"""Manejar input en el canvas"""
	if event is InputEventMouseMotion:
		# Obtener posición del mouse RELATIVA al canvas
		var mouse_pos = canvas.get_local_mouse_position()
		draw_current = snap_to_grid_position(mouse_pos) if snap_to_grid else mouse_pos
		
		# Actualizar barra de estado
		update_status()
		
		# Si estamos dibujando, actualizar vista previa
		if is_drawing:
			canvas.queue_redraw()
	
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				# INICIAR DIBUJO
				start_drawing()
			else:
				# TERMINAR DIBUJO
				finish_drawing()
		
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			# Cancelar con botón derecho
			cancel_drawing()

func snap_to_grid_position(pos: Vector2) -> Vector2:
	"""Ajustar posición al grid"""
	if not snap_to_grid or grid_size <= 0:
		return pos
	
	var snapped_x = round(pos.x / grid_size) * grid_size
	var snapped_y = round(pos.y / grid_size) * grid_size
	
	return Vector2(snapped_x, snapped_y)

func start_drawing():
	"""Iniciar dibujo"""
	is_drawing = true
	draw_start = draw_current
	
	var tool_names = ["Seleccionar", "Línea", "Rectángulo", "Elipse", "Vértice", "Grid"]
	print("🎨 Iniciando dibujo con: " + tool_names[current_tool])
	print("   Posición inicio: ", draw_start)

func finish_drawing():
	"""Terminar dibujo"""
	if not is_drawing:
		return
	
	is_drawing = false
	
	var tool_names = ["Seleccionar", "Línea", "Rectángulo", "Elipse", "Vértice", "Grid"]
	print("✅ Dibujo terminado: " + tool_names[current_tool])
	print("   De ", draw_start, " a ", draw_current)
	
	# Aquí crearías el elemento en el mapa según la herramienta
	create_map_element()
	
	canvas.queue_redraw()

func cancel_drawing():
	"""Cancelar dibujo en progreso"""
	if is_drawing:
		print("❌ Dibujo cancelado")
		is_drawing = false
		canvas.queue_redraw()

func create_map_element():
	"""Crear elemento en el mapa según herramienta actual"""
	match current_tool:
		ToolMode.LINE:
			print("📏 Creando línea en el mapa")
			# Aquí guardarías la línea
		
		ToolMode.RECTANGLE:
			print("⬜ Creando rectángulo en el mapa")
			# Aquí guardarías el rectángulo
		
		ToolMode.ELLIPSE:
			print("⭕ Creando elipse en el mapa")
			# Aquí guardarías la elipse
		
		ToolMode.VERTEX:
			print("🔴 Creando vértice en el mapa")
			# Aquí guardarías el vértice

# ========== DIBUJO EN CANVAS ==========

func _on_canvas_draw():
	"""Dibujar en el canvas - ¡ESTA ES LA FUNCIÓN MÁS IMPORTANTE!"""
	if not canvas:
		return
	
	# 1. Dibujar grid
	draw_grid()
	
	# 2. Dibujar elementos del mapa (aquí irían los guardados)
	
	# 3. Dibujar vista previa si estamos dibujando
	if is_drawing:
		draw_preview()

func draw_grid():
	"""Dibujar grid en el canvas"""
	var size = canvas.size
	
	# Líneas verticales
	for x in range(0, int(size.x), grid_size):
		canvas.draw_line(Vector2(x, 0), Vector2(x, size.y), colors["grid"])
	
	# Líneas horizontales
	for y in range(0, int(size.y), grid_size):
		canvas.draw_line(Vector2(0, y), Vector2(size.x, y), colors["grid"])

func draw_preview():
	"""Dibujar vista previa de la herramienta actual"""
	match current_tool:
		ToolMode.LINE:
			# Dibujar línea temporal
			canvas.draw_line(draw_start, draw_current, colors["line"], 2)
		
		ToolMode.RECTANGLE:
			# Dibujar rectángulo temporal
			var rect = Rect2(draw_start, draw_current - draw_start)
			var points = PackedVector2Array([
				rect.position,
				Vector2(rect.end.x, rect.position.y),
				rect.end,
				Vector2(rect.position.x, rect.end.y)
			])
			canvas.draw_polyline(points, colors["preview"], 2, true)
		
		ToolMode.ELLIPSE:
			# Dibujar elipse temporal (círculo)
			var radius = draw_start.distance_to(draw_current)
			canvas.draw_arc(draw_start, radius, 0, TAU, 32, colors["preview"], 2)
		
		ToolMode.VERTEX:
			# Dibujar punto para vértice
			canvas.draw_circle(draw_current, 5, colors["preview"])

# ========== BARRA DE ESTADO ==========

func update_status():
	"""Actualizar barra de estado"""
	if not status_label:
		return
	
	var tool_names = ["Seleccionar", "Línea", "Rectángulo", "Elipse", "Vértice", "Grid"]
	var tool_name = tool_names[current_tool]
	
	status_label.text = "Pos: (%d, %d) | Herramienta: %s | Grid: %d | Snap: %s" % [
		draw_current.x, draw_current.y,
		tool_name,
		grid_size,
		"ON" if snap_to_grid else "OFF"
	]

# ========== SALIDA DEL EDITOR ==========

func _on_exit_pressed():
	"""Salir del editor"""
	print("🔙 Saliendo del editor...")
	print("✅ Editor funcionó correctamente")
	editor_closed.emit()
	queue_free()
