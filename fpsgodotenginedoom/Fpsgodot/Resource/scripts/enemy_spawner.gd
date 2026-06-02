extends Node3D

signal enemy_killed

@export var enemy_scenes: Dictionary = {
	"basic": preload("res://Resource/scenes/infiernolaboral/enemy_basic.tscn"),
	"sniper": preload("res://Resource/scenes/infiernolaboral/enemy_sniper.tscn"),
	"tank": preload("res://Resource/scenes/infiernolaboral/enemy_tank.tscn"),
	"medic": preload("res://Resource/scenes/infiernolaboral/enemy_medic.tscn"),
	"stalker": preload("res://Resource/scenes/infiernolaboral/enemy_stalker.tscn"),
	"technician": preload("res://Resource/scenes/infiernolaboral/enemy_technician.tscn"),
	"grenadier": preload("res://Resource/scenes/infiernolaboral/enemy_grenadier.tscn"),
	"berserker": preload("res://Resource/scenes/infiernolaboral/enemy_berserker.tscn"),
	"commander": preload("res://Resource/scenes/infiernolaboral/enemy_commander.tscn"),
	"rusher": preload("res://Resource/scenes/infiernolaboral/enemy_rusher.tscn"),
	"fast": preload("res://Resource/scenes/infiernolaboral/enemy_fast.tscn"),
	"npc": preload("res://Resource/scenes/infiernolaboral/npc_inofencive.tscn"),
	"civil": preload("res://Resource/scenes/infiernolaboral/enemy_civil.tscn")
}

@export var target: Node3D
@export var spawn_radius: float = 8.0
@export var spawn_interval: float = 15.0
@export var max_enemies: int = 20
@export var look_at_target: bool = true
@export var random_y_rotation: bool = true
@export var min_height: float = 0.0
@export var max_height: float = 0.0
@export var drop_chance: float = 0.5
@export var ammo_drop_scene: PackedScene

@export var staggered_spawn: bool = true
@export var spawn_delay_between_enemies: float = 0.3
@export var min_distance_between_enemies: float = 1.5
@export var max_spawn_attempts: int = 10
@export var show_spawn_debug: bool = false

enum SpawnMode { RANDOM, BALANCED, WAVE_BASED, SPECIFIC }
@export var spawn_mode: SpawnMode = SpawnMode.SPECIFIC
@export var specific_enemy_type: String = "basic"
@export var wave_difficulty: float = 1.0
@export var wave_number: int = 1

@export var enemy_weights: Dictionary = {
	"basic": 35,
	"sniper": 15,
	"tank": 10,
	"stalker": 15,
	"medic": 10,
	"technician": 15,
	"grenadier": 8,
	"berserker": 8,
	"commander": 5,
	"rusher": 12,
	"fast": 12,
	"npc": 10
}

@export var type_limits: Dictionary = {
	"sniper": 2,
	"medic": 2,
	"technician": 2,
	"tank": 3,
	"berserker": 2,
	"commander": 1,
	"grenadier": 2
}

@export var enemy_combos: Array = [
	{"types": ["tank", "stalker", "stalker"], "weight": 30},
	{"types": ["sniper", "medic", "basic", "basic"], "weight": 25},
	{"types": ["technician", "stalker", "basic"], "weight": 25},
	{"types": ["berserker", "rusher", "fast"], "weight": 20},
	{"types": ["commander", "medic", "basic"], "weight": 15},
	{"types": ["grenadier", "tank", "basic"], "weight": 20}
]

var spawned_enemies: Array = []
var current_enemy_types: Dictionary = {}
@onready var spawn_timer: Timer = $Timer
var auto_spawn: bool = false
var is_spawning_batch: bool = false
var spawn_queue: Array = []
var current_ground_height: float = 0.0

func _ready():
	add_to_group("EnemySpawner")
	
	if not spawn_timer:
		spawn_timer = Timer.new()
		add_child(spawn_timer)
	
	spawn_timer.wait_time = spawn_interval
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	
	if auto_spawn:
		spawn_timer.start()
	
	var all_types = enemy_weights.keys()
	for enemy_type in all_types:
		current_enemy_types[enemy_type] = 0
	
	if not target:
		target = get_tree().get_first_node_in_group("Player")
		if target:
			print("✅ EnemySpawner: Target asignado a:", target.name)

func set_ground_height(height: float):
	current_ground_height = height

func _on_spawn_timer_timeout():
	if not auto_spawn or is_spawning_batch:
		return
	
	_cleanup_dead_enemies()
	_update_enemy_type_counts()
	
	if spawned_enemies.size() < max_enemies:
		spawn_enemy()

func _cleanup_dead_enemies():
	var alive_enemies: Array = []
	for enemy in spawned_enemies:
		if is_instance_valid(enemy) and enemy.has_method("is_alive") and enemy.is_alive():
			alive_enemies.append(enemy)
	spawned_enemies = alive_enemies

func _update_enemy_type_counts():
	for enemy_type in current_enemy_types.keys():
		current_enemy_types[enemy_type] = 0
	
	for enemy in spawned_enemies:
		if is_instance_valid(enemy) and enemy.has_method("get_enemy_type"):
			var type = enemy.get_enemy_type()
			if type in current_enemy_types:
				current_enemy_types[type] += 1

func spawn_enemy():
	if spawned_enemies.size() >= max_enemies:
		return
	
	var enemy_type_to_spawn = select_enemy_type()
	
	if enemy_type_to_spawn == "":
		enemy_type_to_spawn = "basic"
	
	var enemy_scene_to_use = enemy_scenes.get(enemy_type_to_spawn)
	if not enemy_scene_to_use:
		push_error("No hay escena para tipo: ", enemy_type_to_spawn)
		enemy_scene_to_use = enemy_scenes.get("basic")
	
	if not enemy_scene_to_use:
		push_error("No hay escena básica disponible")
		return
	
	var enemy = enemy_scene_to_use.instantiate()
	get_parent().add_child(enemy)
	
	if enemy.has_signal("killed"):
		if not enemy.killed.is_connected(_on_enemy_killed):
			enemy.killed.connect(_on_enemy_killed.bind(enemy))
	
	if enemy.has_signal("died"):
		if not enemy.died.is_connected(_on_enemy_died):
			enemy.died.connect(_on_enemy_died.bind(enemy))
	
	var wave_manager = get_tree().get_first_node_in_group("WaveManager")
	if wave_manager and enemy.has_signal("killed"):
		if not enemy.killed.is_connected(_on_enemy_killed_forward_to_wave):
			enemy.killed.connect(_on_enemy_killed_forward_to_wave.bind(enemy))
	
	var player_node = get_tree().get_first_node_in_group("Player")
	if player_node and enemy.has_signal("killed"):
		if not enemy.killed.is_connected(player_node._on_any_enemy_killed):
			enemy.killed.connect(player_node._on_any_enemy_killed.bind(enemy))
	
	if target:
		enemy.target = target
	
	var spawn_position = _get_valid_spawn_position()
	enemy.global_position = spawn_position
	
	if look_at_target and target:
		enemy.look_at(target.global_position)
		enemy.rotate_y(randf_range(-0.2, 0.2))
	elif random_y_rotation:
		enemy.rotate_y(randf_range(0, 2 * PI))
	
	spawned_enemies.append(enemy)
	current_enemy_types[enemy_type_to_spawn] = current_enemy_types.get(enemy_type_to_spawn, 0) + 1
	
	if show_spawn_debug:
		print("✅ Enemigo spawneado: ", enemy_type_to_spawn, " en posición: ", spawn_position)

func _get_valid_spawn_position() -> Vector3:
	var center_position = Vector3.ZERO
	
	if target and is_instance_valid(target):
		center_position = target.global_position
	else:
		var obj_spawner = get_tree().get_first_node_in_group("ObjectSpawner")
		if obj_spawner:
			center_position = Vector3(0, obj_spawner.base_ground_height, 0)
	
	for attempt in range(max_spawn_attempts):
		var angle = randf_range(0, 2 * PI)
		var radius = randf_range(3.0, spawn_radius)
		var x_offset = cos(angle) * radius
		var z_offset = sin(angle) * radius
		
		var candidate_position = center_position + Vector3(x_offset, 0, z_offset)
		
		if current_ground_height != 0:
			candidate_position.y = current_ground_height
		else:
			var obj_spawner = get_tree().get_first_node_in_group("ObjectSpawner")
			if obj_spawner:
				candidate_position.y = obj_spawner.base_ground_height
		
		if _is_position_valid_for_spawn(candidate_position):
			return candidate_position
	
	var fallback = center_position
	if current_ground_height != 0:
		fallback.y = current_ground_height
	else:
		var obj_spawner = get_tree().get_first_node_in_group("ObjectSpawner")
		if obj_spawner:
			fallback.y = obj_spawner.base_ground_height
	
	return fallback

func _is_position_valid_for_spawn(position: Vector3) -> bool:
	for enemy in spawned_enemies:
		if is_instance_valid(enemy):
			var distance = position.distance_to(enemy.global_position)
			if distance < min_distance_between_enemies:
				if show_spawn_debug:
					print("   🚫 Posición rechazada: demasiado cerca de otro enemigo (", distance, "m)")
				return false
	
	if target and is_instance_valid(target):
		var distance_to_player = position.distance_to(target.global_position)
		if distance_to_player < 2.0:
			if show_spawn_debug:
				print("   🚫 Posición rechazada: demasiado cerca del jugador")
			return false
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(position + Vector3(0, 2, 0), position - Vector3(0, 2, 0))
	query.collision_mask = 1
	var result = space_state.intersect_ray(query)
	
	if not result:
		if show_spawn_debug:
			print("   🚫 Posición rechazada: no hay suelo detectado")
		return false
	
	if result.collider and result.collider.has_method("is_in_group"):
		if not result.collider.is_in_group("LevelTile"):
			if show_spawn_debug:
				print("   🚫 Posición rechazada: no es un tile de suelo válido")
			return false
	
	return true

func _get_spawn_offset() -> Vector3:
	var angle = randf_range(0, 2 * PI)
	var random_distance = randf_range(0.5, spawn_radius)
	
	var offset = Vector3(cos(angle) * random_distance, 0, sin(angle) * random_distance)
	
	if max_height > min_height:
		offset.y = randf_range(min_height, max_height)
	
	return offset

func spawn_enemies_batch(enemy_types: Array, delays: Array = []):
	if is_spawning_batch:
		spawn_queue.append({"types": enemy_types, "delays": delays})
		return
	
	is_spawning_batch = true
	
	for i in range(enemy_types.size()):
		var enemy_type = enemy_types[i]
		var delay = delays[i] if i < delays.size() else spawn_delay_between_enemies
		
		var original_mode = spawn_mode
		var original_specific = specific_enemy_type
		
		spawn_mode = SpawnMode.SPECIFIC
		specific_enemy_type = enemy_type
		
		spawn_enemy()
		
		spawn_mode = original_mode
		specific_enemy_type = original_specific
		
		if i < enemy_types.size() - 1:
			await get_tree().create_timer(delay).timeout
	
	is_spawning_batch = false
	
	if not spawn_queue.is_empty():
		var next = spawn_queue.pop_front()
		await get_tree().create_timer(0.5).timeout
		spawn_enemies_batch(next["types"], next["delays"])

func spawn_single_enemy(enemy_type: String) -> Node:
	var original_mode = spawn_mode
	var original_specific = specific_enemy_type
	
	spawn_mode = SpawnMode.SPECIFIC
	specific_enemy_type = enemy_type
	
	spawn_enemy()
	
	spawn_mode = original_mode
	specific_enemy_type = original_specific
	
	return null

func _on_enemy_killed_forward_to_wave(experience: int, enemy: Node):
	var wave_manager = get_tree().get_first_node_in_group("WaveManager")
	if wave_manager and wave_manager.has_method("on_enemy_killed_direct"):
		wave_manager.on_enemy_killed_direct(experience, enemy)

func select_enemy_type() -> String:
	match spawn_mode:
		SpawnMode.RANDOM:
			return select_random_type()
		SpawnMode.BALANCED:
			return select_balanced_type()
		SpawnMode.WAVE_BASED:
			return select_wave_type()
		SpawnMode.SPECIFIC:
			return specific_enemy_type
		_:
			return "basic"

func select_random_type() -> String:
	var types = enemy_weights.keys()
	return types[randi() % types.size()]

func select_balanced_type() -> String:
	if randf() < 0.3 and spawned_enemies.size() < max_enemies - 2:
		var combo = select_combo()
		if combo:
			spawn_combo(combo)
			return ""
	
	var available_types = []
	var available_weights = []
	
	for enemy_type in enemy_weights.keys():
		var weight = enemy_weights[enemy_type]
		
		if enemy_type in type_limits:
			if current_enemy_types.get(enemy_type, 0) >= type_limits[enemy_type]:
				continue
		
		available_types.append(enemy_type)
		available_weights.append(weight)
	
	if available_types.is_empty():
		return "basic"
	
	var total_weight = 0
	for weight in available_weights:
		total_weight += weight
	
	var random_value = randf() * total_weight
	var cumulative_weight = 0
	
	for i in range(available_types.size()):
		cumulative_weight += available_weights[i]
		if random_value <= cumulative_weight:
			return available_types[i]
	
	return available_types[0]

func select_wave_type() -> String:
	if wave_number <= 3:
		var basic_chance = 0.7 - (wave_number * 0.1)
		if randf() < basic_chance:
			return "basic"
		
		var other_types = ["stalker", "rusher", "fast"]
		return other_types[randi() % other_types.size()]
	
	if wave_number >= 4 and wave_number <= 7:
		var special_chance = 0.4 + (wave_number * 0.05)
		if randf() < special_chance:
			var weighted_types = ["sniper", "stalker", "medic", "rusher", "fast"]
			return weighted_types[randi() % weighted_types.size()]
		
		if randf() < 0.5:
			return "basic"
		else:
			return select_balanced_type()
	
	if wave_number >= 8:
		var elite_chance = 0.6
		if randf() < elite_chance:
			var elite_types = ["tank", "technician", "berserker", "grenadier"]
			if wave_number >= 10:
				elite_types.append("commander")
			return elite_types[randi() % elite_types.size()]
		
		if randf() < 0.5:
			var special_types = ["sniper", "stalker", "medic", "rusher", "fast"]
			return special_types[randi() % special_types.size()]
		else:
			return select_balanced_type()
	
	return select_balanced_type()

func select_combo():
	var available_combos = []
	var combo_weights = []
	
	for combo in enemy_combos:
		if spawned_enemies.size() + combo["types"].size() <= max_enemies:
			var can_spawn = true
			for enemy_type in combo["types"]:
				if enemy_type in type_limits:
					if current_enemy_types.get(enemy_type, 0) + combo["types"].count(enemy_type) > type_limits[enemy_type]:
						can_spawn = false
						break
			if can_spawn:
				available_combos.append(combo)
				combo_weights.append(combo.get("weight", 20))
	
	if available_combos.is_empty():
		return null
	
	var total_weight = 0
	for weight in combo_weights:
		total_weight += weight
	
	var random_value = randf() * total_weight
	var cumulative_weight = 0
	
	for i in range(available_combos.size()):
		cumulative_weight += combo_weights[i]
		if random_value <= cumulative_weight:
			return available_combos[i]
	
	return null

func spawn_combo(combo: Dictionary):
	for i in range(combo["types"].size()):
		if spawned_enemies.size() >= max_enemies:
			break
		
		var enemy_type = combo["types"][i]
		
		if i > 0:
			await get_tree().create_timer(spawn_delay_between_enemies).timeout
		
		var enemy_scene_to_use = enemy_scenes.get(enemy_type)
		if not enemy_scene_to_use:
			enemy_scene_to_use = enemy_scenes.get("basic")
		
		var enemy = enemy_scene_to_use.instantiate()
		get_parent().add_child(enemy)
		
		if enemy.has_signal("killed"):
			enemy.killed.connect(_on_enemy_killed.bind(enemy))
		
		if enemy.has_signal("died"):
			enemy.died.connect(_on_enemy_died.bind(enemy))
		
		if target:
			enemy.target = target
		
		var spawn_position = _get_valid_spawn_position()
		enemy.global_position = spawn_position
		
		if look_at_target and target:
			enemy.look_at(target.global_position)
			enemy.rotate_y(randf_range(-0.2, 0.2))
		elif random_y_rotation:
			enemy.rotate_y(randf_range(0, 2 * PI))
		
		spawned_enemies.append(enemy)
		current_enemy_types[enemy_type] = current_enemy_types.get(enemy_type, 0) + 1
		
		if show_spawn_debug:
			print("✅ Combo - Spawneado: ", enemy_type)

func set_wave(wave_num: int):
	wave_number = wave_num
	spawn_interval = max(2.0, 10.0 - (wave_number * 0.5))
	max_enemies = min(25, 3 + (wave_number * 2))
	drop_chance = min(0.9, 0.3 + (wave_number * 0.05))
	_scale_weights_by_difficulty()
	spawn_delay_between_enemies = clamp(0.3 - (wave_number * 0.02), 0.1, 0.5)

func _scale_weights_by_difficulty():
	if not has_meta("original_weights"):
		set_meta("original_weights", enemy_weights.duplicate())
	
	var original = get_meta("original_weights")
	var multiplier = 1.0 + (wave_number - 1) * 0.1
	
	for type in ["tank", "berserker", "commander", "technician", "grenadier"]:
		if original.has(type):
			enemy_weights[type] = int(original[type] * multiplier)
	
	if original.has("basic"):
		enemy_weights["basic"] = max(10, int(original["basic"] * (1.0 - (wave_number - 1) * 0.05)))

func _on_enemy_killed(experience: int, enemy: BaseEnemy):
	if randf() <= drop_chance and ammo_drop_scene:
		spawn_ammo_drop(enemy.global_position)
	
	enemy_killed.emit()
	
	var wave_manager = get_tree().get_first_node_in_group("WaveManager")
	if wave_manager and wave_manager.has_method("on_enemy_killed_direct"):
		wave_manager.on_enemy_killed_direct(experience, enemy)

func _on_enemy_died(enemy: BaseEnemy):
	var index = spawned_enemies.find(enemy)
	if index != -1:
		spawned_enemies.remove_at(index)
	
	if enemy.has_method("get_enemy_type"):
		var enemy_type = enemy.get_enemy_type()
		if enemy_type in current_enemy_types:
			current_enemy_types[enemy_type] = max(0, current_enemy_types[enemy_type] - 1)

func get_spawned_enemies() -> Array:
	return spawned_enemies

func get_alive_enemies() -> Array:
	var alive = []
	for enemy in spawned_enemies:
		if is_instance_valid(enemy):
			if enemy.has_method("is_alive"):
				if enemy.is_alive():
					alive.append(enemy)
			else:
				alive.append(enemy)
	spawned_enemies = alive
	return alive

func get_enemy_count() -> int:
	return get_alive_enemies().size()

func disable_auto_spawn():
	auto_spawn = false
	if spawn_timer and not spawn_timer.is_stopped():
		spawn_timer.stop()

func enable_auto_spawn():
	auto_spawn = true
	if spawn_timer and spawn_timer.is_stopped():
		spawn_timer.start()

func spawn_ammo_drop(position: Vector3):
	if not ammo_drop_scene:
		return
	
	var ammo_drop = ammo_drop_scene.instantiate()
	get_parent().add_child(ammo_drop)
	ammo_drop.global_position = position + Vector3(0, 0.5, 0)

func clear_all_enemies():
	for enemy in spawned_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	
	spawned_enemies.clear()
	
	for enemy_type in current_enemy_types.keys():
		current_enemy_types[enemy_type] = 0

func print_debug_info():
	print("=== DEBUG SPAWNER ===")
	print("Modo: ", SpawnMode.keys()[spawn_mode])
	print("Max Enemies: ", max_enemies, " | Actuales: ", spawned_enemies.size())
	print("Oleada: ", wave_number)
	print("Auto spawn: ", auto_spawn)
	print("Staggered spawn: ", staggered_spawn)
	print("Delay entre enemigos: ", spawn_delay_between_enemies)
	print("Distancia mínima: ", min_distance_between_enemies)
	print("Target asignado: ", target != null)
	print("Altura del suelo: ", current_ground_height)
	print("--- Tipos activos ---")
	for type in current_enemy_types:
		if current_enemy_types[type] > 0:
			print("  ", type, ": ", current_enemy_types[type])
	print("=====================")
