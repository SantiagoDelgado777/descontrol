extends Area3D

var is_teleporting: bool = false
var object_spawner = null  # Cambiado: no usar tipo específico
var original_position: Vector3

func _ready():
	body_entered.connect(_on_body_entered)
	original_position = global_position
	await get_tree().process_frame
	object_spawner = get_tree().get_first_node_in_group("ObjectSpawner")
	print("🚪 Portal persistente en: " + str(original_position))

func _on_body_entered(body: Node3D):
	if is_teleporting:
		return
	
	if body.name == "Player" or body.is_in_group("Player"):
		print("🚪 Jugador tocó el portal!")
		is_teleporting = true
		_teleport_player(body)

func _teleport_player(body: Node3D):
	if not object_spawner:
		print("❌ ObjectSpawner no encontrado")
		is_teleporting = false
		return
	
	if not object_spawner.has_method("get_current_cycle"):
		print("❌ ObjectSpawner no tiene los métodos necesarios")
		is_teleporting = false
		return
	
	print("🌀 Regenerando nivel desde portal...")
	
	var player_pos = body.global_position
	var portal_pos = global_position
	
	var current_cycle = object_spawner.get_current_cycle()
	var new_cycle = current_cycle + 1
	if new_cycle > 5:
		new_cycle = 1
	
	object_spawner.set_current_cycle(new_cycle)
	
	var shapes = [0, 1, 2, 3, 4, 5, 6, 7]
	object_spawner.map_shape = shapes[randi() % shapes.size()]
	
	_clear_map_without_portal()
	
	var result = object_spawner.generate_level_objects(Vector3(player_pos.x, 0, player_pos.z), new_cycle)
	
	global_position = portal_pos
	
	if not is_inside_tree():
		get_tree().root.current_scene.add_child(self)
	
	print("✅ Portal: Nuevo nivel generado - Ciclo: " + str(new_cycle))
	
	var total_spawned = result.get("total_spawned", 0)
	print("   📦 Objetos generados: " + str(total_spawned))
	
	var ground_height = object_spawner.base_ground_height if "base_ground_height" in object_spawner else 0
	body.global_position = Vector3(player_pos.x, ground_height + 1, player_pos.z)
	
	await get_tree().create_timer(1.0).timeout
	is_teleporting = false

func _clear_map_without_portal():
	if object_spawner and object_spawner.has_method("clear_all_objects"):
		var temp_parent = get_parent()
		var temp_pos = global_position
		
		object_spawner.clear_all_objects()
		
		if temp_parent:
			temp_parent.add_child(self)
			global_position = temp_pos
