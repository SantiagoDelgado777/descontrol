extends Node3D



signal object_spawned(object_instance: Node3D, object_type: String, position: Vector3)
signal object_removed(object_instance: Node3D)
signal batch_spawn_completed(objects_spawned: int)
signal generation_progress(progress: float, stage: String)
signal map_ready(ground_height: float, map_center: Vector3)

enum MapShape {
	TRIANGLE, SQUARE, CIRCLE, CROSS, PLUS, L_SHAPE, T_SHAPE, RANDOM
}

enum TileType {
	EMPTY, ROOM_FLOOR, CORRIDOR_FLOOR, BORDER, WALL, PORTAL
}

enum ObjectLayer {
	GROUND, DECORATION, STRUCTURE
}

@export var map_shape: MapShape = MapShape.TRIANGLE
@export var map_width: int = 60
@export var map_height: int = 60
@export var min_room_size: int = 12
@export var max_room_size: int = 20
@export var num_rooms: int = 10
@export var hallway_width: int = 5
@export var tile_size: float = 2.5
@export var enable_debug: bool = false
@export var enable_performance_monitor: bool = false
@export var use_gradual_generation: bool = true
@export var tiles_per_frame: int = 30

@export var floor_tile: PackedScene = preload("res://Resource/scenes/objects/floor_tile.tscn")
@export var corridor_tile: PackedScene = preload("res://Resource/scenes/objects/corridor_tile.tscn")
@export var wall_tile: PackedScene = preload("res://Resource/scenes/objects/wall_tile.tscn")
@export var border_objects: Array[String] = ["building_small", "building_medium", "tower", "pillar", "shrine"]
@export var portal_tile: PackedScene = preload("res://Resource/scenes/objects/portal_tile.tscn")
@export var spawn_point_scene: PackedScene = preload("res://Resource/scripts/spawner.tscn")
@export var spawn_points_per_map: int = 1

@export var object_prefabs: Dictionary = {
	"altar": preload("res://Resource/scenes/objects/altar.tscn"),
	"barrel": preload("res://Resource/scenes/objects/barrel.tscn"),
	"building_large": preload("res://Resource/scenes/objects/building_large.tscn"),
	"building_medium": preload("res://Resource/scenes/objects/building_medium.tscn"),
	"building_small": preload("res://Resource/scenes/objects/building_small.tscn"),
	"chest": preload("res://Resource/scenes/objects/chest.tscn"),
	"crate": preload("res://Resource/scenes/objects/crate.tscn"),
	"crystal": preload("res://Resource/scenes/objects/crystal.tscn"),
	"pillar": preload("res://Resource/scenes/objects/pillar.tscn"),
	"shrine": preload("res://Resource/scenes/objects/shrine.tscn"),
	"torch": preload("res://Resource/scenes/objects/torch.tscn"),
	"tower": preload("res://Resource/scenes/objects/tower.tscn"),
}

@export var objects_per_cycle: Dictionary = {
	1: 20, 2: 30, 3: 40, 4: 50, 5: 60
}

var pool_hide_position: Vector3 = Vector3(0, -50, 0)
var tile_pools: Dictionary = {}
var max_pool_size: int = 250
var spawned_objects: Array = []
var spawned_tiles: Array = []
var occupied_positions: Array = []
var rooms: Array = []
var corridors: Array = []
var tile_map: Dictionary = {}
var base_ground_height: float = 0.0
var current_cycle: int = 1
var generation_cancelled: bool = false
var performance_data: Dictionary = {
	"generation_time": 0.0,
	"total_tiles": 0,
	"total_objects": 0,
	"fps": 0,
	"memory_mb": 0
}

var backup_tiles: Array = []
var backup_objects: Array = []
var backup_occupied: Array = []
var backup_rooms: Array = []
var backup_corridors: Array = []

var object_grid: Dictionary = {}
var grid_cell_size: float = 3.0
var layer_occupancy: Dictionary = {
	ObjectLayer.GROUND: {},
	ObjectLayer.DECORATION: {},
	ObjectLayer.STRUCTURE: {}
}

var object_radii: Dictionary = {
	"barrel": 1.0,
	"crate": 1.0,
	"torch": 0.8,
	"pillar": 1.2,
	"altar": 1.5,
	"chest": 1.3,
	"crystal": 1.2,
	"shrine": 1.5,
	"building_small": 2.0,
	"building_medium": 2.5,
	"building_large": 3.0,
	"tower": 2.2
}

func _ready():
	add_to_group("ObjectSpawner")
	_initialize_pools()
	if enable_debug:
		print("🎲 ObjectSpawner ULTRA OPTIMIZADO inicializado")
		_check_prefabs()
	
	if enable_performance_monitor:
		set_process(true)

func _initialize_pools():
	_initialize_pool("floor", floor_tile, 150)
	_initialize_pool("corridor", corridor_tile, 80)
	_initialize_pool("wall", wall_tile, 100)
	_initialize_pool("portal", portal_tile, 5)
	
	for obj_id in object_prefabs:
		_initialize_pool(obj_id, object_prefabs[obj_id], 15)

func _initialize_pool(pool_id: String, scene: PackedScene, initial_size: int):
	if not scene:
		return
	
	tile_pools[pool_id] = {
		"scene": scene,
		"available": [],
		"in_use": []
	}
	
	for i in range(min(initial_size, max_pool_size)):
		var instance = scene.instantiate()
		instance.visible = false
		instance.position = pool_hide_position
		instance.set_physics_process(false)
		instance.set_process(false)
		add_child(instance)
		tile_pools[pool_id]["available"].append(instance)

func _get_from_pool(pool_id: String, position: Vector3, rotation: Vector3 = Vector3.ZERO) -> Node3D:
	var pool = tile_pools.get(pool_id)
	if not pool:
		return null
	
	var instance: Node3D = null
	
	if not pool["available"].is_empty():
		instance = pool["available"].pop_back()
		instance.visible = true
		instance.set_physics_process(true)
		instance.set_process(true)
	else:
		instance = pool["scene"].instantiate()
		add_child(instance)
	
	instance.global_position = position
	instance.rotation_degrees = rotation
	pool["in_use"].append(instance)
	return instance

func _return_to_pool(pool_id: String, instance: Node3D):
	var pool = tile_pools.get(pool_id)
	if pool and instance in pool["in_use"]:
		pool["in_use"].erase(instance)
		instance.visible = false
		instance.position = pool_hide_position
		instance.set_physics_process(false)
		instance.set_process(false)
		if pool["available"].size() < max_pool_size:
			pool["available"].append(instance)
		else:
			instance.queue_free()

func generate_level_objects(center: Vector3, cycle: int = 1) -> Dictionary:
	var start_time = Time.get_ticks_msec()
	generation_cancelled = false
	
	if enable_debug:
		print("🏗️ Generando nivel - Forma: " + str(map_shape) + " - Ciclo: " + str(cycle))
	
	current_cycle = cycle
	
	_backup_current_map()
	_clear_occupancy_systems()
	
	spawned_tiles.clear()
	spawned_objects.clear()
	occupied_positions.clear()
	rooms.clear()
	corridors.clear()
	tile_map.clear()
	
	base_ground_height = center.y
	
	emit_signal("generation_progress", 0.1, "Construyendo mapa...")
	_build_tile_map()
	
	if generation_cancelled: 
		_restore_backup()
		return _empty_result()
	
	emit_signal("generation_progress", 0.2, "Generando pasillos...")
	_add_random_hallways()
	
	if generation_cancelled:
		_restore_backup()
		return _empty_result()
	
	emit_signal("generation_progress", 0.3, "Añadiendo paredes...")
	_add_walls_to_shape()
	_add_outer_border_walls_optimized()
	
	if generation_cancelled:
		_restore_backup()
		return _empty_result()
	
	emit_signal("generation_progress", 0.4, "Rellenando espacios...")
	_fill_gaps_between_walls_optimized()
	
	if generation_cancelled:
		_restore_backup()
		return _empty_result()
	
	emit_signal("generation_progress", 0.5, "Instanciando tiles...")
	if use_gradual_generation:
		await _instantiate_floors_gradual(center)
	else:
		_instantiate_floors_with_pooling(center)
	
	if generation_cancelled:
		_restore_backup()
		return _empty_result()
	
	emit_signal("generation_progress", 0.8, "Decorando nivel...")
	var objects_spawned = _decorate_shape_optimized(center, cycle)
	_place_border_objects_optimized(center)
	_place_spawn_points(center)
	
	_recycle_backup()
	
	emit_signal("generation_progress", 1.0, "¡Completado!")
	
	var end_time = Time.get_ticks_msec()
	performance_data["generation_time"] = end_time - start_time
	performance_data["total_tiles"] = spawned_tiles.size()
	performance_data["total_objects"] = objects_spawned
	
	var result = {
		"total_spawned": objects_spawned,
		"cycle": cycle,
		"rooms": rooms.size(),
		"corridors": corridors.size(),
		"tiles": spawned_tiles.size(),
		"generation_time_ms": performance_data["generation_time"]
	}
	
	if enable_debug:
		print("✅ Nivel generado:")
		print("   🧱 Tiles: " + str(result["tiles"]))
		print("   📦 Objetos: " + str(result["total_spawned"]))
		print("   ⏱️ Tiempo de generación: " + str(result["generation_time_ms"]) + "ms")
		_print_level_map()
	
	emit_signal("map_ready", base_ground_height, center)
	emit_signal("batch_spawn_completed", objects_spawned)
	return result

func generate_level_objects_sync(center: Vector3, cycle: int = 1) -> Dictionary:
	var start_time = Time.get_ticks_msec()
	generation_cancelled = false
	
	if enable_debug:
		print("🏗️ Generando nivel (Sync) - Forma: " + str(map_shape) + " - Ciclo: " + str(cycle))
	
	current_cycle = cycle
	
	_backup_current_map()
	_clear_occupancy_systems()
	
	spawned_tiles.clear()
	spawned_objects.clear()
	occupied_positions.clear()
	rooms.clear()
	corridors.clear()
	tile_map.clear()
	
	base_ground_height = center.y
	
	_build_tile_map()
	if generation_cancelled: 
		_restore_backup()
		return _empty_result()
	
	_add_random_hallways()
	if generation_cancelled:
		_restore_backup()
		return _empty_result()
	
	_add_walls_to_shape()
	_add_outer_border_walls_optimized()
	if generation_cancelled:
		_restore_backup()
		return _empty_result()
	
	_fill_gaps_between_walls_optimized()
	if generation_cancelled:
		_restore_backup()
		return _empty_result()
	
	_instantiate_floors_with_pooling(center)
	if generation_cancelled:
		_restore_backup()
		return _empty_result()
	
	var objects_spawned = _decorate_shape_optimized(center, cycle)
	_place_border_objects_optimized(center)
	_place_spawn_points(center)
	
	_recycle_backup()
	
	var end_time = Time.get_ticks_msec()
	performance_data["generation_time"] = end_time - start_time
	performance_data["total_tiles"] = spawned_tiles.size()
	performance_data["total_objects"] = objects_spawned
	
	var result = {
		"total_spawned": objects_spawned,
		"cycle": cycle,
		"rooms": rooms.size(),
		"corridors": corridors.size(),
		"tiles": spawned_tiles.size(),
		"generation_time_ms": performance_data["generation_time"]
	}
	
	if enable_debug:
		print("✅ Nivel generado (Sync):")
		print("   🧱 Tiles: " + str(result["tiles"]))
		print("   📦 Objetos: " + str(result["total_spawned"]))
		print("   ⏱️ Tiempo: " + str(result["generation_time_ms"]) + "ms")
		_print_level_map()
	
	emit_signal("map_ready", base_ground_height, center)
	emit_signal("batch_spawn_completed", objects_spawned)
	return result

func _empty_result() -> Dictionary:
	return {"total_spawned": 0, "cycle": current_cycle, "tiles": 0, "cancelled": true}

func _clear_occupancy_systems():
	object_grid.clear()
	for layer in layer_occupancy:
		layer_occupancy[layer].clear()

func _get_grid_key(position: Vector3) -> Vector2:
	return Vector2(
		floor(position.x / grid_cell_size),
		floor(position.z / grid_cell_size)
	)

func _can_place_object_layer(position: Vector3, object_type: String, layer: ObjectLayer) -> bool:
	var radius = object_radii.get(object_type, 1.5)
	var layer_dict = layer_occupancy[layer]
	
	for occupied_pos in layer_dict.values():
		if occupied_pos.distance_to(position) < (radius + 1.5):
			return false
	
	if layer == ObjectLayer.DECORATION:
		for occupied_pos in layer_occupancy[ObjectLayer.STRUCTURE].values():
			if occupied_pos.distance_to(position) < (radius + 1.0):
				return false
	
	var grid_key = _get_grid_key(position)
	var check_radius = ceil(radius / grid_cell_size)
	
	for dx in range(-check_radius, check_radius + 1):
		for dz in range(-check_radius, check_radius + 1):
			var check_key = Vector2(grid_key.x + dx, grid_key.y + dz)
			if object_grid.has(check_key):
				var other_pos = object_grid[check_key]
				if other_pos.distance_to(position) < (radius + 1.5):
					return false
	
	for tile in spawned_tiles:
		if is_instance_valid(tile):
			var tile_pos = tile.global_position
			if tile_pos.distance_to(position) < (radius + 0.5):
				if tile.is_in_group("LevelTile"):
					var script = tile.get_script()
					if script and script.resource_path.contains("wall"):
						return false
	
	return true

func _instantiate_object_with_layer(object_id: String, position: Vector3, rotation: Vector3, layer: ObjectLayer) -> Node3D:
	if not _can_place_object_layer(position, object_id, layer):
		return null
	
	var instance = _get_from_pool(object_id, position, rotation)
	if not instance:
		return null
	
	instance.set_meta("spawner_id", object_id)
	instance.set_meta("object_layer", layer)
	instance.add_to_group("LevelObject")
	
	var grid_key = _get_grid_key(position)
	object_grid[grid_key] = position
	
	layer_occupancy[layer][instance.get_instance_id()] = position
	
	_register_occupied_position(position)
	spawned_objects.append(instance)
	
	emit_signal("object_spawned", instance, object_id, position)
	return instance

func _backup_current_map():
	backup_tiles = spawned_tiles.duplicate()
	backup_objects = spawned_objects.duplicate()
	backup_occupied = occupied_positions.duplicate()
	backup_rooms = rooms.duplicate()
	backup_corridors = corridors.duplicate()

func _recycle_backup():
	var recycled_tiles = 0
	var recycled_objects = 0
	
	for tile in backup_tiles:
		if is_instance_valid(tile):
			var pool_id = ""
			if tile.is_in_group("LevelTile"):
				var script_path = tile.get_script().resource_path if tile.get_script() else ""
				if script_path.contains("floor"):
					pool_id = "floor"
				elif script_path.contains("corridor"):
					pool_id = "corridor"
				elif script_path.contains("wall"):
					pool_id = "wall"
				elif script_path.contains("portal"):
					pool_id = "portal"
			
			if pool_id != "":
				_return_to_pool(pool_id, tile)
				recycled_tiles += 1
			else:
				tile.queue_free()
	
	for obj in backup_objects:
		if is_instance_valid(obj) and obj.has_meta("spawner_id"):
			var obj_type = obj.get_meta("spawner_id")
			_return_to_pool(obj_type, obj)
			recycled_objects += 1
		elif is_instance_valid(obj):
			obj.queue_free()
	
	backup_tiles.clear()
	backup_objects.clear()
	backup_occupied.clear()
	backup_rooms.clear()
	backup_corridors.clear()

func _restore_backup():
	for tile in spawned_tiles:
		if is_instance_valid(tile):
			tile.queue_free()
	for obj in spawned_objects:
		if is_instance_valid(obj):
			obj.queue_free()
	
	spawned_tiles = backup_tiles
	spawned_objects = backup_objects
	occupied_positions = backup_occupied
	rooms = backup_rooms
	corridors = backup_corridors
	
	backup_tiles.clear()
	backup_objects.clear()
	backup_occupied.clear()
	backup_rooms.clear()
	backup_corridors.clear()

func _fill_gaps_between_walls_optimized():
	var filled_positions = []
	var gaps_found = true
	var max_iterations = 3
	var iteration = 0
	
	var min_x = map_width
	var max_x = 0
	var min_y = map_height
	var max_y = 0
	
	for pos in tile_map:
		if tile_map[pos] == TileType.ROOM_FLOOR or tile_map[pos] == TileType.WALL:
			min_x = min(min_x, pos.x)
			max_x = max(max_x, pos.x)
			min_y = min(min_y, pos.y)
			max_y = max(max_y, pos.y)
	
	var scan_start_x = max(0, min_x - 3)
	var scan_end_x = min(map_width, max_x + 4)
	var scan_start_y = max(0, min_y - 3)
	var scan_end_y = min(map_height, max_y + 4)
	
	while gaps_found and iteration < max_iterations:
		gaps_found = false
		filled_positions.clear()
		
		for x in range(scan_start_x, scan_end_x):
			for y in range(scan_start_y, scan_end_y):
				var pos = Vector2(x, y)
				if tile_map.has(pos):
					continue
				
				var wall_neighbors = 0
				var floor_neighbors = 0
				
				for dir in [Vector2(1,0), Vector2(-1,0), Vector2(0,1), Vector2(0,-1)]:
					var neighbor = pos + dir
					if _is_in_bounds(neighbor) and tile_map.has(neighbor):
						match tile_map[neighbor]:
							TileType.WALL:
								wall_neighbors += 1
							TileType.ROOM_FLOOR, TileType.CORRIDOR_FLOOR:
								floor_neighbors += 1
				
				if wall_neighbors + floor_neighbors >= 3:
					if floor_neighbors >= 2:
						tile_map[pos] = TileType.ROOM_FLOOR
						filled_positions.append(pos)
						gaps_found = true
					elif wall_neighbors >= 2:
						tile_map[pos] = TileType.WALL
						filled_positions.append(pos)
						gaps_found = true
		
		iteration += 1

func _add_outer_border_walls_optimized():
	var min_x = map_width
	var max_x = 0
	var min_y = map_height
	var max_y = 0
	
	for pos in tile_map:
		if tile_map[pos] == TileType.ROOM_FLOOR or tile_map[pos] == TileType.CORRIDOR_FLOOR:
			min_x = min(min_x, pos.x)
			max_x = max(max_x, pos.x)
			min_y = min(min_y, pos.y)
			max_y = max(max_y, pos.y)
	
	if min_x > max_x or min_y > max_y:
		return
	
	var border_expansion = 2
	
	for x in range(min_x - border_expansion, max_x + border_expansion + 1):
		for y in [min_y - border_expansion, max_y + border_expansion]:
			var pos = Vector2(x, y)
			if _is_in_bounds(pos) and not tile_map.has(pos):
				tile_map[pos] = TileType.WALL
		
		if x == min_x - border_expansion or x == max_x + border_expansion:
			for y in range(min_y - border_expansion + 1, max_y + border_expansion):
				var pos = Vector2(x, y)
				if _is_in_bounds(pos) and not tile_map.has(pos):
					tile_map[pos] = TileType.WALL

func _instantiate_floors_gradual(center: Vector3):
	base_ground_height = center.y
	var tiles_to_instantiate = []
	
	for pos in tile_map:
		tiles_to_instantiate.append(pos)
	
	if tiles_to_instantiate.is_empty():
		return
	
	tiles_to_instantiate.shuffle()
	await _instantiate_next_batch(tiles_to_instantiate, center, 0, tiles_per_frame)

func _instantiate_next_batch(positions: Array, center: Vector3, start_index: int, batch_size: int):
	if generation_cancelled:
		return
	
	# 🔥 VERIFICAR QUE EL NODO SIGUE EN EL ÁRBOL
	if not is_inside_tree():
		print("⚠️ ObjectSpawner: Nodo fuera del árbol, cancelando generación")
		generation_cancelled = true
		return
	
	var tree = get_tree()
	if not tree:
		print("⚠️ ObjectSpawner: get_tree() es null, cancelando generación")
		generation_cancelled = true
		return
	
	var end_index = min(start_index + batch_size, positions.size())
	
	for i in range(start_index, end_index):
		# Verificar nuevamente en cada iteración
		if generation_cancelled or not is_inside_tree():
			return
			
		var pos = positions[i]
		var tile_type = tile_map[pos]
		var world_x = center.x + (pos.x - map_width/2) * tile_size
		var world_z = center.z + (pos.y - map_height/2) * tile_size
		var world_pos = Vector3(world_x, base_ground_height, world_z)
		
		var tile: Node3D = null
		var pool_id = ""
		
		match tile_type:
			TileType.ROOM_FLOOR:
				pool_id = "floor"
				tile = _get_from_pool(pool_id, world_pos)
			TileType.CORRIDOR_FLOOR:
				pool_id = "corridor"
				tile = _get_from_pool(pool_id, world_pos)
			TileType.WALL:
				pool_id = "wall"
				tile = _get_from_pool(pool_id, world_pos)
			TileType.PORTAL:
				pool_id = "portal"
				tile = _get_from_pool(pool_id, world_pos)
		
		if tile:
			tile.add_to_group("LevelTile")
			spawned_tiles.append(tile)
		
		if i % max(1, positions.size() / 10) == 0:
			var progress = 0.5 + (float(i) / positions.size()) * 0.3
			emit_signal("generation_progress", progress, "Construyendo nivel...")
	
	if end_index < positions.size() and not generation_cancelled:
		# 🔥 VERIFICAR ANTES DEL AWAIT
		if not is_inside_tree() or not get_tree():
			print("⚠️ ObjectSpawner: Perdido contexto antes del await")
			generation_cancelled = true
			return
		
		# 🔥 IMPORTANTE: Usar un timer en lugar de process_frame cuando el juego está pausado
		# Esto es más seguro porque no depende del frame del juego
		await get_tree().create_timer(0.016).timeout
		
		# 🔥 VERIFICAR DESPUÉS DEL AWAIT
		if not is_inside_tree() or generation_cancelled:
			return
		
		await _instantiate_next_batch(positions, center, end_index, batch_size)

func _instantiate_floors_with_pooling(center: Vector3):
	base_ground_height = center.y
	
	for pos in tile_map:
		var tile_type = tile_map[pos]
		var world_x = center.x + (pos.x - map_width/2) * tile_size
		var world_z = center.z + (pos.y - map_height/2) * tile_size
		var world_pos = Vector3(world_x, base_ground_height, world_z)
		
		var tile: Node3D = null
		var pool_id = ""
		
		match tile_type:
			TileType.ROOM_FLOOR:
				pool_id = "floor"
				tile = _get_from_pool(pool_id, world_pos)
			TileType.CORRIDOR_FLOOR:
				pool_id = "corridor"
				tile = _get_from_pool(pool_id, world_pos)
			TileType.WALL:
				pool_id = "wall"
				tile = _get_from_pool(pool_id, world_pos)
			TileType.PORTAL:
				pool_id = "portal"
				tile = _get_from_pool(pool_id, world_pos)
		
		if tile:
			tile.add_to_group("LevelTile")
			spawned_tiles.append(tile)

func _decorate_shape_optimized(center: Vector3, cycle: int) -> int:
	var total_objects = 0
	var target_count = objects_per_cycle.get(cycle, 30)
	
	# 🔥 VERIFICAR SI HAY QUE INSTANCIAR TIENDAS
	var wave_manager = get_tree().get_first_node_in_group("WaveManager")
	var skip_shops = false
	if wave_manager:
		# Si la wave 5 está activa o próxima, no instanciar tiendas permanentes
		if wave_manager.current_wave >= 4:
			skip_shops = true
			print("⚠️ [ObjectSpawner] Wave ", wave_manager.current_wave, " activa - Omitiendo tiendas permanentes")
	
	# Estructuras (building_small, etc.) - SIN tiendas si skip_shops es true
	var structure_types = ["building_small", "building_medium", "building_large", "tower"]
	if skip_shops:
		structure_types = ["building_small", "building_medium", "building_large"]  # Excluir tower que podría tener tienda
	
	var structures_placed = _place_objects_by_category(center, structure_types, 
													   int(target_count * 0.2), ObjectLayer.STRUCTURE)
	total_objects += structures_placed
	
	# Decoraciones - normal
	var decorations_placed = _place_objects_by_category(center, ["altar", "shrine", "chest", "pillar"], 
													   int(target_count * 0.4), ObjectLayer.DECORATION)
	total_objects += decorations_placed
	
	# Objetos de suelo - normal
	var ground_placed = _place_objects_by_category(center, ["barrel", "crate", "torch", "crystal"], 
												  int(target_count * 0.4), ObjectLayer.GROUND)
	total_objects += ground_placed
	
	return total_objects

func _place_objects_by_category(center: Vector3, object_types: Array, max_count: int, layer: ObjectLayer) -> int:
	var placed = 0
	var attempts = 0
	var max_attempts = max_count * 5
	
	var floor_positions = []
	for pos in tile_map:
		if tile_map[pos] == TileType.ROOM_FLOOR:
			floor_positions.append(pos)
	
	if floor_positions.is_empty():
		return 0
	
	floor_positions.shuffle()
	
	while placed < max_count and attempts < max_attempts:
		var random_pos = floor_positions[randi() % floor_positions.size()]
		var world_x = center.x + (random_pos.x - map_width/2) * tile_size
		var world_z = center.z + (random_pos.y - map_height/2) * tile_size
		var obj_pos = Vector3(world_x, base_ground_height, world_z)
		
		obj_pos.x += randf_range(-0.5, 0.5)
		obj_pos.z += randf_range(-0.5, 0.5)
		
		var obj_type = object_types[randi() % object_types.size()]
		var rotation = Vector3(0, randi_range(0, 360), 0)
		
		var instance = _instantiate_object_with_layer(obj_type, obj_pos, rotation, layer)
		if instance:
			placed += 1
		
		attempts += 1
	
	return placed

func _place_border_objects_optimized(center: Vector3):
	var border_positions = []
	
	for pos in tile_map:
		if tile_map[pos] == TileType.BORDER:
			border_positions.append(pos)
	
	if border_positions.is_empty():
		return
	
	var target_border_objects = min(40, border_positions.size() / 3)
	var placed = 0
	var attempts = 0
	var base_y = base_ground_height
	
	border_positions.shuffle()
	
	while placed < target_border_objects and attempts < target_border_objects * 2:
		var random_pos = border_positions[randi() % border_positions.size()]
		
		var world_x = center.x + (random_pos.x - map_width/2) * tile_size
		var world_z = center.z + (random_pos.y - map_height/2) * tile_size
		var world_pos = Vector3(world_x, base_y, world_z)
		
		if not _is_position_occupied(world_pos):
			var obj_type = border_objects[randi() % border_objects.size()]
			var rotation = Vector3(0, randi_range(0, 360), 0)
			
			if _instantiate_object_optimized(obj_type, world_pos, rotation):
				placed += 1
		
		attempts += 1

func _place_spawn_points(center: Vector3):
	if not spawn_point_scene:
		return
	
	var valid_positions = []
	for pos in tile_map:
		if tile_map[pos] == TileType.ROOM_FLOOR:
			valid_positions.append(pos)
	
	if valid_positions.is_empty():
		for pos in tile_map:
			if tile_map[pos] == TileType.CORRIDOR_FLOOR:
				valid_positions.append(pos)
	
	if valid_positions.is_empty():
		return
	
	valid_positions.shuffle()
	var placed = 0
	var base_y = base_ground_height
	
	for i in range(min(spawn_points_per_map, valid_positions.size())):
		var pos = valid_positions[i]
		var world_x = center.x + (pos.x - map_width/2) * tile_size
		var world_z = center.z + (pos.y - map_height/2) * tile_size
		var spawn_pos = Vector3(world_x, base_y, world_z)
		
		if not _is_position_occupied(spawn_pos):
			var instance = spawn_point_scene.instantiate()
			instance.global_position = spawn_pos
			add_child(instance)
			instance.set_meta("spawner_id", "spawn_point")
			instance.add_to_group("LevelObject")
			spawned_objects.append(instance)
			_register_occupied_position(spawn_pos)
			placed += 1

func clear_all_objects():
	generation_cancelled = true
	
	_recycle_backup()
	_clear_occupancy_systems()
	
	for obj in spawned_objects:
		if is_instance_valid(obj) and obj.has_meta("spawner_id"):
			var obj_type = obj.get_meta("spawner_id")
			_return_to_pool(obj_type, obj)
	
	for tile in spawned_tiles:
		var pool_id = ""
		if tile.is_in_group("LevelTile"):
			var script_path = tile.get_script().resource_path if tile.get_script() else ""
			if script_path.contains("floor"):
				pool_id = "floor"
			elif script_path.contains("corridor"):
				pool_id = "corridor"
			elif script_path.contains("wall"):
				pool_id = "wall"
			elif script_path.contains("portal"):
				pool_id = "portal"
		
		if pool_id != "":
			_return_to_pool(pool_id, tile)
		elif is_instance_valid(tile):
			tile.queue_free()
	
	spawned_objects.clear()
	spawned_tiles.clear()
	occupied_positions.clear()
	rooms.clear()
	corridors.clear()
	tile_map.clear()
	base_ground_height = 0.0
	generation_cancelled = false

func _add_random_hallways():
	var hallways_count = randi_range(4, 18)
	var placed = 0
	
	for i in range(hallways_count * 3):
		if placed >= hallways_count:
			break
			
		var start_pos = _find_edge_position()
		if start_pos == Vector2(-1, -1):
			continue
		
		var direction = Vector2.ZERO
		match randi() % 4:
			0: direction = Vector2(1, 0)
			1: direction = Vector2(-1, 0)
			2: direction = Vector2(0, 1)
			3: direction = Vector2(0, -1)
		
		var length = randi_range(8, 18)
		var current = start_pos
		var new_hallway_tiles = []
		var hallways_created = false
		var last_valid_position = start_pos
		
		for step in range(length):
			current += direction
			if _is_in_bounds(current):
				if not tile_map.has(current):
					new_hallway_tiles.append(current)
					last_valid_position = current
					hallways_created = true
				elif tile_map[current] == TileType.ROOM_FLOOR:
					break
				else:
					break
		
		if hallways_created and new_hallway_tiles.size() >= 5:
			for tile_pos in new_hallway_tiles:
				tile_map[tile_pos] = TileType.CORRIDOR_FLOOR
			
			var portal_pos = last_valid_position + direction
			if _is_in_bounds(portal_pos):
				if not tile_map.has(portal_pos) or tile_map[portal_pos] == TileType.EMPTY:
					tile_map[portal_pos] = TileType.PORTAL
			
			placed += 1

func _find_edge_position() -> Vector2:
	var edge_positions = []
	
	for pos in tile_map:
		if tile_map[pos] == TileType.ROOM_FLOOR:
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var neighbor = pos + Vector2(dx, dy)
					if not tile_map.has(neighbor) and _is_in_bounds(neighbor):
						edge_positions.append(pos)
						break
	
	if edge_positions.is_empty():
		return Vector2(-1, -1)
	
	return edge_positions[randi() % edge_positions.size()]

func _build_tile_map():
	tile_map.clear()
	
	var shapes = [MapShape.CIRCLE, MapShape.SQUARE]
	var selected = shapes[randi() % shapes.size()]
	
	match selected:
		MapShape.CIRCLE:
			_draw_circle(Vector2(map_width/2, map_height/2), 30)
		MapShape.SQUARE:
			_draw_square(Vector2(map_width/2, map_height/2), 40)

func _draw_triangle(center: Vector2, size: int):
	for y in range(size):
		var half_width = size - y
		for x in range(-half_width, half_width + 1):
			var pos = center + Vector2(x, y)
			if _is_in_bounds(pos):
				tile_map[pos] = TileType.ROOM_FLOOR

func _draw_square(center: Vector2, size: int):
	var half = size / 2
	for x in range(-half, half + 1):
		for y in range(-half, half + 1):
			var pos = center + Vector2(x, y)
			if _is_in_bounds(pos):
				tile_map[pos] = TileType.ROOM_FLOOR

func _draw_circle(center: Vector2, radius: int):
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			if x*x + y*y <= radius*radius:
				var pos = center + Vector2(x, y)
				if _is_in_bounds(pos):
					tile_map[pos] = TileType.ROOM_FLOOR

func _draw_cross(center: Vector2, length: int):
	for x in range(-length, length + 1):
		var pos = center + Vector2(x, 0)
		if _is_in_bounds(pos):
			tile_map[pos] = TileType.ROOM_FLOOR
	for y in range(-length, length + 1):
		var pos = center + Vector2(0, y)
		if _is_in_bounds(pos):
			tile_map[pos] = TileType.ROOM_FLOOR

func _draw_plus(center: Vector2, size: int):
	for x in range(-size, size + 1):
		for dx in range(-1, 2):
			var pos = center + Vector2(x, dx)
			if _is_in_bounds(pos):
				tile_map[pos] = TileType.ROOM_FLOOR
	for y in range(-size, size + 1):
		for dy in range(-1, 2):
			var pos = center + Vector2(dy, y)
			if _is_in_bounds(pos):
				tile_map[pos] = TileType.ROOM_FLOOR

func _draw_l_shape(center: Vector2, size: int):
	for x in range(size):
		var pos = center + Vector2(x, 0)
		if _is_in_bounds(pos):
			tile_map[pos] = TileType.ROOM_FLOOR
	for y in range(size):
		var pos = center + Vector2(0, y)
		if _is_in_bounds(pos):
			tile_map[pos] = TileType.ROOM_FLOOR

func _draw_t_shape(center: Vector2, size: int):
	for x in range(-size, size + 1):
		var pos = center + Vector2(x, -size/2)
		if _is_in_bounds(pos):
			tile_map[pos] = TileType.ROOM_FLOOR
	for y in range(-size/2, size + 1):
		var pos = center + Vector2(0, y)
		if _is_in_bounds(pos):
			tile_map[pos] = TileType.ROOM_FLOOR

func _draw_random_shape(center: Vector2):
	var shapes = [MapShape.TRIANGLE, MapShape.SQUARE, MapShape.CIRCLE, MapShape.CROSS, MapShape.PLUS]
	var selected = shapes[randi() % shapes.size()]
	
	match selected:
		MapShape.TRIANGLE:
			_draw_triangle(center, randi_range(25, 50))
		MapShape.SQUARE:
			_draw_square(center, randi_range(25, 60))
		MapShape.CIRCLE:
			_draw_circle(center, randi_range(20, 40))
		MapShape.CROSS:
			_draw_cross(center, randi_range(30, 60))
		MapShape.PLUS:
			_draw_plus(center, randi_range(25, 50))

func _add_walls_to_shape():
	var wall_positions = []
	
	for pos in tile_map:
		if tile_map[pos] == TileType.ROOM_FLOOR or tile_map[pos] == TileType.CORRIDOR_FLOOR:
			for dir in [Vector2(1,0), Vector2(-1,0), Vector2(0,1), Vector2(0,-1)]:
				var neighbor = pos + dir
				if not tile_map.has(neighbor) or tile_map[neighbor] == TileType.EMPTY:
					wall_positions.append(neighbor)
	
	for wall_pos in wall_positions:
		if _is_in_bounds(wall_pos):
			tile_map[wall_pos] = TileType.WALL

func _is_in_bounds(pos: Vector2) -> bool:
	return pos.x >= 0 and pos.x < map_width and pos.y >= 0 and pos.y < map_height

func _get_object_list_for_cycle(cycle: int) -> Array:
	match cycle:
		1: return ["crate", "torch", "pillar", "barrel"]
		2: return ["crate", "torch", "pillar", "barrel", "crystal", "building_small"]
		3: return ["crate", "torch", "pillar", "barrel", "crystal", "chest", "building_medium", "altar"]
		4: return ["chest", "shrine", "tower", "building_large", "crystal", "altar", "pillar", "crate"]
		5: return ["shrine", "chest", "tower", "altar", "crystal", "building_large", "chest", "shrine"]
		_: return ["crate", "torch", "pillar"]

func _is_position_occupied(position: Vector3) -> bool:
	for occupied in occupied_positions:
		if occupied.distance_to(position) < 2.0:
			return true
	return false

func _register_occupied_position(position: Vector3):
	occupied_positions.append(position)

func _instantiate_object_optimized(object_id: String, position: Vector3, rotation: Vector3) -> Node3D:
	if not object_prefabs.has(object_id) or not object_prefabs[object_id]:
		return null
	
	if _is_position_occupied(position):
		return null
	
	var instance = _get_from_pool(object_id, position, rotation)
	if not instance:
		return null
	
	instance.set_meta("spawner_id", object_id)
	instance.add_to_group("LevelObject")
	
	_register_occupied_position(position)
	spawned_objects.append(instance)
	
	emit_signal("object_spawned", instance, object_id, position)
	return instance

func get_spawned_objects() -> Array:
	return spawned_objects

func get_spawn_count() -> int:
	return spawned_objects.size()

func get_current_cycle() -> int:
	return current_cycle

func set_current_cycle(cycle: int):
	current_cycle = clamp(cycle, 1, 5)

func cancel_generation():
	generation_cancelled = true

func _print_level_map():
	print("📊 MAPA DEL NIVEL OPTIMIZADO:")
	print("   █ = Piso  ▒ = Pasillo  ▓ = Pared  ◉ = Portal · = Vacío")
	
	var display_width = min(map_width, 40)
	var display_height = min(map_height, 30)
	var start_x = (map_width - display_width) / 2
	var start_y = (map_height - display_height) / 2
	
	var top_line = "    "
	for x in range(display_width):
		top_line += str((start_x + x) % 10)
	print(top_line)
	
	var separator = "   +" + "-".repeat(display_width) + "+"
	print(separator)
	
	for y in range(display_height):
		var line = ""
		for x in range(display_width):
			var pos = Vector2(start_x + x, start_y + y)
			if tile_map.has(pos):
				match tile_map[pos]:
					TileType.ROOM_FLOOR:
						line += "█"
					TileType.CORRIDOR_FLOOR:
						line += "▒"
					TileType.WALL:
						line += "▓"
					TileType.BORDER:
						line += "░"
					TileType.PORTAL:
						line += "◉"
					_:
						line += "·"
			else:
				line += "·"
		
		var row_num = str(start_y + y)
		if row_num.length() == 1:
			row_num = " " + row_num
		
		print(" " + row_num + "|" + line + "|")
	
	print(separator)

func get_level_statistics(is_peaceful_mode: bool = false) -> Dictionary:
	return {
		"rooms": rooms.size(),
		"corridors": corridors.size(),
		"total_tiles": spawned_tiles.size(),
		"total_objects": spawned_objects.size(),
		"map_size": Vector2(map_width, map_height),
		"cycle_objects": objects_per_cycle,
		"is_peaceful": is_peaceful_mode
	}

func _check_prefabs():
	print("📦 Verificando prefabs:")
	print("   Floor tile: " + str(floor_tile != null))
	print("   Corridor tile: " + str(corridor_tile != null))
	var count = 0
	for key in object_prefabs:
		if object_prefabs[key]:
			count += 1
	print("   Objetos disponibles: " + str(count) + "/" + str(object_prefabs.size()))
	print("   Spawn point: " + str(spawn_point_scene != null))

func _process(delta):
	if enable_performance_monitor:
		performance_data["fps"] = Engine.get_frames_per_second()
		performance_data["memory_mb"] = OS.get_static_memory_usage() / 1024 / 1024

func get_performance_report() -> Dictionary:
	return performance_data.duplicate()

func get_base_ground_height() -> float:
	return base_ground_height

func apply_ultra_low_settings():
	map_width = 40
	map_height = 40
	num_rooms = 5
	objects_per_cycle = {1:10, 2:15, 3:20, 4:25, 5:30}
	tiles_per_frame = 15
	print("⚡ ObjectSpawner aplicó configuración Ultra-Low")
