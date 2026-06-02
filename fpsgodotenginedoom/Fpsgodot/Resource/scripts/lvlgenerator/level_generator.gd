extends Node3D

@export var room_scenes: Array[PackedScene] = []
@export var initial_room: PackedScene
@export var max_rooms: int = 5
@export var room_size: Vector3 = Vector3(20, 10, 20)

@onready var player: CharacterBody3D = get_node("/root/Main/Player")  # Ajusta esta ruta según tu estructura

var current_rooms: Array = []
var enemies_in_room: int = 0
var current_room_doors: Array = []

func _ready():
	generate_level()

func generate_level():
	# Limpiar nivel existente
	for room in current_rooms:
		room.queue_free()
	current_rooms.clear()
	
	# Generar sala inicial
	var start_room = initial_room.instantiate()
	add_child(start_room)
	current_rooms.append(start_room)
	player.global_position = start_room.get_node("PlayerSpawn").global_position
	
	# Generar salas adicionales
	for i in range(1, max_rooms):
		var prev_room = current_rooms[i-1]
		var new_room = room_scenes.pick_random().instantiate()
		
		# Conectar salas
		var connection_point = prev_room.get_node("DoorPoints").get_children().pick_random()
		var new_room_entry = new_room.get_node("EntryPoint")
		
		# Calcular posición y rotación
		var offset = connection_point.global_position - new_room_entry.global_position
		new_room.global_position = offset
		new_room.global_rotation = connection_point.global_rotation - new_room_entry.global_rotation
		
		add_child(new_room)
		current_rooms.append(new_room)
		
		# Configurar puerta
		var door = connection_point.get_parent().get_node("Door")
		if door:
			door.room_generator = self
			door.lock()

func room_entered(new_room):
	# Configurar enemigos y puertas para la nueva sala
	setup_room(new_room)

func setup_room(room):
	current_room_doors.clear()
	
	# Obtener todas las puertas de la sala
	for door in room.get_node("Doors").get_children():
		if door.has_method("lock"):
			current_room_doors.append(door)
			door.lock()
	
	# Configurar enemigos
	var enemies = room.get_node("Enemies").get_children()
	enemies_in_room = enemies.size()
	
	for enemy in enemies:
		enemy.target = player
		enemy.connect("died", Callable(self, "_on_enemy_died"))

func _on_enemy_died():
	enemies_in_room -= 1
	if enemies_in_room <= 0:
		open_doors()

func open_doors():
	for door in current_room_doors:
		door.unlock()
