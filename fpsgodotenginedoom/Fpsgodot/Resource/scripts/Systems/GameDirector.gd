extends Node3D

signal wave_started(wave_number: int)
signal wave_completed(wave_number: int)
signal wave_failed(wave_number: int)
signal timer_updated(current_time: float, total_time: float)
signal enemies_remaining(remaining: int, total: int)
signal map_change_requested(cycle: int)
signal map_change_completed()

@export var wave_timer_duration: float = 60.0
@export var shop_duration: float = 10.0
@export var wait_between_waves: float = 1.0
@export var enemy_spawner: Node3D
@export var player: Node3D
@export var ui_timer_label: Label
@export var ui_enemies_label: Label
@export var ui_wave_label: Label
@export var difficulty_manager: DifficultyManager

@export var enable_map_change_on_wave_complete: bool = false
@export var enable_map_change_on_cycle_complete: bool = true
@export var object_spawner_path: NodePath = NodePath()
@export var map_change_delay: float = 2.0
@export var show_transition_effect: bool = true

@export var enable_wave_subtitles: bool = true
@export var wave_start_subtitle_duration: float = 3.0
@export var wave_complete_subtitle_duration: float = 2.5
@export var wave_failed_subtitle_duration: float = 2.5
@export var cycle_complete_subtitle_duration: float = 4.0
@export var wave_start_sound: AudioStream = null
@export var wave_complete_sound: AudioStream = null
@export var wave_failed_sound: AudioStream = null
@export var cycle_complete_sound: AudioStream = null

@export var shop_scene_path: String = "res://Resource/scenes/shop/Shop.tscn"

var current_wave: int = 1
var current_cycle: int = 1
var is_wave_active: bool = false
var is_shop_active: bool = false
var is_changing_map: bool = false
var wave_timer: Timer
var shop_timer: Timer
var wait_timer: Timer
var current_wave_enemies: int = 0
var enemies_to_spawn: Array = []
var object_spawner: Node3D = null
var subtitle_manager = null
var is_initialized: bool = false
var is_starting_wave: bool = false
var current_shop_instance: Node3D = null

# 🔥 NUEVAS VARIABLES PARA CONTROL
var is_completing_wave: bool = false
var is_game_complete: bool = false  # Para marcar que el juego terminó
var has_spawned_final_shop: bool = false  # Evitar spawn múltiple de la tienda final

var base_waves: Dictionary = {
	1: {
		"items": ["res://Resource/scenes/items/PistolaPickup.tscn","res://Resource/scenes/items/ShotgunPickup.tscn"],
		"enemies": {"basic":10}
	},
	2: {
		"items": ["res://Resource/scenes/items/ShieldPickup.tscn"],
		"enemies": {"basic": 20}
	},
	3: {
		"items": ["res://Resource/scenes/items/AmmoPickup.tscn"],
		"enemies": {"technician": 1}
	},
	4: {
		"items": ["res://Resource/scenes/items/MoneyPickup.tscn","res://Resource/scenes/items/GrenadeLauncherPickup.tscn"],
		"enemies": {"sniper": 1, "grenadier":1}
	},
	5: {
		"items": ["res://Resource/scenes/shop/Shop.tscn"],
		"enemies": {}
	},
	6:{
		"enemies": {"technician":1}
	}
}

var special_waves: Array = [
	{"type": "wave", "enemies": {"basic": 10}, "spawn_delay": 1.0},
	{"type": "weapon", "items": ["res://Resource/scenes/items/NewWeaponPickup.tscn"], "enemies": {}},
	{"type": "money", "items": ["res://Resource/scenes/items/MoneyPickup.tscn"], "enemies": {}},
	{"type": "shop", "items": ["res://Resource/scenes/shop/Shop.tscn"], "enemies": {}},
	{"type": "mixed", "enemies": {"sniper": 1, "basic": 3}, "items": []}
]

func _ready():
	if is_initialized:
		return
	is_initialized = true
	
	wave_timer = Timer.new()
	wave_timer.one_shot = true
	wave_timer.timeout.connect(_on_wave_timer_timeout)
	add_child(wave_timer)
	
	shop_timer = Timer.new()
	shop_timer.one_shot = true
	shop_timer.timeout.connect(_on_shop_timer_timeout)
	add_child(shop_timer)
	
	wait_timer = Timer.new()
	wait_timer.one_shot = true
	wait_timer.timeout.connect(_on_wait_timer_timeout)
	add_child(wait_timer)
	
	var force_check_timer = Timer.new()
	force_check_timer.wait_time = 1.0
	force_check_timer.timeout.connect(_force_check_wave)
	force_check_timer.autostart = true
	add_child(force_check_timer)
	
	_find_object_spawner()
	
	if not enemy_spawner:
		enemy_spawner = get_tree().get_first_node_in_group("EnemySpawner")
	
	if not player:
		player = get_tree().get_first_node_in_group("Player")
	
	if enemy_spawner and enemy_spawner.has_method("disable_auto_spawn"):
		enemy_spawner.disable_auto_spawn()
		if not enemy_spawner.target:
			enemy_spawner.target = player
	
	_connect_enemy_signals()
	
	await get_tree().process_frame
	_find_subtitle_manager()
	
	call_deferred("_start_first_wave_delayed")

func _find_subtitle_manager():
	var potential = get_tree().get_first_node_in_group("SubtitleManager")
	if potential:
		subtitle_manager = potential

func _find_object_spawner():
	if object_spawner_path and not object_spawner_path.is_empty():
		var node = get_node(object_spawner_path)
		if node and node is ObjectSpawner:
			object_spawner = node
			return true
	
	object_spawner = get_tree().get_first_node_in_group("ObjectSpawner")
	if object_spawner:
		return true
	
	var all_nodes = get_tree().get_nodes_in_group("")
	for node in all_nodes:
		if node is ObjectSpawner:
			object_spawner = node
			return true
	
	for node in all_nodes:
		if "ObjectSpawner" in node.name or "Spawner" in node.name:
			if node.has_method("generate_level_objects"):
				object_spawner = node
				return true
	
	return false

func _show_wave_start_subtitle():
	if not enable_wave_subtitles or not subtitle_manager:
		return
	
	var subtitle_text = ""
	
	match current_wave:
		1:
			subtitle_text = "🌊 ¡NUEVA OLEADA! El ciclo continúa..."
		2:
			subtitle_text = "🛡️ OLEADA 2 - Los enemigos se fortalecen"
		3:
			subtitle_text = "⚡ OLEADA 3 - ¡La intensidad aumenta!"
		4:
			subtitle_text = "💀 OLEADA 4 - Sin piedad para los débiles"
		5:
			subtitle_text = "👑 OLEADA FINAL - ¡Demuestra tu valía!"
		_:
			subtitle_text = "🌊 OLEADA " + str(current_wave)
	
	if current_cycle > 1:
		subtitle_text += " (Ciclo " + str(current_cycle) + ")"
	
	subtitle_manager.display(subtitle_text, wave_start_subtitle_duration, wave_start_sound)

func _show_wave_complete_subtitle():
	if not enable_wave_subtitles or not subtitle_manager:
		return
	
	var is_cycle_complete = (current_wave == 5)
	var subtitle_text = ""
	var duration = wave_complete_subtitle_duration
	var sound = wave_complete_sound
	
	if is_cycle_complete:
		subtitle_text = "🎉 ¡CICLO " + str(current_cycle) + " COMPLETADO! 🎉"
		duration = cycle_complete_subtitle_duration
		sound = cycle_complete_sound
	else:
		subtitle_text = "✅ ¡OLEADA " + str(current_wave) + " SUPERADA!"
	
	subtitle_manager.display(subtitle_text, duration, sound)

func _show_wave_failed_subtitle():
	if not enable_wave_subtitles or not subtitle_manager:
		return
	
	var subtitle_text = "💀 ¡OLEADA " + str(current_wave) + " FALLIDA! 💀"
	subtitle_manager.display(subtitle_text, wave_failed_subtitle_duration, wave_failed_sound)

func _show_map_change_subtitle():
	if not enable_wave_subtitles or not subtitle_manager:
		return
	
	var subtitle_text = "🗺️ GENERANDO NUEVO MAPA... Ciclo " + str(current_cycle)
	subtitle_manager.display(subtitle_text, 3.0, null)

func _connect_enemy_signals():
	add_to_group("WaveManager")
	
	if not enemy_spawner:
		enemy_spawner = get_tree().get_first_node_in_group("EnemySpawner")
	
	if enemy_spawner and enemy_spawner.has_signal("enemy_killed"):
		if enemy_spawner.enemy_killed.is_connected(_on_enemy_killed):
			enemy_spawner.enemy_killed.disconnect(_on_enemy_killed)
		enemy_spawner.enemy_killed.connect(_on_enemy_killed)

func _on_enemy_killed():
	if not is_wave_active:
		return
	
	if is_completing_wave or is_game_complete:
		return
	
	var alive_enemies = 0
	if enemy_spawner and enemy_spawner.has_method("get_enemy_count"):
		alive_enemies = enemy_spawner.get_enemy_count()
	else:
		alive_enemies = get_tree().get_nodes_in_group("Enemy").size()
	
	current_wave_enemies = alive_enemies
	_update_ui()
	enemies_remaining.emit(alive_enemies, current_wave_enemies)
	
	if alive_enemies <= 0 and is_wave_active:
		_on_wave_completed()

func _start_first_wave_delayed():
	await get_tree().create_timer(2.0).timeout
	start_next_wave()

func start_next_wave():
	if is_starting_wave:
		return
	
	if is_wave_active or is_shop_active or is_changing_map or is_game_complete:
		return
	
	# 🔥 NO iniciar nueva oleada si ya completamos el juego
	if is_game_complete:
		print("⚠️ WaveManager: Juego completado, no se puede iniciar nueva oleada")
		return
	
	is_starting_wave = true
	
	_show_wave_start_subtitle()
	
	if enemy_spawner and enemy_spawner.has_method("clear_all_enemies"):
		enemy_spawner.clear_all_enemies()
	
	var wave_config = _get_current_wave_config()
	
	if wave_config.is_empty():
		current_cycle += 1
		current_wave = 1
		wave_config = _get_current_wave_config()
	
	# 🔥 VERIFICAR SI ES LA OLEADA FINAL (5) Y YA SPAWNEAMOS LA TIENDA
	if current_wave == 5 and has_spawned_final_shop:
		print("⚠️ WaveManager: Ya se spawneó la tienda final, no iniciando nueva oleada")
		is_starting_wave = false
		return
	
	if wave_config.has("items") and not wave_config["items"].is_empty():
		var is_shop_wave = false
		for item_path in wave_config["items"]:
			if item_path.contains("Shop"):
				is_shop_wave = true
				break
		
		if is_shop_wave:
			_cleanup_shops()
			
			# 🔥 Si es oleada 5, marcar que ya spawneamos la tienda final
			if current_wave == 5:
				has_spawned_final_shop = true
				print("🏪 [WaveManager] Spawneando TIENDA FINAL")
			
			_spawn_temporary_shop()
		else:
			for item_path in wave_config["items"]:
				_spawn_item(item_path)
	
	if wave_config.has("enemies") and not wave_config["enemies"].is_empty():
		await _spawn_enemies_from_config(wave_config["enemies"])
		await get_tree().process_frame
		
		var actual_enemies = 0
		if enemy_spawner and enemy_spawner.has_method("get_enemy_count"):
			actual_enemies = enemy_spawner.get_enemy_count()
		else:
			actual_enemies = get_tree().get_nodes_in_group("Enemy").size()
		
		current_wave_enemies = actual_enemies
		is_wave_active = true
		
		var time_for_wave = wave_timer_duration + (current_wave_enemies * 1.5)
		time_for_wave = min(time_for_wave, 180.0)
		wave_timer.start(time_for_wave)
		_update_ui()
	else:
		_handle_special_wave(wave_config)
	
	wave_started.emit(current_wave)
	is_starting_wave = false

func _spawn_temporary_shop():
	if is_shop_active:
		print("⚠️ Tienda ya activa, ignorando nuevo spawn")
		return null
	
	if is_game_complete:
		print("⚠️ Juego completado, ignorando spawn de tienda")
		return null
	
	print("🏪 [WaveManager] Spawneando TIENDA TEMPORAL - Duración: ", shop_duration, " segundos")
	
	if not ResourceLoader.exists(shop_scene_path):
		print("❌ No se encontró la escena de tienda en: ", shop_scene_path)
		return null
	
	var shop_scene = load(shop_scene_path)
	if not shop_scene:
		print("❌ No se pudo cargar la escena de tienda")
		return null
	
	_cleanup_shops()
	
	current_shop_instance = shop_scene.instantiate()
	var shop_position = _get_shop_spawn_position()
	current_shop_instance.global_position = shop_position
	
	if current_shop_instance.has_method("setup_as_temporary_shop"):
		current_shop_instance.setup_as_temporary_shop(shop_duration)
	
	get_parent().add_child(current_shop_instance)
	
	print("✅ Tienda temporal spawneda en: ", shop_position)
	
	is_shop_active = true
	
	# 🔥 Si es la tienda final (oleada 5), NO iniciar timer automático
	if current_wave == 5:
		print("🏪 Tienda FINAL - Esperando cierre manual del jugador")
		# No iniciamos shop_timer
	else:
		shop_timer.start(shop_duration)
	
	if subtitle_manager:
		if current_wave == 5:
			subtitle_manager.display("🏪 TIENDA FINAL - ¡Compra lo que necesites antes de terminar!", 3.0, null)
		else:
			subtitle_manager.display("🏪 TIENDA TEMPORAL DISPONIBLE", 2.0, null)
	
	return current_shop_instance

func _get_shop_spawn_position() -> Vector3:
	var spawn_node = get_node_or_null("ShopSpawnPoint")
	if spawn_node:
		return spawn_node.global_position
	
	if player and is_instance_valid(player):
		var player_pos = player.global_position
		var offset = Vector3(randf_range(3, 5), 0, randf_range(3, 5))
		return player_pos + offset
	
	return Vector3(0, 0, 5)

func _cleanup_shops():
	var all_shops = get_tree().get_nodes_in_group("Shop")
	for shop in all_shops:
		if is_instance_valid(shop):
			if shop.has_method("close_shop"):
				shop.close_shop()
			shop.queue_free()
	
	current_shop_instance = null

func _get_current_wave_config() -> Dictionary:
	if not base_waves.has(current_wave):
		return {}
	
	var base_config = base_waves[current_wave].duplicate()
	
	if current_cycle > 1:
		if base_config.has("enemies"):
			for enemy_type in base_config["enemies"].keys():
				var original_count = base_config["enemies"][enemy_type]
				base_config["enemies"][enemy_type] = original_count * current_cycle
		
		var total_enemies = _count_total_enemies(base_config["enemies"])
		base_config["time_multiplier"] = min(1.5, 1.0 + (current_cycle - 1) * 0.1)
	
	return base_config

func _spawn_enemies_from_config(enemies_config: Dictionary):
	var total_spawned = 0
	var all_enemies_to_spawn = []
	
	for enemy_type in enemies_config.keys():
		var count = enemies_config[enemy_type]
		for i in range(count):
			all_enemies_to_spawn.append(enemy_type)
	
	all_enemies_to_spawn.shuffle()
	
	if enemy_spawner and enemy_spawner.has_method("spawn_enemies_batch"):
		await enemy_spawner.spawn_enemies_batch(all_enemies_to_spawn)
		total_spawned = all_enemies_to_spawn.size()
	else:
		for i in range(all_enemies_to_spawn.size()):
			var enemy_type = all_enemies_to_spawn[i]
			
			if enemy_spawner:
				var original_mode = enemy_spawner.spawn_mode
				var original_specific = enemy_spawner.specific_enemy_type
				
				enemy_spawner.spawn_mode = enemy_spawner.SpawnMode.SPECIFIC
				enemy_spawner.specific_enemy_type = enemy_type
				
				enemy_spawner.spawn_enemy()
				total_spawned += 1
				
				enemy_spawner.spawn_mode = original_mode
				enemy_spawner.specific_enemy_type = original_specific
			
			if i < all_enemies_to_spawn.size() - 1:
				var delay = 0.2
				match enemy_type:
					"tank", "berserker":
						delay = 0.4
					"fast", "rusher":
						delay = 0.15
					_:
						delay = 0.25
				await get_tree().create_timer(delay).timeout
	
	return total_spawned

func _spawn_item(item_path: String):
	if not ResourceLoader.exists(item_path):
		return
	
	var item_scene = load(item_path)
	if not item_scene:
		return
	
	var item = item_scene.instantiate()
	
	var spawn_position = Vector3.ZERO
	var spawn_node = get_node_or_null("ItemSpawnPoint")
	if spawn_node:
		spawn_position = spawn_node.global_position
	else:
		if player:
			spawn_position = player.global_position + Vector3(randf_range(-3, 3), 1, randf_range(-3, 3))
	
	item.global_position = spawn_position
	get_parent().add_child(item)

func _handle_special_wave(wave_config: Dictionary):
	if wave_config["items"].size() > 0:
		var shop_path = wave_config["items"][0]
		if shop_path.contains("Shop"):
			if not is_shop_active:
				_spawn_temporary_shop()
		else:
			await get_tree().create_timer(2.0).timeout
			_complete_special_wave()
	else:
		_complete_special_wave()

func _complete_special_wave():
	wave_completed.emit(current_wave)
	current_wave += 1
	
	if current_wave > 5:
		current_wave = 1
		current_cycle += 1
		_check_and_request_map_change()
	
	wait_timer.start(wait_between_waves)

# 🔥 FUNCIÓN CORREGIDA: on_shop_timer_timeout
func _on_shop_timer_timeout():
	print("⏰ [WaveManager] Timer de tienda expirado")
	is_shop_active = false
	_cleanup_shops()
	
	if subtitle_manager:
		subtitle_manager.display("🏪 TIENDA CERRADA", 1.5, null)
	
	# 🔥 Si era la tienda final (oleada 5), completar el juego
	if current_wave == 5 and has_spawned_final_shop:
		print("🎉 WaveManager: Tienda final cerrada por timeout - COMPLETANDO JUEGO")
		_complete_game()
		return
	
	# Para tiendas normales, iniciar siguiente oleada
	if not is_game_complete and current_wave != 5:
		wait_timer.start(wait_between_waves)
	
	# Si la tienda no era la final pero por alguna razón estamos en wave 5, completar igual
	if current_wave == 5 and not is_game_complete:
		_complete_game()

func _on_wave_timer_timeout():
	if is_wave_active and current_wave_enemies > 0:
		_show_wave_failed_subtitle()
		wave_failed.emit(current_wave)
		if player and player.has_method("die"):
			player.die()
		is_wave_active = false

# 🔥 FUNCIÓN PRINCIPAL CORREGIDA: on_wave_completed
func _on_wave_completed():
	if is_completing_wave or is_game_complete:
		print("⚠️ WaveManager: Ya procesando completion o juego completado")
		return
	
	is_completing_wave = true
	
	print("🏁 WaveManager: Completando oleada ", current_wave)
	
	_show_wave_complete_subtitle()
	
	await get_tree().create_timer(0.5).timeout
	
	wave_completed.emit(current_wave)
	is_wave_active = false
	_give_wave_reward()
	
	# 🔥 VERIFICAR SI ES LA ÚLTIMA OLEADA (5)
	if current_wave == 5:
		print("🏁 WaveManager: ¡ÚLTIMA OLEADA COMPLETADA!")
		is_completing_wave = false
		
		# La tienda ya se spawneó en start_next_wave()
		print("⏳ Esperando que el jugador cierre la tienda o que termine el timer...")
		
		# NO avanzamos a siguiente oleada
		# Solo esperamos a que la tienda final se cierre (ya sea por timer o manual)
		return
	
	# 🔥 PROGRESIÓN NORMAL (oleadas 1-4)
	current_wave += 1
	print("🏁 WaveManager: Avanzando a oleada ", current_wave)
	
	var was_cycle_completed = false
	if current_wave > 5:
		current_wave = 1
		current_cycle += 1
		was_cycle_completed = true
	
	var should_change_map = false
	
	if enable_map_change_on_cycle_complete and was_cycle_completed:
		should_change_map = true
	elif enable_map_change_on_wave_complete:
		should_change_map = true
	
	is_completing_wave = false
	
	if should_change_map:
		await _request_map_change()
	else:
		if subtitle_manager and wait_between_waves > 1.0:
			subtitle_manager.display(
				"⏳ Próxima oleada en " + str(int(wait_between_waves)) + " segundos",
				wait_between_waves - 0.5,
				null
			)
		wait_timer.start(wait_between_waves)

# 🔥 NUEVA FUNCIÓN: Completar el juego
func _complete_game():
	if is_game_complete:
		return
	
	print("🎉 WaveManager: ¡JUEGO COMPLETADO!")
	is_game_complete = true
	is_wave_active = false
	is_shop_active = false
	
	# Opcional: Notificar al GameDirector
	var game_director = get_tree().get_first_node_in_group("GameDirector")
	if game_director and game_director.has_method("on_cycle_completed"):
		game_director.on_cycle_completed(current_cycle)
	
	if subtitle_manager:
		subtitle_manager.display(
			"🎉 ¡FELICITACIONES! Has completado todas las oleadas 🎉\nGracias por jugar",
			5.0,
			null
		)
	
	# Opcional: Pausar el juego después de 5 segundos
	await get_tree().create_timer(5.0).timeout
	get_tree().paused = true

func _check_and_request_map_change():
	if enable_map_change_on_cycle_complete and current_cycle > 1:
		await _request_map_change()
	elif enable_map_change_on_wave_complete:
		await _request_map_change()

func _request_map_change():
	if is_changing_map:
		return
	
	if not object_spawner or not is_instance_valid(object_spawner):
		_find_object_spawner()
		await get_tree().process_frame
		if not object_spawner:
			return
	
	if not enable_map_change_on_wave_complete and not enable_map_change_on_cycle_complete:
		return
	
	_show_map_change_subtitle()
	
	is_changing_map = true
	map_change_requested.emit(current_cycle)
	
	if show_transition_effect:
		_show_map_transition_effect()
	
	await get_tree().create_timer(map_change_delay).timeout
	
	if not object_spawner or not is_instance_valid(object_spawner):
		is_changing_map = false
		return
	
	var new_map_position = _get_new_map_position()
	await object_spawner.generate_level_objects(new_map_position, current_cycle)
	_teleport_player_to_map_center(new_map_position)
	
	if enemy_spawner and enemy_spawner.has_method("clear_all_enemies"):
		enemy_spawner.clear_all_enemies()
	
	is_changing_map = false
	map_change_completed.emit()
	
	await get_tree().create_timer(1.0).timeout
	start_next_wave()

func _get_new_map_position() -> Vector3:
	if player and is_instance_valid(player):
		return player.global_position
	return Vector3(0, 0, 0)

func _teleport_player_to_map_center(map_center: Vector3):
	if not player or not is_instance_valid(player):
		return
	
	var target_position = Vector3(map_center.x, map_center.y + 1.5, map_center.z)
	
	if player.has_method("teleport"):
		player.teleport(target_position)
	else:
		player.global_position = target_position

func _show_map_transition_effect():
	var ui = get_tree().get_first_node_in_group("PlayerUI")
	if ui and ui.has_method("show_notification"):
		ui.show_notification("¡Cambiando de mapa!", 2.0)
	
	var color_rect = get_tree().get_first_node_in_group("TransitionEffect")
	if color_rect:
		color_rect.visible = true
		var tween = create_tween()
		tween.tween_property(color_rect, "modulate", Color(0, 0, 0, 1), 0.5)
		await get_tree().create_timer(1.0).timeout
		tween.tween_property(color_rect, "modulate", Color(0, 0, 0, 0), 0.5)

func _on_wait_timer_timeout():
	if is_shop_active:
		pass
	elif is_changing_map:
		pass
	elif is_game_complete:
		pass
	else:
		start_next_wave()

func _give_wave_reward():
	if not player:
		return
	
	var base_reward = 100 * current_cycle
	var time_bonus = 0
	
	if wave_timer.time_left > 0:
		time_bonus = int(wave_timer.time_left * 10)
	
	var total_reward = base_reward + time_bonus
	
	if player.has_method("add_money"):
		player.add_money(total_reward, "wave_complete")

func _count_total_enemies(enemies_config: Dictionary) -> int:
	var total = 0
	for count in enemies_config.values():
		total += count
	return total

func _update_ui():
	if not ui_timer_label or not ui_enemies_label or not ui_wave_label:
		var ui = get_tree().get_first_node_in_group("PlayerUI")
		if ui:
			if not ui_timer_label:
				ui_timer_label = ui.get_node_or_null("TimerLabel")
			if not ui_enemies_label:
				ui_enemies_label = ui.get_node_or_null("EnemiesLabel")
			if not ui_wave_label:
				ui_wave_label = ui.get_node_or_null("WaveLabel")
	
	if ui_enemies_label and is_instance_valid(ui_enemies_label):
		var alive = 0
		if enemy_spawner and enemy_spawner.has_method("get_enemy_count"):
			alive = enemy_spawner.get_enemy_count()
		else:
			alive = get_tree().get_nodes_in_group("Enemy").size()
		ui_enemies_label.text = "Enemigos: " + str(alive) + " / " + str(current_wave_enemies)
	
	if ui_wave_label and is_instance_valid(ui_wave_label):
		var wave_text = "Oleada: " + str(current_wave) + " (Ciclo " + str(current_cycle) + ")"
		if is_changing_map:
			wave_text += " 🗺️"
		if is_game_complete:
			wave_text += " 🎉 COMPLETADO 🎉"
		ui_wave_label.text = wave_text
	
	if ui_timer_label and is_instance_valid(ui_timer_label):
		if is_wave_active:
			var time_left = wave_timer.time_left
			ui_timer_label.text = "Tiempo: " + str(int(time_left)) + "s"
			
			if time_left <= 10:
				ui_timer_label.modulate = Color.RED
			else:
				ui_timer_label.modulate = Color.WHITE
		else:
			ui_timer_label.text = "Tiempo: --s"

func _process(delta):
	if is_wave_active and wave_timer.time_left > 0:
		_update_ui()
		timer_updated.emit(wave_timer.time_left, wave_timer.wait_time)
		
		var alive = 0
		if enemy_spawner and enemy_spawner.has_method("get_enemy_count"):
			alive = enemy_spawner.get_enemy_count()
		else:
			alive = get_tree().get_nodes_in_group("Enemy").size()
		
		enemies_remaining.emit(alive, current_wave_enemies)
		
		if Engine.get_frames_drawn() % 10 == 0:
			if alive != current_wave_enemies:
				current_wave_enemies = alive
				_update_ui()
			
			if alive == 0 and is_wave_active and not is_shop_active and not is_game_complete and not is_completing_wave:
				_on_wave_completed()

func get_current_wave_info() -> Dictionary:
	return {
		"wave": current_wave,
		"cycle": current_cycle,
		"enemies_remaining": get_tree().get_nodes_in_group("Enemy").size(),
		"time_remaining": wave_timer.time_left if is_wave_active else 0,
		"is_active": is_wave_active,
		"is_changing_map": is_changing_map,
		"is_game_complete": is_game_complete
	}

func skip_wave():
	if is_wave_active:
		var enemies = get_tree().get_nodes_in_group("Enemy")
		for enemy in enemies:
			enemy.queue_free()
		_on_wave_completed()

func debug_check_state():
	print("\n=== WAVEMANAGER DEBUG ===")
	print("is_wave_active: ", is_wave_active)
	print("is_shop_active: ", is_shop_active)
	print("is_changing_map: ", is_changing_map)
	print("is_game_complete: ", is_game_complete)
	print("is_completing_wave: ", is_completing_wave)
	print("current_wave: ", current_wave)
	print("current_cycle: ", current_cycle)
	print("has_spawned_final_shop: ", has_spawned_final_shop)
	print("shop_duration: ", shop_duration)
	
	var alive_enemies = 0
	if enemy_spawner and enemy_spawner.has_method("get_enemy_count"):
		alive_enemies = enemy_spawner.get_enemy_count()
	else:
		alive_enemies = get_tree().get_nodes_in_group("Enemy").size()
	
	print("current_wave_enemies: ", current_wave_enemies)
	print("Enemigos vivos: ", alive_enemies)
	print("Tienda activa: ", current_shop_instance != null and is_instance_valid(current_shop_instance))
	
	print("Configuración cambio de mapa:")
	print("  enable_map_change_on_wave_complete: ", enable_map_change_on_wave_complete)
	print("  enable_map_change_on_cycle_complete: ", enable_map_change_on_cycle_complete)
	print("  object_spawner: ", object_spawner != null)
	if object_spawner:
		print("  object_spawner nombre: ", object_spawner.name)
	
	print("Configuración subtítulos:")
	print("  enable_wave_subtitles: ", enable_wave_subtitles)
	print("  subtitle_manager: ", subtitle_manager != null)
	print("===========================\n")

func _force_check_wave():
	if not is_wave_active:
		return
	
	var alive = 0
	if enemy_spawner and enemy_spawner.has_method("get_enemy_count"):
		alive = enemy_spawner.get_enemy_count()
	else:
		alive = get_tree().get_nodes_in_group("Enemy").size()
	
	if alive != current_wave_enemies:
		current_wave_enemies = alive
		_update_ui()
	
	if alive == 0 and current_wave_enemies == 0 and not is_game_complete and not is_completing_wave:
		_on_wave_completed()

func _full_game_reset():
	if player and player.has_method("_force_full_reset"):
		player._force_full_reset()
	
	current_wave = 1
	current_cycle = 1
	current_wave_enemies = 0
	is_wave_active = false
	is_shop_active = false
	is_changing_map = false
	is_game_complete = false
	is_completing_wave = false
	has_spawned_final_shop = false
	
	_cleanup_shops()
	
	if enemy_spawner and enemy_spawner.has_method("clear_all_enemies"):
		enemy_spawner.clear_all_enemies()
	
	wave_timer.stop()
	shop_timer.stop()
	wait_timer.stop()
	
	var game_over_menu = get_tree().get_first_node_in_group("GameOverMenu")
	if game_over_menu and game_over_menu.has_method("show_menu"):
		game_over_menu.show_menu()
	else:
		get_tree().change_scene_to_file("res://Resource/scenes/ui/DifficultySelector.tscn")

func set_enable_map_change_on_wave_complete(enabled: bool):
	enable_map_change_on_wave_complete = enabled

func set_enable_map_change_on_cycle_complete(enabled: bool):
	enable_map_change_on_cycle_complete = enabled

func force_map_change():
	if not is_changing_map:
		await _request_map_change()

# 🔥 FUNCIÓN PARA CERRAR TIENDA MANUALMENTE (llamar desde Shop.gd)
func close_shop_manually():
	if is_shop_active and current_wave == 5 and has_spawned_final_shop:
		print("🏪 Cerrando tienda final manualmente")
		is_shop_active = false
		_cleanup_shops()
		_complete_game()
