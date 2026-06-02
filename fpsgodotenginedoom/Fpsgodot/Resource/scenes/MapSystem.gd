extends CanvasLayer
class_name MapSystem

@onready var map_container = $MapContainer
@onready var player_marker = $MapContainer/PlayerMarker
@onready var objective_markers = $MapContainer/ObjectiveMarkers

var is_map_open: bool = false
var map_texture: Texture2D
var player_node: Node3D

# Configuración del mapa
var world_size: Vector3 = Vector3(100, 0, 100)  # Tamaño del mundo 3D
var map_size: Vector2 = Vector2(400, 400)       # Tamaño del contenedor del mapa

func _ready():
	map_container.hide()
	# Asegurar que el mapa tenga el tamaño correcto
	map_container.size = map_size

func _input(event):
	if event.is_action_pressed("map"):
		toggle_map()

func toggle_map():
	if is_map_open:
		close_map()
	else:
		open_map()

func open_map():
	is_map_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	map_container.show()
	update_map_display()

func close_map():
	is_map_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().paused = false
	map_container.hide()

func update_map_display():
	if player_node:
		# Convertir coordenadas 3D a 2D del mapa
		var player_pos = player_node.global_position
		var map_pos = convert_world_to_map_position(player_pos)
		
		# Actualizar posición del marcador del jugador
		player_marker.position = map_pos - player_marker.size / 2

func convert_world_to_map_position(world_pos: Vector3) -> Vector2:
	# Convertir coordenadas del mundo 3D a posición en el mapa 2D
	var normalized_x = (world_pos.x + world_size.x / 2) / world_size.x
	var normalized_z = (world_pos.z + world_size.z / 2) / world_size.z
	
	var map_x = normalized_x * map_size.x
	var map_y = normalized_z * map_size.y
	
	return Vector2(map_x, map_y)

func set_player_reference(player: Node3D):
	player_node = player

func add_objective_marker(world_position: Vector3, texture: Texture2D):
	# Crear un nuevo marcador de objetivo
	var marker = TextureRect.new()
	marker.texture = texture
	marker.size = Vector2(12, 12)
	marker.expand = true
	
	var map_pos = convert_world_to_map_position(world_position)
	marker.position = map_pos - marker.size / 2
	
	objective_markers.add_child(marker)

func clear_objective_markers():
	for child in objective_markers.get_children():
		child.queue_free()
