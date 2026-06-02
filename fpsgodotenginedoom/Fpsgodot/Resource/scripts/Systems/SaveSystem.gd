extends Node

signal game_saved(slot: int)
signal game_loaded(slot: int)
signal chest_data_saved(chest_id: String)
signal chest_data_loaded(chest_id: String)

const SAVE_DIR = "user://"
const SAVES_DIR = "user://saves/"
const CHESTS_DIR = "user://chests/"
const SAVE_FILE_PREFIX = "save_"
const CHEST_FILE_PREFIX = "chest_"
const AUTOSAVE_FILE = "quicksave.sav"
const SAVE_EXTENSION = ".sav"
const SAVE_VERSION = "2.0"

var current_slot: int = 0
var save_data: Dictionary = {}
var is_loading: bool = false

const DEFAULT_SAVE_DATA = {
	"version": SAVE_VERSION,
	"timestamp": 0,
	"scene": "",
	"player": {
		"health": 100,
		"max_health": 100,
		"shield": 0,
		"max_shield": 100,
		"stamina": 100.0,
		"max_stamina": 100.0,
		"money": 0,
		"position": {"x": 0, "y": 0, "z": 0},
		"rotation": 0.0,
		"head_rotation": 0.0
	},
	"weapons": {
		"slots": [null, null, null, null],
		"ammo_by_slot": [-1, -1, -1, -1],
		"reserve_ammo": {},
		"equipped": [-1, -1, -1, -1],
		"current_slot": -1,
		"levels": {}
	},
	"inventory": {
		"items": [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
	},
	"global": {
		"money": 0,
		"ingredientes_stacks": {},
		"bucle_earnings": {"fps": 0, "cocina": 0, "entrega": 0},
		"score": 0,
		"credits": 0,
		"player_lives": 3,
		"current_level": 1
	},
	"bucle": {
		"current": 0,
		"cycle": 1
	}
}

func _ready():
	ensure_save_directories()
	print("✅ SaveSystem unificado listo - Slot actual: ", current_slot)

func ensure_save_directories():
	var dir = DirAccess.open("user://")
	if not dir.dir_exists("saves"):
		dir.make_dir("saves")
	if not dir.dir_exists("chests"):
		dir.make_dir("chests")

# ===== FUNCIONES PRINCIPALES =====

func save_game(slot: int = 0) -> bool:
	collect_all_data()
	
	var file_path = SAVES_DIR + SAVE_FILE_PREFIX + str(slot) + SAVE_EXTENSION
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	
	if file:
		var json_string = JSON.stringify(save_data, "\t")
		file.store_string(json_string)
		file.close()
		print("💾 Partida guardada en slot ", slot)
		game_saved.emit(slot)
		current_slot = slot
		return true
	
	return false

func collect_all_data():
	save_data = DEFAULT_SAVE_DATA.duplicate(true)
	
	if PlayerState:
		save_data.player.health = PlayerState.health
		save_data.player.max_health = PlayerState.max_health
		save_data.player.shield = PlayerState.shield
		save_data.player.max_shield = PlayerState.max_shield
		save_data.player.stamina = PlayerState.stamina
		save_data.player.max_stamina = PlayerState.max_stamina
		save_data.player.money = PlayerState.money
	
	var player = get_tree().get_first_node_in_group("Player")
	if player:
		save_data.player.position = {
			"x": player.global_position.x,
			"y": player.global_position.y,
			"z": player.global_position.z
		}
		save_data.player.rotation = player.rotation.y
		if player.has_node("Head"):
			save_data.player.head_rotation = player.head.rotation.x
	
	if player and player.has_node("WeaponManager"):
		var wm = player.weapon_manager
		save_data.weapons.slots = wm.weapon_slots.duplicate()
		save_data.weapons.ammo_by_slot = wm.weapon_ammo_by_slot.duplicate()
		save_data.weapons.reserve_ammo = wm.reserve_ammo.duplicate()
		save_data.weapons.equipped = wm.equipped_weapons.duplicate()
		save_data.weapons.current_slot = wm.current_slot
	
	if player and player.has_node("WeaponLevelSystem"):
		var wl = player.weapon_level_system
		if wl.has_method("get_all_weapon_data"):
			save_data.weapons.levels = wl.get_all_weapon_data()
	
	if player and player.has_node("InventoryManager"):
		var inv = player.inventory_manager
		if inv.has_method("get_inventory"):
			save_data.inventory.items = inv.get_inventory().duplicate()
			print("📦 Inventario guardado: ", save_data.inventory.items)
	
	if GLOBAL:
		save_data.global.money = GLOBAL.global_money
		save_data.global.ingredientes_stacks = GLOBAL.INGREDIENT_STACKS.duplicate(true)
		save_data.global.bucle_earnings = GLOBAL.bucle_earnings.duplicate(true)
		save_data.global.score = GLOBAL.score
		save_data.global.credits = GLOBAL.credits
		save_data.global.player_lives = GLOBAL.player_lives
		save_data.global.current_level = GLOBAL.current_level
	
	if BucleManager:
		save_data.bucle.current = BucleManager.bucle_actual
		save_data.bucle.cycle = BucleManager.ciclo_actual
	
	save_data.timestamp = Time.get_unix_time_from_system()
	save_data.scene = get_tree().current_scene.scene_file_path

func load_game(slot: int = 0) -> bool:
	var file_path = SAVES_DIR + SAVE_FILE_PREFIX + str(slot) + SAVE_EXTENSION
	
	if not FileAccess.file_exists(file_path):
		print("❌ No existe partida en slot ", slot)
		return false
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	var content = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var error = json.parse(content)
	
	if error != OK:
		print("❌ Error al cargar JSON: ", error)
		return false
	
	save_data = json.data
	current_slot = slot
	is_loading = true
	
	if GLOBAL and GLOBAL.has_method("set_is_loading_save"):
		GLOBAL.set_is_loading_save(true)
	elif GLOBAL:
		GLOBAL.is_loading_save = true
	
	call_deferred("apply_all_data")
	
	print("📂 Partida cargada desde slot ", slot)
	game_loaded.emit(slot)
	return true

func apply_all_data():
	await get_tree().process_frame
	
	var player = get_tree().get_first_node_in_group("Player")
	if not player:
		print("⚠️ No se encontró player para aplicar datos")
		# No desactivar is_loading todavía
		return
	
	# ===== PLAYER STATE =====
	if PlayerState:
		PlayerState.health = save_data.player.health
		PlayerState.max_health = save_data.player.max_health
		PlayerState.shield = save_data.player.shield
		PlayerState.max_shield = save_data.player.max_shield
		PlayerState.stamina = save_data.player.stamina
		PlayerState.max_stamina = save_data.player.max_stamina
		PlayerState.money = save_data.player.money
	
	# ===== POSICIÓN =====
	var pos = save_data.player.position
	player.global_position = Vector3(pos.x, pos.y, pos.z)
	player.rotation.y = save_data.player.rotation
	if player.has_node("Head"):
		player.head.rotation.x = save_data.player.head_rotation
	
	# ===== ARMAS (WEAPON MANAGER) =====
	if player.has_node("WeaponManager"):
		var wm = player.weapon_manager
		wm.weapon_slots = save_data.weapons.slots.duplicate()
		wm.weapon_ammo_by_slot = save_data.weapons.ammo_by_slot.duplicate()
		wm.reserve_ammo = save_data.weapons.reserve_ammo.duplicate()
		wm.equipped_weapons = save_data.weapons.equipped.duplicate()  # ← ARMAS EQUIPADAS
		wm.current_slot = save_data.weapons.current_slot
		print("🔫 Armas equipadas cargadas: ", wm.equipped_weapons)
	
	# ===== NIVELES DE ARMAS =====
	if player.has_node("WeaponLevelSystem") and save_data.weapons.has("levels"):
		var wl = player.weapon_level_system
		if wl.has_method("set_all_weapon_data"):
			wl.set_all_weapon_data(save_data.weapons.levels)
	
	# ===== INVENTARIO =====
	if player.has_node("InventoryManager") and save_data.inventory.has("items"):
		var inv = player.inventory_manager
		inv.player_inventory = save_data.inventory.items.duplicate()
		inv.inventory_updated.emit(inv.player_inventory)
		if inv.has_method("update_inventory_ui"):
			inv.update_inventory_ui()
		print("📦 Inventario cargado: ", inv.player_inventory)
	
	# ===== GLOBAL =====
	if GLOBAL:
		GLOBAL.global_money = save_data.global.money
		GLOBAL.INGREDIENT_STACKS = save_data.global.ingredientes_stacks.duplicate(true)
		GLOBAL.bucle_earnings = save_data.global.bucle_earnings.duplicate(true)
		GLOBAL.score = save_data.global.score
		GLOBAL.credits = save_data.global.credits
		GLOBAL.player_lives = save_data.global.player_lives
		GLOBAL.current_level = save_data.global.current_level
	
	# ===== BUCLE MANAGER =====
	if BucleManager:
		BucleManager.bucle_actual = save_data.bucle.current
		BucleManager.ciclo_actual = save_data.bucle.cycle
	
	# ===== EQUIPAR ARMA ACTUAL =====
	if player.has_node("WeaponManager"):
		var wm = player.weapon_manager
		if wm.current_slot >= 0 and wm.current_slot < wm.weapon_slots.size():
			if wm.weapon_slots[wm.current_slot] != null:
				wm.switch_weapon(wm.current_slot)
				print("🎯 Arma equipada en slot ", wm.current_slot)
	
	# ===== FORZAR ACTUALIZACIÓN DE UI =====
	if player.has_method("force_first_ui_update"):
		player.force_first_ui_update()
	
	print("✅ Datos aplicados correctamente")
	
	# 🔥 ESPERAR UN POCO ANTES DE DESACTIVAR is_loading
	await get_tree().create_timer(0.5).timeout
	
	is_loading = false
	if GLOBAL and GLOBAL.has_method("set_is_loading_save"):
		GLOBAL.set_is_loading_save(false)
	elif GLOBAL:
		GLOBAL.is_loading_save = false

func save_game_to_slot(slot: int) -> bool:
	"""Guarda la partida en un slot específico (1, 2, 3)"""
	if slot < 1 or slot > 3:
		return false
	return save_game(slot)

func load_game_from_slot(slot: int) -> bool:
	"""Carga una partida desde un slot específico (1, 2, 3)"""
	if slot < 1 or slot > 3:
		return false
	return load_game(slot)

func load_game_into_slot(slot: int) -> bool:
	"""Alias para load_game_from_slot (compatibilidad)"""
	return load_game_from_slot(slot)

func quick_save():
	"""Guarda rápidamente en el slot 0 (autosave)"""
	save_game(0)

func quick_load() -> bool:
	"""Carga rápidamente desde el slot 0 (autosave)"""
	return load_game(0)

func autosave_exists() -> bool:
	"""Verifica si existe un autoguardado (slot 0)"""
	return has_saved_game(0)

func set_current_slot(slot: int):
	"""Establece el slot actual"""
	current_slot = slot
	print("🎯 SaveSystem: Slot actual establecido: ", slot)

func get_current_slot() -> int:
	"""Obtiene el slot actual"""
	return current_slot

# ===== FUNCIONES PARA EL MENÚ DE PAUSA =====

func has_saved_game(slot: int) -> bool:
	"""Verifica si existe una partida guardada en el slot"""
	var file_path = SAVES_DIR + SAVE_FILE_PREFIX + str(slot) + SAVE_EXTENSION
	return FileAccess.file_exists(file_path)

func get_save_info(slot: int) -> Dictionary:
	"""Obtiene información de una partida guardada para mostrarla en el menú"""
	var info = {
		"exists": false,
		"slot": slot,
		"timestamp": 0,
		"scene": "",
		"money": 0,
		"health": 0,
		"cycle": 0
	}
	
	var file_path = SAVES_DIR + SAVE_FILE_PREFIX + str(slot) + SAVE_EXTENSION
	if FileAccess.file_exists(file_path):
		var file = FileAccess.open(file_path, FileAccess.READ)
		var content = file.get_as_text()
		file.close()
		
		var json = JSON.new()
		var error = json.parse(content)
		if error == OK:
			var data = json.data
			info.exists = true
			info.timestamp = data.get("timestamp", 0)
			info.scene = data.get("scene", "").get_file()
			info.money = data.player.get("money", 0) if data.has("player") else 0
			info.health = data.player.get("health", 0) if data.has("player") else 0
			info.cycle = data.bucle.get("cycle", 1) if data.has("bucle") else 1
	
	return info

func get_all_saves() -> Array:
	"""Obtiene información de todas las partidas guardadas"""
	var saves = []
	for slot in range(4):  # Slots 0, 1, 2, 3
		var info = get_save_info(slot)
		if info.exists:
			saves.append(info)
	
	saves.sort_custom(func(a, b): return a.timestamp > b.timestamp)
	return saves

func delete_save(slot: int) -> bool:
	"""Elimina una partida guardada"""
	var file_path = SAVES_DIR + SAVE_FILE_PREFIX + str(slot) + SAVE_EXTENSION
	if FileAccess.file_exists(file_path):
		var dir = DirAccess.open(SAVES_DIR)
		if dir.remove(file_path.get_file()) == OK:
			print("🗑️ Partida eliminada del slot ", slot)
			return true
	return false

# ===== FUNCIONES DE COFRES =====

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

func ensure_chests_directory():
	var dir = DirAccess.open("user://")
	if not dir.dir_exists("chests"):
		dir.make_dir("chests")

func save_all_chests() -> int:
	var chests = get_tree().get_nodes_in_group("Chest")
	var chests_saved = 0
	
	for chest in chests:
		if chest and chest.has_method("get_chest_info"):
			var chest_info = chest.get_chest_info()
			var chest_id = chest_info.get("chest_id", "")
			
			if chest_id != "":
				var inventory_data = []
				if "inventory_data" in chest:
					inventory_data = chest.inventory_data.duplicate()
				
				var chest_save_data = {
					"chest_id": chest_id,
					"inventory_data": inventory_data,
					"position": {
						"x": chest.global_position.x,
						"y": chest.global_position.y,
						"z": chest.global_position.z
					},
					"last_updated": Time.get_unix_time_from_system()
				}
				
				if save_chest_data(chest_id, chest_save_data):
					chests_saved += 1
	
	print("📦 Guardados ", chests_saved, " cofres")
	return chests_saved

# ===== FUNCIONES PARA COFRES POR SLOT =====

func get_slot_chests_dir(slot: int) -> String:
	return "user://chests/slot_" + str(slot) + "/"

func ensure_slot_chests_directory(slot: int):
	var dir = DirAccess.open("user://")
	
	if not dir.dir_exists("chests"):
		dir.make_dir("chests")
	
	var slot_dir = "user://chests/slot_" + str(slot)
	if not dir.dir_exists(slot_dir):
		dir.make_dir(slot_dir)

func save_chest_data_with_slot(chest_id: String, chest_data: Dictionary, slot: int) -> bool:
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
	var file_path = get_slot_chests_dir(slot) + CHEST_FILE_PREFIX + chest_id + SAVE_EXTENSION
	
	if not FileAccess.file_exists(file_path):
		return {}
	
	var file = FileAccess.open(file_path, FileAccess.READ)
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

# ===== FUNCIONES DE DEBUG =====

func debug_save_system():
	print("\n=== 🔧 DEBUG SAVESYSTEM ===")
	print("Current slot: ", current_slot)
	print("Is loading: ", is_loading)
	var saves = get_all_saves()
	print("Total saves: ", saves.size())
	for save in saves:
		print("  Slot ", save.slot, ": ", save.timestamp)
	print("============================\n")

func delete_save_complete(slot: int) -> bool:
	"""Elimina una partida completa y todos sus cofres"""
	var file_deleted = delete_save(slot)
	var chests_deleted = delete_all_chests_for_slot(slot)
	
	if file_deleted or chests_deleted:
		print("🗑️ Partida slot ", slot, " eliminada completamente")
		return true
	
	return false
