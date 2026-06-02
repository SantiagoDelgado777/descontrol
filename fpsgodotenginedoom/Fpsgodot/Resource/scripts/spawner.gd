extends Node3D

@export var enemy_scene: PackedScene = preload("res://Resource/scenes/infiernolaboral/enemy1.tscn")
@export var target: Node3D
@export var spawn_radius: float = 5.0
@export var spawn_interval: float = 15.0
@export var max_enemies: int = 20
@export var look_at_target: bool = true
@export var random_y_rotation: bool = true
@export var min_height: float = 0.0
@export var max_height: float = 0.0

@export var drop_chance: float = 0.5
@export var ammo_drop_scene: PackedScene

enum SpawnMode { RANDOM, BALANCED, WAVE_BASED, SPECIFIC }
@export var spawn_mode: SpawnMode = SpawnMode.BALANCED
@export var specific_enemy_type: String = "basic"
@export var wave_difficulty: float = 1.0
@export var wave_number: int = 1

# Tipos que existen en tu sistema (solo los que tienes)
@export var enemy_weights: Dictionary = {
	"basic": 35,
	"sniper": 15,
	"tank": 10,
	"stalker": 15,
	"medic": 10,
	"technician": 15
}

@export var type_limits: Dictionary = {
	"sniper": 2,
	"medic": 2,
	"technician": 2,
	"tank": 3
}

var enemy_combos: Array = [
	{"types": ["tank", "stalker", "stalker"], "weight": 30},
	{"types": ["sniper", "medic", "basic", "basic"], "weight": 25},
	{"types": ["technician", "stalker", "basic"], "weight": 25}
]

var spawned_enemies: Array = []
var current_enemy_types: Dictionary = {}
@onready var spawn_timer: Timer = $Timer

func _ready():
	spawn_timer.wait_time = spawn_interval
	spawn_timer.start()
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	
	for enemy_type in enemy_weights.keys():
		current_enemy_types[enemy_type] = 0
	
	if not enemy_scene:
		push_error("❌ No hay enemy_scene asignado")
		return
	
	if not target:
		target = get_tree().get_first_node_in_group("Player")
	
	print("✅ Spawner inicializado - Modo: ", SpawnMode.keys()[spawn_mode])

func _on_spawn_timer_timeout():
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
	
	if not enemy_scene:
		push_error("❌ No hay enemy_scene asignado")
		return
	
	var enemy_type_to_spawn = select_enemy_type()
	
	if enemy_type_to_spawn == "":
		enemy_type_to_spawn = "basic"
	
	var enemy = enemy_scene.instantiate()
	
	# ⚠️ IMPORTANTE: Configurar el tipo ANTES de agregar a la escena
	# y usar asignación directa si es posible
	if enemy.has_method("set_enemy_type"):
		# Primero configurar el tipo
		enemy.set_enemy_type(enemy_type_to_spawn)
	elif enemy.has_method("set_type"):
		enemy.set_type(enemy_type_to_spawn)
	elif "enemy_type" in enemy:
		# Asignación directa de propiedad
		enemy.enemy_type = enemy_type_to_spawn
	
	# Ahora sí agregar a la escena
	get_parent().add_child(enemy)
	
	# Conectar señales (usar call_deferred para evitar errores)
	if enemy.has_signal("killed"):
		enemy.killed.connect(_on_enemy_killed.bind(enemy))
	
	if enemy.has_signal("died"):
		enemy.died.connect(_on_enemy_died.bind(enemy))
	
	# Conectar al player para experiencia
	var player = get_tree().get_first_node_in_group("Player")
	if player and enemy.has_signal("killed"):
		if not enemy.killed.is_connected(player._on_any_enemy_killed):
			enemy.killed.connect(player._on_any_enemy_killed.bind(enemy))
	
	# Asignar target
	if target:
		enemy.target = target
	
	# Generar posición
	var offset = _get_spawn_offset()
	enemy.global_position = global_position + offset
	
	# Configurar rotación
	if look_at_target and target:
		enemy.look_at(target.global_position)
		enemy.rotate_y(randf_range(-0.2, 0.2))
	elif random_y_rotation:
		enemy.rotate_y(randf_range(0, 2 * PI))
	
	spawned_enemies.append(enemy)
	current_enemy_types[enemy_type_to_spawn] = current_enemy_types.get(enemy_type_to_spawn, 0) + 1
	
	print("✅ Enemigo spawneado - Tipo: ", enemy_type_to_spawn, 
		  " | Posición: ", enemy.global_position,
		  " | Total: ", spawned_enemies.size(), "/", max_enemies)
func _get_spawn_offset() -> Vector3:
	var random_direction = Vector3(
		randf_range(-1.0, 1.0),
		0,
		randf_range(-1.0, 1.0)
	).normalized()
	
	var random_distance = randf_range(0.5, spawn_radius)
	var offset = random_direction * random_distance
	
	if max_height > min_height:
		offset.y = randf_range(min_height, max_height)
	
	return offset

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
	
	if wave_number >= 4 and wave_number <= 7:
		var special_chance = 0.4 + (wave_number * 0.05)
		if randf() < special_chance:
			var weighted_types = ["sniper", "stalker", "medic"]
			return weighted_types[randi() % weighted_types.size()]
	
	if wave_number >= 8:
		var elite_chance = 0.6
		if randf() < elite_chance:
			var elite_types = ["tank", "technician"]
			return elite_types[randi() % elite_types.size()]
	
	return select_balanced_type()

func select_combo():
	var available_combos = []
	var combo_weights = []
	
	for combo in enemy_combos:
		if spawned_enemies.size() + combo["types"].size() <= max_enemies:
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
	print("🎯 Spawneando combo: ", combo["types"])
	
	for enemy_type in combo["types"]:
		if spawned_enemies.size() >= max_enemies:
			break
		
		await get_tree().create_timer(0.3).timeout
		
		var enemy = enemy_scene.instantiate()
		get_parent().add_child(enemy)
		
		if enemy.has_method("set_enemy_type"):
			enemy.call_deferred("set_enemy_type", enemy_type)
		
		if enemy.has_signal("killed"):
			enemy.killed.connect(_on_enemy_killed.bind(enemy))
		
		if enemy.has_signal("died"):
			enemy.died.connect(_on_enemy_died.bind(enemy))
		
		if target:
			enemy.target = target
		
		var offset = _get_spawn_offset()
		enemy.global_position = global_position + offset
		
		if look_at_target and target:
			enemy.look_at(target.global_position)
			enemy.rotate_y(randf_range(-0.2, 0.2))
		elif random_y_rotation:
			enemy.rotate_y(randf_range(0, 2 * PI))
		
		spawned_enemies.append(enemy)
		current_enemy_types[enemy_type] = current_enemy_types.get(enemy_type, 0) + 1
		
		print("   → Spawneado: ", enemy_type)

func set_wave(wave_num: int):
	wave_number = wave_num
	spawn_interval = max(2.0, 10.0 - (wave_number * 0.5))
	max_enemies = min(15, 3 + (wave_number * 2))
	drop_chance = min(0.8, 0.3 + (wave_number * 0.05))
	
	print("🌊 Oleada ", wave_number, " configurada")

func _on_enemy_killed(experience: int, enemy: BaseEnemy):
	if randf() <= drop_chance and ammo_drop_scene:
		spawn_ammo_drop(enemy.global_position)

func _on_enemy_died(enemy: BaseEnemy):
	var index = spawned_enemies.find(enemy)
	if index != -1:
		spawned_enemies.remove_at(index)
	
	if enemy.has_method("get_enemy_type"):
		var enemy_type = enemy.get_enemy_type()
		if enemy_type in current_enemy_types:
			current_enemy_types[enemy_type] = max(0, current_enemy_types[enemy_type] - 1)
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
	print("--- Tipos activos ---")
	for type in current_enemy_types:
		if current_enemy_types[type] > 0:
			print("  ", type, ": ", current_enemy_types[type])
	print("=====================")

func _input(event):
	if event.is_action_pressed("ui_accept"):
		print_debug_info()
	
	if event.is_action_pressed("ui_page_up"):
		spawn_enemy()
