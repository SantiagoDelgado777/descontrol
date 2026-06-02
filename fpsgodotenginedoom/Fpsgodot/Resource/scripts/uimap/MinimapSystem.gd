extends CanvasLayer
class_name MinimapSystem

@onready var minimap_container = $MinimapContainer
@onready var player_marker = $MinimapContainer/PlayerMarker
@onready var enemy_markers = $MinimapContainer/EnemyMarkers

# Configuración del minimapa
var world_size: Vector3 = Vector3(50, 0, 50)  # Tamaño del mundo 3D
var map_size: Vector2 = Vector2(120, 120)      # Tamaño más pequeño para minimapa
var is_visible: bool = true  # ⭐ SIEMPRE VISIBLE POR DEFECTO

# Referencias
var player_node: Node3D = null
var tracked_enemies: Array = []

func _ready():
	# Configurar posición y tamaño del minimapa
	setup_minimap_appearance()
	
	# Buscar al jugador
	find_player()
	
	# Iniciar sistema de tracking
	call_deferred("setup_enemy_tracking")
	
	print("✅ MinimapaSystem - SIEMPRE VISIBLE inicializado")

func setup_minimap_appearance():
	if not minimap_container:
		push_error("❌ MinimapContainer no encontrado en la escena")
		return
	
	# Obtener tamaño del viewport
	var viewport_size = get_viewport().get_visible_rect().size
	
	# ⭐ POSICIÓN FIJA en esquina superior derecha
	minimap_container.position = Vector2(viewport_size.x - map_size.x - 10, 10)
	minimap_container.size = map_size
	
	# Fondo semitransparente discreto
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = Color(0, 0, 0, 0.6)  # Negro semitransparente
	style_box.border_color = Color(1, 1, 1, 0.8)  # Borde blanco
	style_box.border_width_left = 1
	style_box.border_width_top = 1
	style_box.border_width_right = 1
	style_box.border_width_bottom = 1
	style_box.corner_radius_top_left = 3
	style_box.corner_radius_top_right = 3
	style_box.corner_radius_bottom_left = 3
	style_box.corner_radius_bottom_right = 3
	minimap_container.add_theme_stylebox_override("panel", style_box)
	
	# Configurar marcador del jugador
	if player_marker and player_marker is ColorRect:
		player_marker.color = Color(0, 0.8, 1)  # Azul claro
		player_marker.size = Vector2(6, 6)       # Pequeño
	
	# ⭐ SIEMPRE VISIBLE
	minimap_container.visible = true
	is_visible = true
	
	print("📍 Minimapa configurado - Posición: ", minimap_container.position, " Tamaño: ", map_size)

func _process(_delta):
	if player_node and is_visible:
		update_minimap()

func setup_enemy_tracking():
	# Timer para buscar enemigos periódicamente
	var timer = Timer.new()
	timer.wait_time = 0.2
	timer.timeout.connect(_update_enemy_tracking)
	add_child(timer)
	timer.start()
	
	print("🔍 Sistema de tracking de enemigos iniciado")

func _update_enemy_tracking():
	if not player_node:
		return
	
	# Buscar todos los enemigos en la escena
	var enemies = get_tree().get_nodes_in_group("Enemy")
	var current_enemy_ids = []
	
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		
		if enemy.has_method("is_dead") and enemy.is_dead():
			continue
		
		var enemy_id = enemy.get_instance_id()
		current_enemy_ids.append(enemy_id)
		
		if not tracked_enemies.has(enemy_id):
			tracked_enemies.append(enemy_id)
			add_enemy_marker(enemy)

	# Eliminar enemigos que ya no existen
	for i in range(tracked_enemies.size() - 1, -1, -1):
		var enemy_id = tracked_enemies[i]
		if not current_enemy_ids.has(enemy_id):
			remove_enemy_marker(enemy_id)
			tracked_enemies.remove_at(i)

func find_player():
	player_node = get_tree().get_first_node_in_group("Player")
	if player_node:
		print("✅ Jugador encontrado para minimapa")
	else:
		print("❌ Jugador no encontrado para minimapa")

func update_minimap():
	if not player_node:
		return
	
	update_player_position()
	update_enemy_positions()

func update_player_position():
	if player_marker and player_node:
		var player_pos = player_node.global_position
		var map_pos = convert_world_to_map_position(player_pos)
		player_marker.position = map_pos - player_marker.size / 2

func update_enemy_positions():
	for enemy_marker in enemy_markers.get_children():
		var enemy_id = enemy_marker.get_meta("enemy_id", 0)
		var enemy = instance_from_id(enemy_id)
		
		if is_instance_valid(enemy) and enemy.has_method("is_dead") and not enemy.is_dead():
			var enemy_pos = enemy.global_position
			var map_pos = convert_world_to_map_position(enemy_pos)
			enemy_marker.position = map_pos - enemy_marker.size / 2
		else:
			enemy_marker.queue_free()

func add_enemy_marker(enemy: Node3D):
	var enemy_marker = ColorRect.new()
	enemy_marker.color = Color.RED
	enemy_marker.size = Vector2(4, 4)  # Pequeño para minimapa
	enemy_marker.set_meta("enemy_id", enemy.get_instance_id())
	enemy_markers.add_child(enemy_marker)
	
	var enemy_pos = enemy.global_position
	var map_pos = convert_world_to_map_position(enemy_pos)
	enemy_marker.position = map_pos - enemy_marker.size / 2

func remove_enemy_marker(enemy_id: int):
	for enemy_marker in enemy_markers.get_children():
		if enemy_marker.get_meta("enemy_id", 0) == enemy_id:
			enemy_marker.queue_free()
			return true
	return false

func convert_world_to_map_position(world_pos: Vector3) -> Vector2:
	var normalized_x = (world_pos.x + world_size.x / 2) / world_size.x
	var normalized_z = (world_pos.z + world_size.z / 2) / world_size.z
	
	normalized_x = clamp(normalized_x, 0.0, 1.0)
	normalized_z = clamp(normalized_z, 0.0, 1.0)
	
	var map_x = normalized_x * map_size.x
	var map_y = normalized_z * map_size.y
	
	return Vector2(map_x, map_y)

# ⭐ MANTENEMOS LAS FUNCIONES PARA EL FUTURO MAPA COMPLETO
func toggle_minimap():
	# Esto será para el mapa completo futuro
	print("🗺️ Función reservada para mapa completo (futuro)")

func show_minimap():
	# Ya está siempre visible
	pass

func hide_minimap():
	# No permitimos ocultar el minimapa básico
	print("⚠️ Minimapa básico siempre visible")

func set_world_size(size: Vector3):
	world_size = size
	print("🗺️ Tamaño del mundo configurado: ", world_size)

func set_player_reference(player: Node3D):
	player_node = player
	print("✅ Referencia del jugador establecida")

# 🔧 FUNCIONES DE DEBUG
func print_minimap_status():
	print("=== MINIMAPA BÁSICO ===")
	print("📍 Visible: SIEMPRE")
	print("🎯 Jugador: ", "CONECTADO" if player_node else "NO CONECTADO")
	print("🔴 Enemigos rastreados: ", tracked_enemies.size())
	print("📏 Tamaño: ", map_size)
	print("=======================")
