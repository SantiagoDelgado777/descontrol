# PortalManager.gd (Autoload)
extends Node

var current_portal_id: int = 0
var portal_connections: Dictionary = {}

func register_portal(portal: Node3D, position: Vector3, direction: Vector2) -> int:
	var portal_id = current_portal_id
	current_portal_id += 1
	
	portal_connections[portal_id] = {
		"node": portal,
		"position": position,
		"direction": direction,
		"level_cycle": BucleManager.ciclo_actual if BucleManager else 1
	}
	
	return portal_id

func teleport_to_next_level(player: Node3D, current_cycle: int):
	print("🌀 PortalManager: Teletransportando al siguiente nivel")
	
	var new_cycle = current_cycle + 1
	if new_cycle > 5:
		new_cycle = 1  # Ciclo infinito o podrías mostrar victoria
	
	if BucleManager and BucleManager.has_method("set_ciclo_actual"):
		BucleManager.set_ciclo_actual(new_cycle)
	
	# Regenerar nivel actual con nuevo ciclo
	var object_spawner = get_tree().get_first_node_in_group("ObjectSpawner")
	if object_spawner and object_spawner.has_method("generate_level_objects"):
		object_spawner.clear_all_objects()
		object_spawner.generate_level_objects(player.global_position, new_cycle)
