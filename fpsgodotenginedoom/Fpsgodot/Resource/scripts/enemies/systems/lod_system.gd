class_name LODSystem
extends Node

enum LODLevel { FULL, REDUCED, MINIMAL }

var current_level: LODLevel = LODLevel.FULL
var update_timer: float = 0.0
var update_interval: float = 0.5
var enemy: BaseEnemy

func _ready() -> void:
	enemy = get_parent() as BaseEnemy

func update_lod(delta: float, distance_to_player: float) -> void:
	update_timer += delta
	
	if update_timer >= update_interval:
		update_timer = 0.0
		_calculate_lod_level(distance_to_player)

func _calculate_lod_level(distance: float) -> void:
	if distance < 30.0:
		current_level = LODLevel.FULL
	elif distance < 60.0:
		current_level = LODLevel.REDUCED
	else:
		current_level = LODLevel.MINIMAL

func should_process_full() -> bool:
	return current_level == LODLevel.FULL

func should_process_reduced() -> bool:
	return current_level == LODLevel.REDUCED

func should_process_minimal() -> bool:
	return current_level == LODLevel.MINIMAL

func get_lod_level() -> int:
	return current_level
