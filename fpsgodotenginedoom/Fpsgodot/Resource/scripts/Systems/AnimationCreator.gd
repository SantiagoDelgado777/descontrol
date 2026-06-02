extends Node
#class_name SaveSystem

const SAVE_DIR = "user://"
const CHESTS_DIR = "user://chests/"
const SAVE_FILE_PREFIX = "save_"
const AUTOSAVE_FILE = "quicksave.sav"
const SAVE_EXTENSION = ".sav"
const CHEST_FILE_PREFIX = "chest_"
const SAVE_VERSION = "1.3.0"

signal game_saved(slot: int)
signal game_loaded(slot: int)
signal save_deleted(slot: int)
signal chest_data_saved(chest_id: String)
signal chest_data_loaded(chest_id: String)

var is_loading_save: bool = false
var pending_save_data: Dictionary = {}
var initialization_state = "UNINITIALIZED"

# Variable para el slot actual
var current_slot: int = 0

func _ready():
	initialization_state = "INITIALIZING"
	ensure_save_directory()
	ensure_chests_directory()
	initialization_state = "READY"
	print("✅ SaveSystem listo - Slot actual: ", current_slot)

func ensure_save_directory():
	var test_file = FileAccess.open("user://test.tmp", FileAccess.WRITE)
	if test_file:
		test_file.store_string("test")
		test_file.close()
		var dir = DirAccess.open("user://")
		dir.remove("user://test.tmp")

func is_ready() -> bool:
	return initialization_state == "READY"

func get_pending_save_data() -> Dictionary:
	return pending_save_data.duplicate()

func ensure_chests_directory():
	var dir = DirAccess.open("user://")
	if not dir.dir_exists("chests"):
		dir.make_dir("chests")
		print("📁 Creado directorio: chests")

# ===== FUNCIONES ORIGINALES DE COFRES =====

func save_chest_data(chest_id: String, chest_data: Dictionary) -> bool:
	ensure_chests_directory()
	
	var file_path = CHESTS_DIR + CHEST_FILE_PREFIX + chest_id + SAVE_EXTENSION
	
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file:
		var json_string = JSON.stringify(chest_data)
		file.store_string(json_string)
		file.close()
		
		chest_data_saved.emit(chest_id)
		return true
	
	return false

func load_chest_data(chest_id: String) -> Dictionary:
	var file_path = CHESTS_DIR + CHEST_FILE_PREFIX + chest_id + SAVE_EXTENSION
	
	if not FileAccess.file_exists(file_path):
		return {}
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file:
		var content = file.get_as_text()
		file.close()
		
		if content.is_empty():
			return {}
		
		var json = JSON.new()
		var error = json.parse(content)
		if error == OK:
			var chest_data = json.data
			chest_data_loaded.emit(chest_id)
			return chest_data
	
	return {}

func delete_chest_data(chest_id: String) -> bool:
	var file_path = CHESTS_DIR + CHEST_FILE_PREFIX + chest_id + SAVE_EXTENSION
	
	if FileAccess.file_exists(file_path):
		var dir = DirAccess.open(CHESTS_DIR)
		if dir.remove(file_path) == OK:
			return true
	
	return false

func get_all_chest_ids() -> Array:
	var chest_ids = []
	var dir = DirAccess.open(CHESTS_DIR)
	
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.begins_with(CHEST_FILE_PREFIX) and file_name.ends_with(SAVE_EXTENSION):
				var chest_id = file_name.trim_prefix(CHEST_FILE_PREFIX).trim_suffix(SAVE_EXTENSION)
				chest_ids.append(chest_id)
			file_name = dir.get_next()
		dir.list_dir_end()
	
	return chest_ids

func get_chest_info(chest_id: String) -> Dictionary:
	var chest_data = load_chest_data(chest_id)
	var info = {
		"chest_id": chest_id,
		"exists": not chest_data.is_empty(),
		"item_count": 0,
		"max_slots": 0,
		"last_updated": 0,
		"position": Vector3.ZERO
	}
	
	if not chest_data.is_empty():
		var inventory_data = chest_data.get("inventory_data", [])
		info["item_count"] = get_inventory_item_count(inventory_data)
		info["max_slots"] = inventory_data.size()
		info["last_updated"] = chest_data.get("last_updated", 0)
		
		var pos_data = chest_data.get("position", {})
		if pos_data:
			info["position"] = Vector3(pos_data.get("x", 0), pos_data.get("y", 0), pos_data.get("z", 0))
	
	return info

func get_all_chests_info() -> Array:
	var chests_info = []
	var chest_ids = get_all_chest_ids()
	
	for chest_id in chest_ids:
		chests_info.append(get_chest_info(chest_id))
	
	return chests_info

func get_inventory_item_count(inventory_data: Array) -> int:
	var count = 0
	for item in inventory_data:
		if item != -1:
			count += 1
	return count

# ===== FUNCIONES ORIGINALES DE GUARDADO DE PARTIDA =====

func save_game(slot: int = 0) -> bool:
	var player = get_tree().get_first_node_in_group("Player")
	if not player:
		game_saved.emit(slot)
		return false
	
	var weapon_manager = null
	if player.has_node("WeaponManager"):
		weapon_manager = player.weapon_manager
	
	if GLOBAL and GLOBAL.has_method("save_fps_player_state"):
		GLOBAL.save_fps_player_state(player)
	
	var weapon_level_data = {}
	if player.has_method("get_weapon_level_system"):
		var weapon_system = player.get_weapon_level_system()
		if weapon_system and weapon_system.has_method("get_all_weapon_data"):
			weapon_level_data = weapon_system.get_all_weapon_data()
	
	var current_weapon_slots = []
	var current_weapon_ammo = []
	var current_reserve_ammo = {}
	var current_equipped = []
	var player_current_slot = 0
	
	if weapon_manager:
		current_weapon_slots = weapon_manager.weapon_slots.duplicate()
		current_weapon_ammo = weapon_manager.weapon_ammo_by_slot.duplicate()
		current_equipped = weapon_manager.equipped_weapons.duplicate()
		player_current_slot = weapon_manager.current_slot
		
		current_reserve_ammo = {}
		for weapon_type in weapon_manager.reserve_ammo:
			var weapon_type_int = int(weapon_type)
			var ammo_count = int(weapon_manager.reserve_ammo[weapon_type])
			current_reserve_ammo[weapon_type_int] = ammo_count
	else:
		current_weapon_slots = player.weapon_slots.duplicate() if "weapon_slots" in player else [3, null, null, null]
		current_weapon_ammo = player.weapon_ammo_by_slot.duplicate() if "weapon_ammo_by_slot" in player else [12, -1, -1, -1]
		current_equipped = player.equipped_weapons.duplicate() if "equipped_weapons" in player else [3, -1, -1, -1]
		player_current_slot = player.current_slot if "current_slot" in player else 0
		
		if "reserve_ammo" in player:
			current_reserve_ammo = {}
			for weapon_type in player.reserve_ammo:
				var weapon_type_int = int(weapon_type)
				var ammo_count = int(player.reserve_ammo[weapon_type])
				current_reserve_ammo[weapon_type_int] = ammo_count
		else:
			current_reserve_ammo = {3: 60, 4: 24, 5: 90}
	
	var current_inventory = player.player_inventory.duplicate() if "player_inventory" in player else [0, 1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
	
	var player_position = Vector3.ZERO
	var player_rotation = 0.0
	var head_rotation = 0.0
	
	if player and is_instance_valid(player):
		player_position = player.global_position
		player_rotation = player.rotation.y
		if player.has_node("Head"):
			head_rotation = player.head.rotation.x
	
	var player_health = PlayerState.health if PlayerState else 100
	var player_max_health = PlayerState.max_health if PlayerState else 100
	var player_shield = PlayerState.shield if PlayerState else 0
	var player_max_shield = PlayerState.max_shield if PlayerState else 100
	var player_stamina = PlayerState.stamina if PlayerState else 100.0
	var player_max_stamina = PlayerState.max_stamina if PlayerState else 100.0
	
	var save_data = {
		"version": SAVE_VERSION,
		"timestamp": Time.get_unix_time_from_system(),
		"scene": get_tree().current_scene.scene_file_path,
		"player_data": {
			"money": GLOBAL.global_money if GLOBAL else 0,
			"health": player_health,
			"max_health": player_max_health,
			"shield": player_shield,
			"max_shield": player_max_shield,
			"stamina": player_stamina,
			"max_stamina": player_max_stamina,
			"current_slot": player_current_slot,
			"weapon_slots": current_weapon_slots,
			"weapon_ammo_by_slot": current_weapon_ammo,
			"reserve_ammo": current_reserve_ammo,
			"player_inventory": current_inventory,
			"equipped_weapons": current_equipped,
			"position": {
				"x": player_position.x,
				"y": player_position.y,
				"z": player_position.z
			},
			"rotation": player_rotation,
			"head_rotation": head_rotation
		},
		"weapon_level_data": weapon_level_data,
		"global_data": {
			"global_money": GLOBAL.global_money if GLOBAL else 0,
			"ingredientes_stacks": GLOBAL.INGREDIENT_STACKS.duplicate(true) if GLOBAL else {},
			"bucle_earnings": GLOBAL.bucle_earnings.duplicate(true) if GLOBAL else {},
			"fps_player_state": GLOBAL.fps_player_state.duplicate(true) if GLOBAL else {},
			"score": GLOBAL.score if GLOBAL else 0,
			"credits": GLOBAL.credits if GLOBAL else 0,
			"player_lives": GLOBAL.player_lives if GLOBAL else 3,
			"current_level": GLOBAL.current_level if GLOBAL else 1
		},
		"system_data": {
			"current_bucle": BucleManager.bucle_actual if BucleManager else "fps",
			"current_cycle": BucleManager.ciclo_actual if BucleManager else 1,
			"game_time": Time.get_unix_time_from_system()
		}
	}
	
	save_data["chest_data"] = save_all_chests()
	
	var file_path = "user://save_%d.sav" % slot if slot > 0 else "user://quicksave.sav"
	
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file:
		var json_string = JSON.stringify(save_data, "\t")
		file.store_string(json_string)
		file.close()
		
		game_saved.emit(slot)
		return true
	else:
		game_saved.emit(slot)
		return false

func autosave() -> bool:
	return save_game(0)

func save_game_to_slot(slot: int) -> bool:
	if slot < 1 or slot > 3:
		return false
	
	return save_game(slot)

func load_game(slot: int = 0) -> Dictionary:
	var save_data = {}
	var file_path = "user://save_%d.sav" % slot if slot > 0 else "user://quicksave.sav"
	
	if FileAccess.file_exists(file_path):
		var file = FileAccess.open(file_path, FileAccess.READ)
		if file:
			var content = file.get_as_text()
			file.close()
			
			var json = JSON.new()
			var error = json.parse(content)
			if error == OK:
				save_data = json.data
				
				if GLOBAL and GLOBAL.has_method("set_pending_load_data"):
					GLOBAL.set_pending_load_data(save_data)
				
				if save_data.has("global_data"):
					apply_global_data(save_data["global_data"])
	
	return save_data

func load_game_from_slot(slot: int) -> bool:
	if slot < 1 or slot > 3:
		return false
	
	var save_data = load_game(slot)
	if not save_data.is_empty():
		if GLOBAL:
			GLOBAL.set_pending_load_data(save_data)
			GLOBAL.set("is_loading_game", true)
		return true
	
	return false

func has_saved_game(slot: int) -> bool:
	if slot < 1 or slot > 3:
		return false
	
	var file_path = "user://save_%d.sav" % slot
	return FileAccess.file_exists(file_path)

func get_slot_metadata(slot: int) -> Dictionary:
	var metadata = {
		"exists": false,
		"slot": slot,
		"timestamp": 0,
		"level": "",
		"money": 0,
		"health": 0,
		"playtime": 0
	}
	
	var file_path = "user://save_%d.sav" % slot
	if FileAccess.file_exists(file_path):
		var file = FileAccess.open(file_path, FileAccess.READ)
		if file:
			var content = file.get_as_text()
			file.close()
			
			var json = JSON.new()
			var error = json.parse(content)
			if error == OK:
				var data = json.data
				metadata.exists = true
				metadata.timestamp = data.get("timestamp", 0)
				metadata.level = data.get("scene", "").get_file()
				
				var player_data = data.get("player_data", {})
				metadata.money = player_data.get("money", 0)
				metadata.health = player_data.get("health", 0)
	
	return metadata

func load_autosave() -> Dictionary:
	return load_game(0)

func apply_save_data(save_data: Dictionary):
	if save_data.has("global_data"):
		apply_global_data(save_data["global_data"])
	
	if save_data.has("player_data"):
		apply_save_data_to_player(save_data)
	
	if save_data.has("chest_data"):
		restore_chests_data(save_data["chest_data"])

func apply_save_data_directly(save_data: Dictionary, player: Node) -> bool:
	if save_data.is_empty() or not player:
		return false
	
	if save_data.has("player_data"):
		var player_data = save_data["player_data"]
		
		if player_data.has("position"):
			var pos = player_data["position"]
			player.global_position = Vector3(pos.x, pos.y, pos.z)
		
		if player_data.has("rotation"):
			player.rotation.y = player_data["rotation"]
		
		if PlayerState:
			PlayerState.health = player_data.get("health", 100)
			PlayerState.shield = player_data.get("shield", 0)
			PlayerState.money = player_data.get("money", 0)
		
		if player.has_node("WeaponManager"):
			var weapon_manager = player.weapon_manager
			if player_data.has("weapon_slots"):
				weapon_manager.weapon_slots = player_data["weapon_slots"].duplicate()
			if player_data.has("weapon_ammo_by_slot"):
				weapon_manager.weapon_ammo_by_slot = player_data["weapon_ammo_by_slot"].duplicate()
			if player_data.has("reserve_ammo"):
				weapon_manager.reserve_ammo = {}
				for weapon_type in player_data["reserve_ammo"]:
					weapon_manager.reserve_ammo[int(weapon_type)] = int(player_data["reserve_ammo"][weapon_type])
			if player_data.has("current_slot"):
				weapon_manager.current_slot = player_data["current_slot"]
				weapon_manager.switch_weapon(weapon_manager.current_slot)
		
		if player.has_method("force_first_ui_update"):
			player.force_first_ui_update()
		
		return true
	
	return false

func apply_global_data(global_data: Dictionary):
	if not GLOBAL:
		return
	
	if global_data.has("global_money"):
		GLOBAL.set_global_money(global_data["global_money"])
	
	if global_data.has("bucle_states"):
		GLOBAL.bucle_states = global_data["bucle_states"].duplicate(true)
	
	if global_data.has("ingredientes_stacks"):
		GLOBAL.INGREDIENT_STACKS = global_data["ingredientes_stacks"].duplicate(true)
	
	if global_data.has("fps_player_state"):
		GLOBAL.fps_player_state = global_data["fps_player_state"].duplicate(true)
	
	if global_data.has("datos_cocina"):
		GLOBAL.datos_cocina = global_data["datos_cocina"].duplicate(true)
	
	if global_data.has("datos_entrega"):
		GLOBAL.datos_entrega = global_data["datos_entrega"].duplicate(true)
	
	if global_data.has("bucle_earnings"):
		GLOBAL.bucle_earnings = global_data["bucle_earnings"].duplicate(true)

func apply_save_data_to_player(save_data: Dictionary):
	var player = get_tree().get_first_node_in_group("Player")
	
	if not player:
		var timer = get_tree().create_timer(0.1)
		timer.timeout.connect(func(): apply_save_data_to_player(save_data))
		return

	if not save_data.has("player_data"):
		return
	
	var player_data = save_data["player_data"]
	var weapon_manager = player.get_node_or_null("WeaponManager")
	
	if save_data.has("weapon_level_data"):
		var weapon_level_data = save_data["weapon_level_data"]
		if player.has_method("get_weapon_level_system"):
			var weapon_system = player.get_weapon_level_system()
			if weapon_system and weapon_system.has_method("set_all_weapon_data"):
				weapon_system.set_all_weapon_data(weapon_level_data)
	
	if weapon_manager:
		if player_data.has("weapon_slots"):
			weapon_manager.weapon_slots = player_data["weapon_slots"].duplicate()
		if player_data.has("weapon_ammo_by_slot"):
			weapon_manager.weapon_ammo_by_slot = player_data["weapon_ammo_by_slot"].duplicate()
		if player_data.has("reserve_ammo"):
			weapon_manager.reserve_ammo = {}
			for weapon_type in player_data["reserve_ammo"]:
				weapon_manager.reserve_ammo[int(weapon_type)] = int(player_data["reserve_ammo"][weapon_type])
		if player_data.has("current_slot"):
			weapon_manager.current_slot = player_data["current_slot"]
		
		if weapon_manager.has_method("switch_weapon"):
			weapon_manager.switch_weapon(weapon_manager.current_slot)
	
	if PlayerState:
		PlayerState.health = player_data.get("health", 100)
		PlayerState.shield = player_data.get("shield", 0)

	if player_data.has("player_inventory") and "player_inventory" in player:
		player.player_inventory = player_data["player_inventory"].duplicate()
	
	if player_data.has("position"):
		var pos = player_data["position"]
		player.global_position = Vector3(pos["x"], pos["y"], pos["z"])
	
	if player_data.has("rotation"):
		player.rotation.y = player_data["rotation"]

	await get_tree().process_frame
	if player.has_method("update_inventory_ui"): player.update_inventory_ui()
	if player.has_method("update_weapon_ui"): player.update_weapon_ui()

func force_save_after_load(player: Node):
	if GLOBAL and GLOBAL.has_method("save_fps_player_state"):
		GLOBAL.save_fps_player_state(player)

func restore_chests_data(chests_data: Dictionary):
	if chests_data.is_empty():
		return
	
	var chests_restored = 0
	
	for chest_id in chests_data:
		var chest_info = chests_data[chest_id]
		var chest_inventory = chest_info.get("inventory_data", [])
		
		var chest_save_data = {
			"chest_id": chest_id,
			"inventory_data": chest_inventory,
			"position": chest_info.get("position", {}),
			"last_updated": Time.get_unix_time_from_system()
		}
		
		if save_chest_data(chest_id, chest_save_data):
			chests_restored += 1

func save_all_chests() -> Dictionary:
	var chests_data = {}
	var chests = get_tree().get_nodes_in_group("Chest")
	var chests_saved = 0
	
	for chest in chests:
		if chest and is_instance_valid(chest) and chest.has_method("get_chest_info"):
			var chest_info = chest.get_chest_info()
			var chest_id = chest_info.get("chest_id", "")
			
			if chest_id != "":
				var inventory_data = []
				if "inventory_data" in chest:
					inventory_data = chest.inventory_data.duplicate()
				
				chests_data[chest_id] = {
					"position": {
						"x": chest.global_position.x,
						"y": chest.global_position.y,
						"z": chest.global_position.z
					},
					"inventory_data": inventory_data,
					"max_slots": chest_info.get("max_slots", 20),
					"last_updated": Time.get_unix_time_from_system()
				}
				chests_saved += 1
	
	return chests_data

func get_save_path(slot: int) -> String:
	if slot == 0:
		return "user://" + AUTOSAVE_FILE
	else:
		return "user://" + SAVE_FILE_PREFIX + str(slot) + SAVE_EXTENSION

func get_save_info(slot: int) -> Dictionary:
	var file_path = get_save_path(slot)
	var info = {
		"exists": false,
		"slot": slot,
		"timestamp": 0,
		"scene": "",
		"player_data": {},
		"chests_count": 0,
		"is_autosave": false
	}
	
	if FileAccess.file_exists(file_path):
		var save_data = load_game(slot)
		if not save_data.is_empty():
			info["exists"] = true
			info["timestamp"] = save_data.get("timestamp", 0)
			info["scene"] = save_data.get("scene", "Desconocido")
			info["player_data"] = save_data.get("player_data", {})
			info["chests_count"] = save_data.get("chest_data", {}).size()
	
	return info

func get_autosave_info() -> Dictionary:
	var info = get_save_info(0)
	info["is_autosave"] = true
	info["slot"] = -1
	return info

func get_all_saves() -> Array:
	var saves = []
	
	var autosave_info = get_autosave_info()
	if autosave_info["exists"]:
		saves.append(autosave_info)
	
	for slot in range(1, 10):
		var save_info = get_save_info(slot)
		if save_info["exists"]:
			saves.append(save_info)
	
	saves.sort_custom(func(a, b): return a["timestamp"] > b["timestamp"])
	
	return saves

func delete_save(slot: int) -> bool:
	var file_path = get_save_path(slot)
	
	if FileAccess.file_exists(file_path):
		var dir = DirAccess.open("user://")
		if dir.remove(file_path) == OK:
			save_deleted.emit(slot)
			return true
	
	return false

func delete_autosave() -> bool:
	return delete_save(0)

func save_exists(slot: int) -> bool:
	return FileAccess.file_exists(get_save_path(slot))

func autosave_exists() -> bool:
	return save_exists(0)

# ===== FUNCIONES ESTÁTICAS CORREGIDAS (AHORA SON NORMALES) =====

func quick_save():
	save_game(0)
	save_all_chests_static()

func quick_load() -> Dictionary:
	if GLOBAL:
		GLOBAL.current_game_mode = 1 if GLOBAL.GameMode else 1
		GLOBAL.is_game_over = false
	return load_autosave()

func save_to_slot(slot: int) -> bool:
	return save_game(slot)

func load_from_slot(slot: int) -> Dictionary:
	return load_game(slot)

func get_saves_list() -> Array:
	return get_all_saves()

func save_chest_static(chest_id: String, chest_data: Dictionary) -> bool:
	return save_chest_data(chest_id, chest_data)

func load_chest_static(chest_id: String) -> Dictionary:
	return load_chest_data(chest_id)

func get_all_chests_static() -> Array:
	return get_all_chests_info()

func save_all_chests_static() -> int:
	var chests = get_tree().get_nodes_in_group("Chest")
	var chests_saved = 0
	
	for chest in chests:
		if chest and chest.has_method("save_chest_data"):
			var success = chest.save_chest_data()
			if success:
				chests_saved += 1
	
	return chests_saved

func load_all_chests_static() -> int:
	var chests = get_tree().get_nodes_in_group("Chest")
	var chests_loaded = 0
	
	for chest in chests:
		if chest and chest.has_method("load_chest_data"):
			var success = chest.load_chest_data()
			if success:
				chests_loaded += 1
	
	return chests_loaded

func print_save_stats():
	print("=== ESTADÍSTICAS DE GUARDADO ===")
	print("Total partidas guardadas: ", get_save_count())
	
	var saves = get_all_saves()
	for save in saves:
		var slot_info = "Autoguardado" if save.get("is_autosave", false) else "Slot " + str(save["slot"])
		print("  ", slot_info, ": ", format_timestamp(save["timestamp"]), " (", save["chests_count"], " cofres)")
	
	var chests_count = get_all_chest_ids().size()
	print("Total cofres guardados: ", chests_count)
	print("================================")

func format_timestamp(timestamp: int) -> String:
	var datetime = Time.get_datetime_dict_from_unix_time(timestamp)
	return "%02d/%02d/%04d %02d:%02d" % [
		datetime["day"], datetime["month"], datetime["year"],
		datetime["hour"], datetime["minute"]
	]

func get_save_count() -> int:
	var count = 0
	for slot in range(10):
		if save_exists(slot):
			count += 1
	return count

func set_pending_save_data(data: Dictionary):
	pending_save_data = data
	call_deferred("apply_pending_save_data")

func apply_pending_save_data():
	if not pending_save_data.is_empty():
		apply_save_data_to_player(pending_save_data)
		pending_save_data = {}

func load_game_robust(slot: int = 0) -> Dictionary:
	if not is_ready():
		return {}
	
	return load_game(slot)

func save_game_robust(slot: int = 0) -> bool:
	if not is_ready():
		return false
	
	return save_game(slot)

func _resume_after_load():
	var pause_manager = get_tree().get_first_node_in_group("PauseManager")
	if pause_manager and pause_manager.has_method("resume_game"):
		pause_manager.resume_game()

# ===== NUEVAS FUNCIONES PARA SLOTS Y COFRES POR SLOT =====

func set_current_slot(slot: int):
	"""Establece el slot actual para operaciones de guardado/carga"""
	current_slot = slot
	print("🎯 Slot actual establecido: ", slot)

func get_current_slot() -> int:
	"""Obtiene el slot actual"""
	return current_slot

func get_slot_chests_dir(slot: int) -> String:
	"""Obtiene el directorio de cofres para un slot específico"""
	return "user://chests/slot_" + str(slot) + "/"

func ensure_slot_chests_directory(slot: int):
	"""Asegura que existe el directorio de cofres para un slot"""
	var dir = DirAccess.open("user://")
	
	if not dir.dir_exists("chests"):
		dir.make_dir("chests")
	
	var slot_dir = "user://chests/slot_" + str(slot)
	if not dir.dir_exists(slot_dir):
		dir.make_dir(slot_dir)
		print("📁 Creado directorio: ", slot_dir)

func save_chest_data_with_slot(chest_id: String, chest_data: Dictionary, slot: int) -> bool:
	"""Guarda datos de un cofre en el slot especificado"""
	ensure_slot_chests_directory(slot)
	
	var file_path = get_slot_chests_dir(slot) + CHEST_FILE_PREFIX + chest_id + SAVE_EXTENSION
	
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file:
		var json_string = JSON.stringify(chest_data)
		file.store_string(json_string)
		file.close()
		
		chest_data_saved.emit(chest_id)
		return true
	
	return false

func load_chest_data_from_slot(chest_id: String, slot: int) -> Dictionary:
	"""Carga datos de un cofre del slot especificado"""
	var file_path = get_slot_chests_dir(slot) + CHEST_FILE_PREFIX + chest_id + SAVE_EXTENSION
	
	if not FileAccess.file_exists(file_path):
		return {}
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file:
		var content = file.get_as_text()
		file.close()
		
		if content.is_empty():
			return {}
		
		var json = JSON.new()
		var error = json.parse(content)
		if error == OK:
			var chest_data = json.data
			chest_data_loaded.emit(chest_id)
			return chest_data
	
	return {}

func delete_all_chests_for_slot(slot: int) -> bool:
	"""Elimina todos los cofres de un slot"""
	var chests_dir = get_slot_chests_dir(slot)
	var dir = DirAccess.open(chests_dir)
	
	if not dir:
		return false
	
	var deleted_count = 0
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.begins_with(CHEST_FILE_PREFIX) and file_name.ends_with(SAVE_EXTENSION):
			if dir.remove(file_name) == OK:
				deleted_count += 1
		file_name = dir.get_next()
	dir.list_dir_end()
	
	print("🗑️ Eliminados ", deleted_count, " cofres del slot ", slot)
	return true

func load_game_into_slot(slot: int) -> bool:
	"""Carga una partida y prepara el estado para jugar"""
	var save_data = load_game(slot)
	if save_data.is_empty():
		return false
	
	set_current_slot(slot)
	
	if GLOBAL:
		if GLOBAL.has_method("set_pending_load_data"):
			GLOBAL.set_pending_load_data(save_data)
		GLOBAL.current_game_mode = 1
		GLOBAL.is_game_over = false
	
	game_loaded.emit(slot)
	return true

func delete_save_complete(slot: int) -> bool:
	"""Elimina una partida completa y todos sus cofres"""
	var file_deleted = delete_save(slot)
	var chests_deleted = delete_all_chests_for_slot(slot)
	
	if file_deleted or chests_deleted:
		print("🗑️ Partida slot ", slot, " eliminada completamente")
		return true
	
	return false
