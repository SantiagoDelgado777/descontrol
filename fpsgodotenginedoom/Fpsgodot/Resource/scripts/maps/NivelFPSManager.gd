

extends Node3D

@onready var default_spawn = $DefaultSpawn/DefaultSpawn
@onready var wave_manager: Node3D = null
var player_instance: Node3D = null
var is_new_game: bool = true
var is_respawn: bool = false
var is_loading: bool = false
var is_peaceful_mode: bool = false
var object_spawner = null

func _ready():
	_setup_debug_console()
	check_game_context()
	determine_game_mode()
	check_peaceful_mode()
	
	print("🔧 Configurando sistemas principales...")
	setup_player()
	setup_camera_and_controls()
	setup_additional_systems()
	
	print("⏳ Esperando estabilización...")
	await get_tree().create_timer(0.5).timeout
	verify_player_position()
	
	print("🎲 Inicializando ObjectSpawner GIGANTE...")
	_initialize_object_spawner()
	
	await get_tree().process_frame
	
	print("📦 Generando objetos del nivel GIGANTE...")
	await _generate_map_objects()
	
	if not is_peaceful_mode:
		print("⚔️ Configurando sistema de oleadas...")
		await get_tree().create_timer(0.3).timeout
		call_deferred("setup_wave_system")
	else:
		print("🕊️ MODO PASIVO ACTIVADO - Sistema de oleadas y enemigos desactivados")
		disable_all_enemy_spawners()
	
	print("✅ ===== NIVEL GIGANTE INICIALIZADO COMPLETAMENTE =====")
	print("   📍 Modo: " + get_mode_string())
	print("   👤 Jugador: " + str(player_instance != null))
	print("   🎲 ObjectSpawner: " + str(object_spawner != null))
	
	if object_spawner:
		print("   📊 Objetos generados: " + str(object_spawner.get_spawn_count()))
		if object_spawner.get_spawn_count() > 0:
			print("   🎯 Tipos de objetos en el nivel:")
			var object_counts = {}
			for obj in object_spawner.get_spawned_objects():
				if is_instance_valid(obj) and obj.has_meta("spawner_id"):
					var obj_type = obj.get_meta("spawner_id")
					object_counts[obj_type] = object_counts.get(obj_type, 0) + 1
			for obj_type in object_counts:
				print("      - " + obj_type + ": " + str(object_counts[obj_type]))
	
	print("===========================================")

func _initialize_object_spawner():
	object_spawner = get_node_or_null("ObjectSpawner")
	
	if not object_spawner:
		var object_spawner_script = load("res://Resource/scripts/Systems/ObjectSpawner.gd")
		object_spawner = object_spawner_script.new()
		object_spawner.name = "ObjectSpawner"
		add_child(object_spawner)
	
	# ===== VALORES OPTIMIZADOS PARA MÓVIL =====
	object_spawner.map_width = 80
	object_spawner.map_height = 80
	object_spawner.tile_size = 2.5
	object_spawner.enable_debug = false
	object_spawner.use_gradual_generation = true
	object_spawner.tiles_per_frame = 30
	
	object_spawner.min_room_size = 12
	object_spawner.max_room_size = 20
	object_spawner.num_rooms = 10
	object_spawner.hallway_width = 5
	
	var cycle = 0
	if BucleManager and BucleManager.has_method("get_ciclo_actual"):
		cycle = BucleManager.ciclo_actual
	
	match cycle:
		1:
			object_spawner.map_shape = object_spawner.MapShape.TRIANGLE
		2:
			object_spawner.map_shape = object_spawner.MapShape.SQUARE
		3:
			object_spawner.map_shape = object_spawner.MapShape.CIRCLE
		4:
			object_spawner.map_shape = object_spawner.MapShape.CROSS
		5:
			object_spawner.map_shape = object_spawner.MapShape.PLUS
		_:
			object_spawner.map_shape = object_spawner.MapShape.RANDOM
	
	# ===== VALORES OPTIMIZADOS PARA OBJETOS =====
	object_spawner.objects_per_cycle = {
		1: 20,
		2: 30,
		3: 40,
		4: 50,
		5: 60,
	}
	
	# 🔥 EVITAR TIENDAS PERMANENTES EN WAVE 5
	var wave_manager = get_tree().get_first_node_in_group("WaveManager")
	if wave_manager and wave_manager.has_method("get_current_wave_info"):
		var wave_info = wave_manager.get_current_wave_info()
		if wave_info.has("wave") and wave_info["wave"] >= 4:
			print("⚠️ [ObjectSpawner] Wave ", wave_info["wave"], " activa - Omitiendo estructuras que contienen tiendas")
			# Modificar border_objects temporalmente para excluir "tower" que podría tener tienda
			object_spawner.border_objects = ["building_small", "building_medium", "pillar", "shrine"]
	
	print("✅ ObjectSpawner OPTIMIZADO configurado")
	print("   📐 Tamaño mapa: " + str(object_spawner.map_width) + "x" + str(object_spawner.map_height))
	print("   🏠 Habitaciones: " + str(object_spawner.min_room_size) + "-" + str(object_spawner.max_room_size))
	print("   🛤️ Pasillos: ancho=" + str(object_spawner.hallway_width) + ", num=" + str(object_spawner.num_rooms))
	print("   🎨 Forma del nivel (ciclo " + str(cycle) + "): " + str(object_spawner.map_shape))
	print("   📦 Objetos por ciclo: " + str(object_spawner.objects_per_cycle))

func _generate_map_objects():
	if not object_spawner:
		print("⚠️ ObjectSpawner no disponible")
		return
	
	await get_tree().process_frame
	
	# Usar centro fijo en 0,0,0
	var center = Vector3.ZERO
	
	var cycle = 1
	if BucleManager and BucleManager.has_method("get_ciclo_actual"):
		cycle = BucleManager.ciclo_actual
	elif BucleManager:
		cycle = BucleManager.ciclo_actual if "ciclo_actual" in BucleManager else 1
	
	print("🎲 Generando nivel GIGANTE - Ciclo: " + str(cycle))
	print("   📍 Centro: " + str(center))
	print("   🗺️ Tamaño del mapa: " + str(object_spawner.map_width) + "x" + str(object_spawner.map_height))
	
	var result = await object_spawner.generate_level_objects(center, cycle)
	
	# Teletransportar al jugador al centro después de generar
	if player_instance and is_instance_valid(player_instance):
		player_instance.global_position = Vector3(0, 5, 0)
	
	print("📊 Resultado de generación:")
	print("   ✅ Total objetos spawneados: " + str(result["total_spawned"]))
	print("   🧱 Total tiles generados: " + str(result["tiles"]))
	print("   🔄 Ciclo actual: " + str(result["cycle"]))
	
	if result.has("generation_time_ms"):
		print("   ⏱️ Tiempo de generación: " + str(result["generation_time_ms"]) + "ms")

func get_mode_string() -> String:
	if is_peaceful_mode:
		return "MODO PASIVO"
	elif is_respawn:
		return "RESPAWN"
	elif is_loading:
		return "CARGA"
	elif is_new_game:
		return "NUEVA PARTIDA"
	else:
		return "CONTINUAR CICLO"

func check_game_context():
	if GLOBAL and GLOBAL.has_method("get_is_respawning"):
		is_respawn = GLOBAL.is_respawning
		if is_respawn:
			GLOBAL.set_is_respawning(false)
			return
	
	if GLOBAL and GLOBAL.has_method("get_pending_load_data"):
		var load_data = GLOBAL.get_pending_load_data()
		if not load_data.is_empty():
			is_loading = true
			is_respawn = false
			is_new_game = false
			return
	
	if BucleManager:
		if BucleManager.ciclo_actual <= 1:
			is_new_game = true
			is_respawn = false
			is_loading = false
		else:
			is_new_game = false
			is_respawn = false
			is_loading = false

func determine_game_mode():
	if GLOBAL:
		if is_respawn:
			GLOBAL.current_game_mode = GLOBAL.GameMode.RESPAWN
		elif is_loading:
			GLOBAL.current_game_mode = GLOBAL.GameMode.LOADED_GAME
		else:
			GLOBAL.current_game_mode = GLOBAL.GameMode.NEW_GAME

func check_peaceful_mode():
	var diff_manager = get_tree().get_first_node_in_group("DifficultyManager")
	
	if diff_manager and diff_manager.has_method("is_peaceful_mode"):
		is_peaceful_mode = diff_manager.is_peaceful_mode()
		
		if is_peaceful_mode:
			print("🕊️ Modo Pasivo detectado - Configurando entorno sin combate")
			print("   - Oleadas: DESACTIVADAS")
			print("   - Spawn de enemigos: DESACTIVADO")
	else:
		is_peaceful_mode = false
		
	if GLOBAL and not is_peaceful_mode:
		if GLOBAL.has_meta("is_peaceful_mode"):
			is_peaceful_mode = GLOBAL.get_meta("is_peaceful_mode")

func disable_all_enemy_spawners():
	var all_spawners = get_tree().get_nodes_in_group("EnemySpawner")
	
	if all_spawners.is_empty():
		print("   ℹ️ No se encontraron spawners de enemigos")
		return
	
	print("   🚫 Desactivando " + str(all_spawners.size()) + " spawner(s) de enemigos...")
	
	for spawner in all_spawners:
		if spawner.has_method("set_process"):
			spawner.set_process(false)
		if spawner.has_method("set_physics_process"):
			spawner.set_physics_process(false)
		if spawner.has_method("set_enabled"):
			spawner.set_enabled(false)
		if spawner.has_method("stop_spawning"):
			spawner.stop_spawning()
		if spawner.has_method("stop_all_spawning"):
			spawner.stop_all_spawning()
		
		spawner.visible = false
		
		for child in spawner.get_children():
			if child is CollisionShape3D or child is CollisionPolygon3D:
				child.disabled = true
		
		print("      ✓ Desactivado: " + spawner.name)
	
	var all_nodes = get_tree().get_nodes_in_group("")
	for node in all_nodes:
		if node.name.to_lower().contains("spawner") or node.name.to_lower().contains("spawn"):
			if node.has_method("stop_spawning") and node not in all_spawners:
				node.stop_spawning()
				print("      ✓ Desactivado spawner adicional: " + node.name)

func make_player_invincible_in_peaceful_mode():
	if not is_peaceful_mode:
		return
	
	await get_tree().process_frame
	
	if player_instance:
		if player_instance.has_method("set_invincible"):
			player_instance.set_invincible(true)
			print("   🛡️ Player configurado como invencible (modo exploración)")

func setup_player():
	var player_scene = load("res://Resource/scenes/player.tscn")
	if not player_scene:
		return
	
	player_instance = player_scene.instantiate()
	add_child(player_instance)
	
	if player_instance.has_signal("player_died"):
		if not player_instance.player_died.is_connected(_on_player_died):
			player_instance.player_died.connect(_on_player_died)
	
	if is_respawn:
		setup_respawn_player()
	elif is_loading:
		setup_loaded_game_player()
	elif is_new_game:
		setup_new_game_player()
	else:
		setup_continue_cycle_player()
	
	if is_peaceful_mode:
		call_deferred("make_player_invincible_in_peaceful_mode")

func setup_new_game_player():
	if default_spawn:
		player_instance.global_position = default_spawn.global_position
		player_instance.rotation = default_spawn.rotation
		
		if player_instance.has_node("Head"):
			player_instance.head.rotation = Vector3.ZERO
	
	reset_player_to_initial_state()
	initialize_player_systems()
	
	if GLOBAL:
		GLOBAL.current_checkpoint_position = default_spawn.global_position
		GLOBAL.current_level_path = get_tree().current_scene.scene_file_path

func setup_respawn_player():
	if default_spawn:
		player_instance.global_position = default_spawn.global_position
		player_instance.rotation = default_spawn.rotation
		
		if player_instance.has_node("Head"):
			player_instance.head.rotation = Vector3.ZERO
	
	var current_money = GLOBAL.global_money if GLOBAL else 0
	
	PlayerState.health = PlayerState.max_health
	PlayerState.shield = 0
	PlayerState.died = false
	
	if GLOBAL:
		GLOBAL.global_money = current_money
	
	if player_instance.has_method("_start_invincibility"):
		player_instance._start_invincibility(2.0)
	
	player_instance.set_process_input(true)
	player_instance.set_physics_process(true)
	
	if player_instance.has_method("force_first_ui_update"):
		player_instance.force_first_ui_update()

func setup_loaded_game_player():
	var success = load_player_state()
	
	if not success:
		setup_new_game_player()
		return
	
	await get_tree().process_frame
	
	if player_instance and player_instance.has_method("get_weapon_level_system"):
		var weapon_system = player_instance.get_weapon_level_system()
		if weapon_system:
			weapon_system.print_detailed_stats()
	
	if player_instance.global_position == Vector3.ZERO and default_spawn:
		player_instance.global_position = default_spawn.global_position
		player_instance.rotation = default_spawn.rotation

func load_player_state() -> bool:
	var save_data = {}
	if GLOBAL and GLOBAL.has_method("get_pending_load_data"):
		save_data = GLOBAL.get_pending_load_data()
	
	var has_weapons = false
	if player_instance and player_instance.has_node("WeaponManager"):
		var weapon_manager = player_instance.weapon_manager
		for i in range(weapon_manager.weapon_slots.size()):
			if weapon_manager.weapon_slots[i] != null and weapon_manager.weapon_slots[i] != -1:
				has_weapons = true
				break
	
	if SaveSystem and not save_data.is_empty() and not has_weapons:
		if SaveSystem.has_method("apply_save_data_to_player"):
			SaveSystem.apply_save_data_to_player(save_data)
			
			if GLOBAL and GLOBAL.has_method("clear_pending_load_data"):
				GLOBAL.clear_pending_load_data()
			
			call_deferred("apply_post_load_configuration")
			return true
	elif has_weapons:
		return true
	
	if GLOBAL and GLOBAL.has_method("load_fps_player_state") and not has_weapons:
		GLOBAL.load_fps_player_state(player_instance)
		call_deferred("apply_post_load_configuration")
		return true
	
	return false

func apply_post_load_configuration():
	if not player_instance:
		return
	
	apply_borderlands_ammo_system_on_load()
	
	if player_instance.has_method("verify_ammo_after_load"):
		player_instance.verify_ammo_after_load()
	
	if player_instance.has_method("verify_reserve_ammo_integrity"):
		player_instance.verify_reserve_ammo_integrity()
	
	if player_instance.has_method("force_first_ui_update"):
		player_instance.force_first_ui_update()

func apply_borderlands_ammo_system_on_load():
	if not player_instance or not player_instance.has_node("WeaponManager"):
		return
	
	var weapon_manager = player_instance.weapon_manager
	var recargas_realizadas = 0
	
	for i in range(weapon_manager.weapon_slots.size()):
		var weapon_type = weapon_manager.weapon_slots[i]
		if weapon_type != null and weapon_type != -1:
			var current_ammo = weapon_manager.weapon_ammo_by_slot[i]
			var weapon_data = ItemDatabase.ITEM_DATA.get(weapon_type, {})
			var max_ammo = weapon_data.get("max_ammo", 0)
			var weapon_int = int(weapon_type)
			
			if current_ammo < max_ammo and weapon_manager.reserve_ammo.has(weapon_int) and weapon_manager.reserve_ammo[weapon_int] > 0:
				var ammo_needed = max_ammo - current_ammo
				var ammo_available = weapon_manager.reserve_ammo[weapon_int]
				var ammo_to_reload = min(ammo_needed, ammo_available)
				
				weapon_manager.weapon_ammo_by_slot[i] += ammo_to_reload
				weapon_manager.reserve_ammo[weapon_int] -= ammo_to_reload
				recargas_realizadas += 1
	
	update_current_weapon_after_reload()

func update_current_weapon_after_reload():
	if not player_instance or not player_instance.has_node("WeaponManager"):
		return
	
	var weapon_manager = player_instance.weapon_manager
	var current_slot = weapon_manager.current_slot
	
	if current_slot >= 0 and current_slot < weapon_manager.weapon_slots.size():
		var weapon_type = weapon_manager.weapon_slots[current_slot]
		if weapon_type != null:
			var ammo = weapon_manager.weapon_ammo_by_slot[current_slot]
			var max_ammo = weapon_manager.max_ammo
			weapon_manager.ammo_updated.emit(ammo, max_ammo)

func setup_continue_cycle_player():
	if GLOBAL and GLOBAL.has_method("load_bucle_state"):
		var estado_fps = GLOBAL.load_bucle_state("fps")
		if not estado_fps.is_empty() and estado_fps.has("fps_player_state"):
			GLOBAL.load_fps_player_state(player_instance)
		else:
			setup_new_game_player()
	else:
		setup_new_game_player()

func reset_player_to_initial_state():
	if not player_instance:
		return
	
	PlayerState.health = 100
	PlayerState.max_health = 100
	PlayerState.shield = 0
	PlayerState.max_shield = 100
	PlayerState.stamina = 100
	PlayerState.max_stamina = 100
	
	if is_new_game and not is_loading and not is_respawn:
		if player_instance.has_node("WeaponManager"):
			var weapon_manager = player_instance.get_node("WeaponManager")
			if weapon_manager:
				weapon_manager.weapon_slots = [6, null, null, null]
				weapon_manager.current_slot = 0
				weapon_manager.reserve_ammo = {3: 60, 4: 24, 5: 90}
				weapon_manager.weapon_ammo_by_slot = [-1, -1, -1, -1]
				
				if weapon_manager.has_method("equip_weapon"):
					weapon_manager.equip_weapon(0)
				if weapon_manager.has_method("update_weapon_ui"):
					weapon_manager.update_weapon_ui()
				if weapon_manager.has_method("force_ammo_update"):
					weapon_manager.force_ammo_update()
	
	if player_instance.has_node("InventoryManager"):
		var inventory_manager = player_instance.get_node("InventoryManager")
		if inventory_manager and inventory_manager.has_method("reset_inventory"):
			inventory_manager.reset_inventory()
	
	if player_instance.has_method("equip_initial_weapon"):
		player_instance.equip_initial_weapon()
	
	if player_instance.has_method("force_first_ui_update"):
		player_instance.force_first_ui_update()
func initialize_player_systems():
	if not player_instance:
		return
	
	if player_instance.has_method("initialize_weapon_systems"):
		player_instance.initialize_weapon_systems()
	
	if player_instance.has_method("update_inventory_ui"):
		player_instance.update_inventory_ui()
	
	if player_instance.has_method("update_weapon_ui"):
		player_instance.update_weapon_ui()

func setup_camera_and_controls():
	if GLOBAL and GLOBAL.has_method("set_mouse_for_gameplay"):
		GLOBAL.set_mouse_for_gameplay()
	
	setup_main_camera()

func setup_main_camera():
	if player_instance and player_instance.has_node("Head/Camera3D"):
		var player_camera = player_instance.get_node("Head/Camera3D")
		player_camera.make_current()

func setup_additional_systems():
	if not get_tree().get_first_node_in_group("PauseMenu"):
		var pause_menu_scene = load("res://Resource/scenes/ui/pause_menu.tscn")
		if pause_menu_scene:
			var pause_menu = pause_menu_scene.instantiate()
			add_child(pause_menu)

func verify_player_position():
	if not player_instance or not default_spawn:
		return
	
	var distance = player_instance.global_position.distance_to(default_spawn.global_position)
	
	if is_new_game and distance > 0.5:
		player_instance.global_position = default_spawn.global_position
		player_instance.rotation = default_spawn.rotation
	elif is_respawn and distance > 0.5:
		player_instance.global_position = default_spawn.global_position
		player_instance.rotation = default_spawn.rotation

func _on_player_died():
	# 🔥 CANCELAR GENERACIÓN ACTIVA DEL OBJECT SPAWNER
	if object_spawner and object_spawner.has_method("cancel_generation"):
		object_spawner.cancel_generation()
		print("🛑 ObjectSpawner: Generación cancelada por muerte del jugador")
	
	# Mostrar menú de game over
	var game_over_menu = get_tree().get_first_node_in_group("GameOverMenu")
	if game_over_menu:
		game_over_menu.show_menu()

func _respawn_in_peaceful_mode():
	if not player_instance or not default_spawn:
		return
	
	player_instance.global_position = default_spawn.global_position
	player_instance.rotation = default_spawn.rotation
	
	if player_instance.has_method("set_health"):
		player_instance.set_health(100)
	
	if player_instance.has_method("_start_invincibility"):
		player_instance._start_invincibility(2.0)
	
	print("🕊️ [Modo Pasivo] Player respawneado en punto de inicio")

func setup_wave_system():
	if is_peaceful_mode:
		print("🕊️ Omitiendo configuración de WaveManager (modo pasivo)")
		return
	
	if not player_instance:
		await get_tree().process_frame
		if not player_instance:
			return
	
	wave_manager = get_node_or_null("WaveManager")
	
	if not wave_manager:
		var script_path = "res://Resource/scripts/Systems/wave_manager.gd"
		
		if ResourceLoader.exists(script_path):
			var wave_script = load(script_path)
			if wave_script:
				wave_manager = Node3D.new()
				wave_manager.name = "WaveManager"
				wave_manager.set_script(wave_script)
				add_child(wave_manager)
				wave_manager.add_to_group("WaveManager")
	
	if wave_manager:
		var spawner = ensure_enemy_spawner_exists()
		
		if spawner:
			wave_manager.enemy_spawner = spawner
			if not spawner.is_in_group("EnemySpawner"):
				spawner.add_to_group("EnemySpawner")
			
			if object_spawner and spawner.has_method("set_ground_height"):
				spawner.set_ground_height(object_spawner.base_ground_height)
		
		wave_manager.player = player_instance
		
		var ui = get_tree().get_first_node_in_group("PlayerUI")
		if ui:
			wave_manager.ui_timer_label = ui.get_node_or_null("TimerLabel")
			wave_manager.ui_enemies_label = ui.get_node_or_null("EnemiesLabel")
			wave_manager.ui_wave_label = ui.get_node_or_null("WaveLabel")
		
		await get_tree().create_timer(1.0).timeout
		if wave_manager.has_method("debug_check_state"):
			wave_manager.debug_check_state()

func ensure_enemy_spawner_exists():
	var existing = get_tree().get_first_node_in_group("EnemySpawner")
	if existing:
		return existing
	
	var spawner_scene = load("res://Resource/scripts/spawner.tscn")
	if not spawner_scene:
		print("❌ No se pudo cargar spawner.tscn")
		return null
	
	var new_spawner = spawner_scene.instantiate()
	new_spawner.name = "EnemySpawner"
	add_child(new_spawner)
	new_spawner.add_to_group("EnemySpawner")
	
	print("✅ EnemySpawner instanciado automáticamente")
	return new_spawner

func _input(event):
	if event is InputEventKey and event.keycode == KEY_F1 and event.pressed:
		if wave_manager:
			var info = wave_manager.get_current_wave_info() if wave_manager.has_method("get_current_wave_info") else {}
			print("WaveManager: " + str(info))
	
	if event is InputEventKey and event.keycode == KEY_F6 and event.pressed:
		if wave_manager and wave_manager.has_method("debug_check_state"):
			wave_manager.debug_check_state()
	
	if event is InputEventKey and event.keycode == KEY_F7 and event.pressed:
		if wave_manager and wave_manager.has_method("_update_ui"):
			wave_manager._update_ui()

# En LevelManager.gd, en _ready():
func _setup_debug_console():
	if not has_node("DebugConsole"):
		var console_scene = load("res://Resource/scenes/ui/debug_console.tscn")
		if console_scene:
			var console = console_scene.instantiate()
			add_child(console)
			console.name = "DebugConsole"
			print("✅ Consola de debug añadida")
