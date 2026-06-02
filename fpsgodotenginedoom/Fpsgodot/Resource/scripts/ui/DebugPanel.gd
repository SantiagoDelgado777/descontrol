# DebugPanel.gd - Versión completa con visualización de mapa
extends CanvasLayer

# Referencias a los nodos UI
@onready var panel = $Panel
@onready var info_label = $Panel/MarginContainer/VBoxContainer/InfoLabel
@onready var stats_label = $Panel/MarginContainer/VBoxContainer/StatsLabel
@onready var objects_label = $Panel/MarginContainer/VBoxContainer/ObjectsLabel
@onready var generation_log = $Panel/MarginContainer/VBoxContainer/GenerationLog
@onready var map_label = $Panel/MarginContainer/VBoxContainer/MapLabel

# Configuración
@export var show_on_start: bool = false
@export var auto_refresh: bool = true
@export var refresh_rate: float = 0.5  # segundos
@export var show_map: bool = true  # Mostrar/ocultar mapa

# Variables internas
var spawner: Node3D
var update_timer: float = 0.0
var log_messages: Array = []
var max_log_lines: int = 5  # Reducido para dar espacio al mapa

# Control de ayuda visual
var show_help: bool = false
var help_timer: float = 0.0

func _ready():
	# Configurar UI - CAMBIA show_on_start a false
	panel.visible = false  # <--- Cambia esto de show_on_start a false
	
	# Configurar botones
	_setup_buttons()
	
	# Buscar el ObjectSpawner automáticamente
	await get_tree().process_frame
	_find_spawner()
	
	# Estilo visual
	_setup_ui_style()
	
	# Mensaje de bienvenida
	add_log("🎮 Debug Panel iniciado - Presiona F1 para ayuda")

func _setup_buttons():
	# Configurar botón Toggle
	var toggle_btn = $Panel/MarginContainer/VBoxContainer/HBoxContainer/ToggleButton
	if toggle_btn:
		toggle_btn.pressed.connect(toggle_panel)
		toggle_btn.text = "🔍 Toggle (F3)"
	
	# Configurar botón Clear
	var clear_btn = $Panel/MarginContainer/VBoxContainer/HBoxContainer/ClearButton
	if clear_btn:
		clear_btn.pressed.connect(clear_log)
		clear_btn.text = "🗑️ Clear (F4)"
	
	# Configurar botón Export
	var export_btn = $Panel/MarginContainer/VBoxContainer/HBoxContainer/ExportButton
	if export_btn:
		export_btn.pressed.connect(export_to_clipboard)
		export_btn.text = "📋 Export (F5)"
	
	# Configurar botón Mapa
	var map_btn = $Panel/MarginContainer/VBoxContainer/HBoxContainer/MapButton
	if map_btn:
		map_btn.pressed.connect(toggle_map)
		map_btn.text = "🗺️ Mapa (F6)"

func _setup_ui_style():
	# Panel semitransparente
	panel.modulate = Color(0, 0, 0, 0.85)
	
	# Configurar RichTextLabels para usar BBCode
	info_label.bbcode_enabled = true
	stats_label.bbcode_enabled = true
	objects_label.bbcode_enabled = true
	generation_log.bbcode_enabled = true
	map_label.bbcode_enabled = true
	
	# Fuente monoespaciada para el mapa
	map_label.add_theme_font_override("normal_font", ThemeDB.fallback_font)

func _find_spawner():
	# Buscar en el árbol
	var potential_spawners = get_tree().get_nodes_in_group("ObjectSpawner")
	if potential_spawners.size() > 0:
		spawner = potential_spawners[0]
		_connect_spawner_signals()
		add_log("✅ Debug Panel conectado a ObjectSpawner")
		
		# Mostrar formas disponibles
		_show_available_shapes()
	else:
		add_log("⚠️ Esperando ObjectSpawner...")
		# Reintentar después de 1 segundo
		await get_tree().create_timer(1.0).timeout
		_find_spawner()

func _show_available_shapes():
	if not spawner:
		return
	
	var shapes_text = "Formas disponibles: "
	for i in range(spawner.MapShape.size()):
		var shape_name = spawner.MapShape.keys()[i]
		shapes_text += str(i) + "=" + shape_name + " "
	
	add_log(shapes_text)

func _connect_spawner_signals():
	if not spawner:
		return
	
	# Conectar señales del spawner
	if spawner.has_signal("object_spawned"):
		spawner.object_spawned.connect(_on_object_spawned)
	if spawner.has_signal("batch_spawn_completed"):
		spawner.batch_spawn_completed.connect(_on_batch_completed)
	
	add_log("📡 Señales conectadas")

func toggle_map():
	show_map = !show_map
	if show_map:
		add_log("🗺️ Mapa visible")
	else:
		add_log("🗺️ Mapa oculto")
	_update_display()

func _process(delta):
	if not auto_refresh or not spawner:
		return
	
	update_timer += delta
	if update_timer >= refresh_rate:
		update_timer = 0.0
		_update_display()
	
	# Auto-ocultar ayuda después de 5 segundos
	if show_help:
		help_timer += delta
		if help_timer >= 5.0:
			show_help = false
			_update_display()

func _update_display():
	if not spawner:
		return
	
	# Si show_help está activo, mostrar ayuda en lugar de info normal
	if show_help:
		_show_help_overlay()
		return
	
	# 1. Información general
	var info_text = ""
	info_text += "[color=yellow]═ OBJECT SPAWNER DEBUG ═[/color]\n"
	info_text += "Estado: [color=green]ACTIVO[/color]\n"
	info_text += "─────────────────────\n"
	
	# 2. Estadísticas principales
	var stats = spawner.get_level_statistics() if spawner.has_method("get_level_statistics") else {}
	var stats_text = ""
	stats_text += "[color=yellow]📊 ESTADÍSTICAS[/color]\n"
	
	# Obtener nombre de la forma
	var shape_name = str(spawner.map_shape)
	stats_text += "Forma: " + shape_name + " (Num: " + str(spawner.map_shape) + ")\n"
	stats_text += "Tamaño mapa: " + str(spawner.map_width) + "x" + str(spawner.map_height) + "\n"
	
	var tile_count = spawner.spawned_tiles.size() if spawner.spawned_tiles else 0
	stats_text += "Pisos + Paredes: " + str(tile_count) + "\n"
	
	var object_count = spawner.spawned_objects.size() if spawner.spawned_objects else 0
	stats_text += "Objetos totales: " + str(object_count) + "\n"
	stats_text += "Habitaciones: " + str(stats.get("rooms", 0)) + "\n"
	stats_text += "Pasillos: " + str(stats.get("corridors", 0)) + "\n"
	
	# 3. Objetos por tipo
	var objects_text = ""
	objects_text += "[color=yellow]📦 OBJETOS POR TIPO[/color]\n"
	var object_counts = _count_objects_by_type()
	
	if object_counts.is_empty():
		objects_text += "No hay objetos aún\n"
	else:
		for obj_type in object_counts:
			var count = object_counts[obj_type]
			var percentage = (count * 100.0 / max(1, object_count))
			objects_text += obj_type + ": " + str(count) + " (" + str(percentage) + "%)\n"
	
	# 4. Mapa del nivel (NUEVO)
	var map_text = ""
	if show_map and spawner.tile_map:
		map_text = _generate_map_text()
	else:
		map_text = "[color=gray]🗺️ Mapa oculto (F6 para mostrar)[/color]"
	
	# Agregar controles rápidos al final del panel de objetos
	objects_text += "\n[color=yellow]⚡ CONTROLES RÁPIDOS[/color]\n"
	objects_text += "F1=Ayuda | F3=Toggle | F4=Clear | F5=Export | F6=Mapa\n"
	objects_text += "1-8=Forma | R=Regen | C=Clear | M=Consola\n"
	
	# Actualizar labels
	info_label.text = "[font_size=14]" + info_text + "[/font_size]"
	stats_label.text = "[font_size=12]" + stats_text + "[/font_size]"
	objects_label.text = "[font_size=11]" + objects_text + "[/font_size]"
	map_label.text = "[font_size=10]" + map_text + "[/font_size]"
	
	# Actualizar log
	_update_log_display()

func _generate_map_text() -> String:
	if not spawner or not spawner.tile_map:
		return "Generando mapa..."
	
	var map_text = ""
	map_text += "[color=yellow]🗺️ MAPA DEL NIVEL[/color]\n"
	map_text += "[color=gray]█=Piso  ▒=Pasillo  ▓=Pared  ·=Vacío[/color]\n"
	
	# Determinar el tamaño del mapa a mostrar
	var map_width = spawner.map_width
	var map_height = spawner.map_height
	
	# Si el mapa es muy grande, mostrar una versión reducida
	var max_display_width = 35  # Máximo ancho para UI
	var max_display_height = 12  # Máximo alto para UI
	var scale_x = 1
	var scale_y = 1
	
	if map_width > max_display_width:
		scale_x = ceil(map_width / float(max_display_width))
	if map_height > max_display_height:
		scale_y = ceil(map_height / float(max_display_height))
	
	var scale = max(scale_x, scale_y)
	
	if scale > 1:
		map_text += "[color=yellow]⚠️ Mapa reducido (escala 1:" + str(scale) + ")[/color]\n"
	
	# Calcular offset para centrar el mapa
	var offset_x = max(0, (max_display_width - (map_width / scale)) / 2)
	var offset_y = max(0, (max_display_height - (map_height / scale)) / 2)
	
	# Generar el mapa
	var lines = []
	for y in range(0, map_height, scale):
		var line = ""
		# Añadir espacios de offset
		for _i in range(offset_x):
			line += " "
		
		for x in range(0, map_width, scale):
			var pos = Vector2(x, y)
			if spawner.tile_map.has(pos):
				match spawner.tile_map[pos]:
					spawner.TileType.ROOM_FLOOR:
						line += "█"
					spawner.TileType.CORRIDOR_FLOOR:
						line += "▒"
					spawner.TileType.WALL:
						line += "▓"
					_:
						line += "·"
			else:
				line += "·"
		
		# Limitar longitud de línea
		if line.length() > max_display_width + 5:
			line = line.substr(0, max_display_width) + "…"
		
		lines.append(line)
	
	# Limitar número de líneas
	while lines.size() > max_display_height:
		lines.pop_back()
	
	# Unir todas las líneas
	for line in lines:
		map_text += line + "\n"
	
	# Añadir leyenda de colores
	map_text += "\n[color=green]■[/color] Piso  [color=yellow]▒[/color] Pasillo  [color=gray]▓[/color] Pared"
	
	return map_text

func _show_help_overlay():
	var help_text = ""
	help_text += "[color=yellow][font_size=16]═ DEBUG PANEL - GUÍA DE CONTROLES ═[/font_size][/color]\n\n"
	
	help_text += "[color=green]▓▓▓▓ TECLAS DE FUNCIÓN ▓▓▓▓[/color]\n"
	help_text += "F1  - Mostrar/Ocultar esta ayuda\n"
	help_text += "F3  - Abrir/Cerrar panel de debug\n"
	help_text += "F4  - Limpiar log de mensajes\n"
	help_text += "F5  - Exportar estadísticas al portapapeles\n"
	help_text += "F6  - Mostrar/Ocultar mapa\n\n"
	
	help_text += "[color=green]▓▓▓▓ CONTROLES NUMÉRICOS ▓▓▓▓[/color]\n"
	help_text += "1   - Forma: TRIÁNGULO\n"
	help_text += "2   - Forma: CUADRADO\n"
	help_text += "3   - Forma: CÍRCULO\n"
	help_text += "4   - Forma: CRUZ\n"
	help_text += "5   - Forma: PLUS\n"
	help_text += "6   - Forma: L_SHAPE\n"
	help_text += "7   - Forma: T_SHAPE\n"
	help_text += "8   - Forma: RANDOM\n\n"
	
	help_text += "[color=green]▓▓▓▓ OTRAS TECLAS ▓▓▓▓[/color]\n"
	help_text += "R   - Regenerar nivel (ciclo actual)\n"
	help_text += "C   - Limpiar todo el nivel\n"
	help_text += "M   - Mostrar mapa ASCII en consola\n"
	help_text += "+/- - Aumentar/Disminuir ciclo (1-5)\n"
	help_text += "T   - Tomar screenshot de estadísticas\n\n"
	
	help_text += "[color=yellow]💡 TIP: Presiona F1 nuevamente para cerrar esta ayuda[/color]"
	
	# Mostrar ayuda en el panel principal
	info_label.text = "[font_size=12]" + help_text + "[/font_size]"
	stats_label.text = ""
	objects_label.text = ""
	map_label.text = ""

func _count_objects_by_type() -> Dictionary:
	var counts = {}
	if not spawner or not spawner.spawned_objects:
		return counts
	
	for obj in spawner.spawned_objects:
		if is_instance_valid(obj):
			var type = obj.get_meta("spawner_id", "unknown")
			counts[type] = counts.get(type, 0) + 1
	
	return counts

func add_log(message: String):
	var timestamp = Time.get_time_string_from_system()
	log_messages.insert(0, "[" + timestamp + "] " + message)
	
	# Mantener solo las últimas líneas
	while log_messages.size() > max_log_lines:
		log_messages.pop_back()
	
	_update_log_display()

func _update_log_display():
	var log_text = "[color=yellow]📝 GENERACIÓN LOG[/color]\n"
	log_text += "─────────────────────\n"
	for msg in log_messages:
		log_text += msg + "\n"
	
	generation_log.text = "[font_size=10]" + log_text + "[/font_size]"

# Señales del spawner
func _on_object_spawned(instance: Node3D, object_type: String, position: Vector3):
	var pos_text = "(" + str(int(position.x)) + ", " + str(int(position.z)) + ")"
	add_log("🎲 + " + object_type + " en " + pos_text)
	_update_display()

func _on_batch_completed(total_spawned: int):
	add_log("✅ Generación completada: " + str(total_spawned) + " objetos")
	_update_display()

# Controles de UI
func toggle_panel():
	panel.visible = !panel.visible
	if panel.visible:
		add_log("Panel mostrado")
		_update_display()
	else:
		add_log("Panel ocultado")

func clear_log():
	log_messages.clear()
	add_log("Log limpiado")

func export_to_clipboard():
	var export_text = "=== DEBUG PANEL EXPORT ===\n"
	export_text += "Fecha: " + Time.get_datetime_string_from_system() + "\n\n"
	export_text += info_label.text + "\n"
	export_text += stats_label.text + "\n"
	export_text += objects_label.text + "\n"
	export_text += map_label.text + "\n"
	export_text += generation_log.text
	
	DisplayServer.clipboard_set(export_text)
	add_log("📋 Información copiada al portapapeles")

# ============ FUNCIONES DE CONTROL DEL SPAWNER ============

# En DebugPanel.gd, modificar regenerate_level():
func regenerate_level():
	if not spawner:
		add_log("❌ No hay ObjectSpawner disponible")
		return
	
	add_log("🔄 Regenerando nivel...")
	
	var old_auto_refresh = auto_refresh
	auto_refresh = false
	
	var current_cycle = 1
	if spawner.has_method("get_current_cycle"):
		current_cycle = spawner.get_current_cycle()
	
	var center = Vector3.ZERO
	if get_tree().get_first_node_in_group("Player"):
		var player = get_tree().get_first_node_in_group("Player")
		center = player.global_position
		center.y = 0
	
	spawner.generate_level_objects(center, current_cycle)
	
	await get_tree().create_timer(0.5).timeout
	
	auto_refresh = old_auto_refresh
	add_log("✅ Nivel regenerado")

func clear_level():
	if not spawner:
		add_log("❌ No hay ObjectSpawner disponible")
		return
	
	add_log("🧹 Limpiando nivel...")
	spawner.clear_all_objects()
	add_log("✅ Nivel limpiado")

func change_shape(shape_index: int):
	if not spawner:
		add_log("❌ No hay ObjectSpawner disponible")
		return
	
	# Verificar que el índice sea válido
	if shape_index < 0 or shape_index >= spawner.MapShape.size():
		add_log("⚠️ Forma inválida: " + str(shape_index))
		return
	
	# Cambiar la forma
	spawner.map_shape = shape_index
	var shape_name = spawner.MapShape.keys()[shape_index]
	add_log("🎨 Forma cambiada a: " + shape_name)
	
	# Regenerar automáticamente
	regenerate_level()

func change_cycle(delta: int):
	if not spawner:
		add_log("❌ No hay ObjectSpawner disponible")
		return
	
	if spawner.has_method("get_current_cycle") and spawner.has_method("set_current_cycle"):
		var new_cycle = spawner.get_current_cycle() + delta
		new_cycle = clamp(new_cycle, 1, 5)
		spawner.set_current_cycle(new_cycle)
		add_log("🔄 Ciclo cambiado a: " + str(new_cycle))
		regenerate_level()
	else:
		add_log("⚠️ Cambio de ciclo no soportado aún")

func take_screenshot():
	var timestamp = Time.get_datetime_string_from_system().replace(":", "-")
	var screenshot_text = "=== SCREENSHOT " + timestamp + " ===\n"
	screenshot_text += info_label.text + "\n"
	screenshot_text += stats_label.text + "\n"
	screenshot_text += objects_label.text + "\n"
	screenshot_text += map_label.text + "\n"
	
	DisplayServer.clipboard_set(screenshot_text)
	add_log("📸 Screenshot de estadísticas copiado al portapapeles")

func show_ascii_map():
	if not spawner:
		add_log("❌ No hay ObjectSpawner disponible")
		return
	
	if spawner.has_method("_print_level_map"):
		spawner._print_level_map()
		add_log("🗺️ Mapa ASCII impreso en consola")
	else:
		add_log("⚠️ Mapa ASCII no disponible")

# ============ INPUT SYSTEM ============

func _input(event):
	# Solo procesar si es tecla
	if not event is InputEventKey:
		return
	
	if not event.pressed:
		return
	
	var keycode = event.keycode
	
	# F1 - Mostrar ayuda
	if keycode == KEY_F1:
		show_help = !show_help
		help_timer = 0.0
		if show_help:
			add_log("📖 Mostrando ayuda")
			_update_display()
		else:
			add_log("📖 Cerrando ayuda")
			_update_display()
		return
	
	# Si la ayuda está activa, solo F1 funciona
	if show_help:
		return
	
	# F3 - Toggle panel
	if keycode == KEY_F3:
		toggle_panel()
		return
	
	# F6 - Toggle mapa
	if keycode == KEY_F6:
		toggle_map()
		return
	
	# Solo procesar el resto si el panel está visible
	if not panel.visible:
		return
	
	# F4 - Clear log
	if keycode == KEY_F4:
		clear_log()
		return
	
	# F5 - Export
	if keycode == KEY_F5:
		export_to_clipboard()
		return
	
	# Números 1-8 para cambiar forma
	if keycode >= KEY_1 and keycode <= KEY_8:
		var shape_index = keycode - KEY_1
		change_shape(shape_index)
		return
	
	# Tecla R - Regenerar
	if keycode == KEY_R:
		regenerate_level()
		return
	
	# Tecla C - Clear level
	if keycode == KEY_C:
		clear_level()
		return
	
	# Tecla M - Mostrar mapa ASCII en consola
	if keycode == KEY_M:
		show_ascii_map()
		return
	
	# Tecla T - Tomar screenshot
	if keycode == KEY_T:
		take_screenshot()
		return
	
	# Tecla + (KP_Add o PLUS) - Aumentar ciclo
	if keycode == KEY_KP_ADD or keycode == KEY_PLUS:
		change_cycle(1)
		return
	
	# Tecla - (KP_Subtract o MINUS) - Disminuir ciclo
	if keycode == KEY_KP_SUBTRACT or keycode == KEY_MINUS:
		change_cycle(-1)
		return
