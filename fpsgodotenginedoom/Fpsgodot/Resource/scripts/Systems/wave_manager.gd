extends Node3D

signal wave_started(wave_number: int)
signal wave_completed(wave_number: int)
signal wave_failed(wave_number: int)
signal timer_updated(current_time: float, total_time: float)
signal enemies_remaining(remaining: int, total: int)
signal map_change_requested(cycle: int)
signal map_change_completed()

@export var enemy_spawn_points: Array[Node3D] = []
@export var use_random_spawn_points: bool = true
@export var wave_timer_duration: float = 600.0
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
var max_concurrent_enemies: int = 40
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
var _ui_update_counter: int = 0

# ARMAS QUE SE SPAWNEAN CADA 10 OLEADAS
var weapon_waves: Dictionary = {
	10: {"path": "res://Resource/scenes/items/PistolaPickup.tscn", "name": "Pistola"},
	20: {"path": "res://Resource/scenes/items/ShotgunPickup.tscn", "name": "Escopeta"},
	30: {"path": "res://Resource/scenes/items/GrenadeLauncherPickup.tscn", "name": "Lanzagranadas"},
	40: {"path": "res://Resource/scenes/items/VampireRiflePickup.tscn", "name": "Rifle Vampiro"}  # Ajusta la ruta si es diferente
}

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

# ============ NUEVA LÓGICA DE ENEMIGOS POR OLEADA ============
func _get_enemy_config_for_wave(wave: int) -> Dictionary:
	var config = {}
	
	# Configuración según el rango de oleadas
	match wave:
		# Oleadas 1-10: Solo básicos (cantidad = número de oleada)
		_ when wave >= 1 and wave <= 10:
			config["basic"] = wave
		
		# Oleadas 11-20: Básicos + Sniper (básicos = wave - 9)
		_ when wave >= 11 and wave <= 20:
			config["basic"] = wave - 9  # wave 11 = 2, wave 20 = 11
			config["sniper"] = 1
		
		# Oleadas 21-30: Básicos + Healer (básicos = wave - 19)
		_ when wave >= 21 and wave <= 30:
			config["basic"] = wave - 19  # wave 21 = 2, wave 30 = 11
			config["healer"] = 1
		
		# Oleadas 31-40: Básicos + Healer + Sniper (básicos = wave - 29)
		_ when wave >= 31 and wave <= 40:
			config["basic"] = wave - 29  # wave 31 = 2, wave 40 = 11
			config["healer"] = 1
			config["sniper"] = 1
		
		# Oleadas 41-50: Básicos + Grenadier + Healer + Tank + Sniper
		_ when wave >= 41 and wave <= 50:
			config["basic"] = wave - 40  # wave 41 = 1, wave 50 = 10
			config["grenadier"] = 1
			config["healer"] = 1
			config["tank"] = 1
			config["sniper"] = 1
		
		# Oleadas 51+: Básicos + Grenadier + Healer + Tank + Sniper (básicos = 10 máximo)
		_ when wave >= 51:
			config["basic"] = 10
			config["grenadier"] = 1
			config["healer"] = 1
			config["tank"] = 1
			config["sniper"] = 1
	
	# Ajustes específicos para las oleadas clave
	if wave == 1:
		config["basic"] = 1
	elif wave == 2:
		config["basic"] = 2
	elif wave == 11:
		config["basic"] = 1
		config["sniper"] = 1
	elif wave == 12:
		config["basic"] = 2
		config["sniper"] = 1
	elif wave == 21:
		config["basic"] = 1
		config["healer"] = 1
	elif wave == 30:
		config["basic"] = 10
		config["healer"] = 1
	elif wave == 31:
		config["basic"] = 1
		config["healer"] = 1
		config["sniper"] = 1
	elif wave == 40:
		config["basic"] = 10
		config["healer"] = 1
		config["sniper"] = 1
	elif wave == 41:
		config["basic"] = 1
		config["grenadier"] = 1
		config["healer"] = 1
		config["tank"] = 1
		config["sniper"] = 1
	elif wave == 51:
		config["basic"] = 1
		config["grenadier"] = 1
		config["healer"] = 1
		config["tank"] = 1
		config["sniper"] = 1
	
	# Limitar básicos a 10
	if config.has("basic"):
		config["basic"] = clamp(config["basic"], 1, 10)
	
	print("📊 Wave ", wave, " Enemy Config: ", config)
	return config

# ============ SPAWNEAR ARMA COMO PICKUP ============
func _spawn_weapon_pickup(weapon_path: String, weapon_name: String):
	if not ResourceLoader.exists(weapon_path):
		print("❌ No se encontró la escena del arma: ", weapon_path)
		return
	
	var weapon_scene = load(weapon_path)
	if not weapon_scene:
		print("❌ No se pudo cargar el arma: ", weapon_path)
		return
	
	var weapon_pickup = weapon_scene.instantiate()
	
	# Posicionar cerca del jugador
	var spawn_position = Vector3.ZERO
	if player and is_instance_valid(player):
		spawn_position = player.global_position + Vector3(randf_range(-2, 2), 1, randf_range(-2, 2))
	else:
		spawn_position = Vector3(0, 1, 0)
	
	weapon_pickup.global_position = spawn_position
	get_parent().add_child(weapon_pickup)
	
	print("🔫 ARMA SPAWNEADA: ", weapon_name)
	
	# Mostrar subtítulo
	if enable_wave_subtitles and subtitle_manager:
		subtitle_manager.display_subtitle("🔫 ¡ARMA DESBLOQUEADA!\n📦 " + weapon_name + " ha aparecido en el suelo", 4.0, null)

# ============ VERIFICAR Y SPAWNEAR ARMA SI CORRESPONDE ============
func _check_and_spawn_wave_weapon(wave: int):
	if weapon_waves.has(wave):
		var weapon_info = weapon_waves[wave]
		print("🎁 ¡Oleada ", wave, " completada! Recompensa: ", weapon_info["name"])
		_spawn_weapon_pickup(weapon_info["path"], weapon_info["name"])

# ============ MOSTRAR SUBTÍTULOS ============
func _show_wave_start_subtitle():
	if not enable_wave_subtitles or not subtitle_manager:
		return
	
	var enemy_config = _get_enemy_config_for_wave(current_wave)
	var enemy_text = ""
	
	var enemy_names = {
		"basic": "Básicos",
		"sniper": "Francotiradores",
		"healer": "Curanderos",
		"grenadier": "Granaderos",
		"tank": "Tanques"
	}
	
	var parts = []
	for enemy_type in enemy_config:
		var count = enemy_config[enemy_type]
		if count > 0:
			var name = enemy_names.get(enemy_type, enemy_type.capitalize())
			parts.append(str(count) + " " + name)
	
	if parts.size() > 0:
		enemy_text = "\n📊 " + ", ".join(parts)
	
	var subtitle_text = "🌊 OLEADA " + str(current_wave) + enemy_text
	
	if current_cycle > 1:
		subtitle_text += " (Ciclo " + str(current_cycle) + ")"
	
	subtitle_manager.display_subtitle(subtitle_text, wave_start_subtitle_duration, wave_start_sound)

func _show_wave_complete_subtitle():
	if not enable_wave_subtitles or not subtitle_manager:
		return
	
	var subtitle_text = "✅ ¡OLEADA " + str(current_wave) + " SUPERADA!"
	
	if weapon_waves.has(current_wave):
		subtitle_text += "\n🎁 +" + weapon_waves[current_wave]["name"]
	
	subtitle_manager.display_subtitle(subtitle_text, wave_complete_subtitle_duration, wave_complete_sound)

func _show_wave_failed_subtitle():
	if not enable_wave_subtitles or not subtitle_manager:
		return
	
	var subtitle_text = "💀 ¡OLEADA " + str(current_wave) + " FALLIDA! 💀"
	subtitle_manager.display_subtitle(subtitle_text, wave_failed_subtitle_duration, wave_failed_sound)

func _show_map_change_subtitle():
	if not enable_wave_subtitles or not subtitle_manager:
		return
	
	var subtitle_text = "🗺️ GENERANDO NUEVO MAPA... Ciclo " + str(current_cycle)
	subtitle_manager.display_subtitle(subtitle_text, 3.0, null)

func _find_subtitle_manager():
	var potential = get_tree().get_first_node_in_group("SubtitleManager")
	if potential:
		subtitle_manager = potential

func _find_object_spawner():
	if object_spawner_path and not object_spawner_path.is_empty():
		var node = get_node(object_spawner_path)
		if node and node.has_method("generate_level_objects"):
			object_spawner = node
			return true
	
	object_spawner = get_tree().get_first_node_in_group("ObjectSpawner")
	if object_spawner:
		return true
	
	var all_nodes = get_tree().get_nodes_in_group("")
	for node in all_nodes:
		if node.has_method("generate_level_objects") and node.has_method("get_spawn_count"):
			object_spawner = node
			return true
	
	for node in all_nodes:
		if "ObjectSpawner" in node.name or "Spawner" in node.name:
			if node.has_method("generate_level_objects"):
				object_spawner = node
				return true
	
	return false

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
	
	if is_wave_active or is_shop_active or is_changing_map:
		return
	
	is_starting_wave = true
	
	_show_wave_start_subtitle()
	
	if enemy_spawner and enemy_spawner.has_method("clear_all_enemies"):
		enemy_spawner.clear_all_enemies()
	
	# OBTENER CONFIGURACIÓN DE ENEMIGOS SEGÚN LA OLEADA
	var enemies_config = _get_enemy_config_for_wave(current_wave)
	
	# Verificar si es oleada de tienda (cada 5 oleadas)
	var is_shop_wave = (current_wave % 5 == 0) and current_wave != 0
	
	if is_shop_wave:
		_cleanup_shops()
		_spawn_temporary_shop()
	
	# Spawnear enemigos
	if not enemies_config.is_empty():
		await _spawn_enemies_from_config(enemies_config)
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
	
	wave_started.emit(current_wave)
	is_starting_wave = false

func _spawn_temporary_shop():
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
	
	is_shop_active = true
	shop_timer.start(shop_duration)
	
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

func _spawn_enemies_from_config(enemies_config: Dictionary):
	var current_enemies = get_tree().get_nodes_in_group("Enemy").size()
	var enemies_to_spawn_total = _count_total_enemies(enemies_config)
	
	var available_slots = max_concurrent_enemies - current_enemies
	if available_slots <= 0:
		print("⚠️ Máximo de enemigos alcanzado (", max_concurrent_enemies, "), no se spawnean más")
		return 0
	
	if enemies_to_spawn_total > available_slots:
		print("⚠️ Limitando spawn de ", enemies_to_spawn_total, " enemigos a ", available_slots)
		enemies_to_spawn_total = available_slots
	
	var total_spawned = 0
	var all_enemies_to_spawn = []
	
	for enemy_type in enemies_config.keys():
		var count = enemies_config[enemy_type]
		for i in range(count):
			if total_spawned >= enemies_to_spawn_total:
				break
			all_enemies_to_spawn.append(enemy_type)
			total_spawned += 1
		if total_spawned >= enemies_to_spawn_total:
			break
	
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

func _on_shop_timer_timeout():
	print("⏰ [WaveManager] Timer de tienda expirado")
	is_shop_active = false
	_cleanup_shops()
	wait_timer.start(wait_between_waves)

func _on_wave_timer_timeout():
	if is_wave_active and current_wave_enemies > 0:
		_show_wave_failed_subtitle()
		wave_failed.emit(current_wave)
		if player and player.has_method("die"):
			player.die()
		is_wave_active = false

func _on_wave_completed():
	_show_wave_complete_subtitle()
	
	# VERIFICAR Y SPAWNEAR ARMA SI CORRESPONDE
	_check_and_spawn_wave_weapon(current_wave)
	
	wave_completed.emit(current_wave)
	is_wave_active = false
	_give_wave_reward()
	
	current_wave += 1
	
	# Ciclo completo cada 50 oleadas (opcional)
	var was_cycle_completed = false
	if current_wave > 50:
		current_wave = 1
		current_cycle += 1
		was_cycle_completed = true
	
	var should_change_map = false
	
	if enable_map_change_on_cycle_complete and was_cycle_completed:
		should_change_map = true
	elif enable_map_change_on_wave_complete:
		should_change_map = true
	
	if should_change_map:
		await _request_map_change()
	else:
		wait_timer.start(wait_between_waves)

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
		
		if weapon_waves.has(current_wave):
			wave_text += " 🎁 +" + weapon_waves[current_wave]["name"]
		
		if is_changing_map:
			wave_text += " 🗺️"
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
	_ui_update_counter += 1
	if _ui_update_counter >= 3:
		_ui_update_counter = 0
		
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
				
				if alive == 0 and is_wave_active and not is_shop_active:
					_on_wave_completed()

func get_current_wave_info() -> Dictionary:
	return {
		"wave": current_wave,
		"cycle": current_cycle,
		"enemies_remaining": get_tree().get_nodes_in_group("Enemy").size(),
		"time_remaining": wave_timer.time_left if is_wave_active else 0,
		"is_active": is_wave_active,
		"is_changing_map": is_changing_map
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
	print("current_wave: ", current_wave)
	print("current_cycle: ", current_cycle)
	
	var alive_enemies = 0
	if enemy_spawner and enemy_spawner.has_method("get_enemy_count"):
		alive_enemies = enemy_spawner.get_enemy_count()
	else:
		alive_enemies = get_tree().get_nodes_in_group("Enemy").size()
	
	print("current_wave_enemies: ", current_wave_enemies)
	print("Enemigos vivos: ", alive_enemies)
	
	var enemy_config = _get_enemy_config_for_wave(current_wave)
	print("Configuración enemigos para oleada ", current_wave, ": ", enemy_config)
	
	if weapon_waves.has(current_wave):
		print("🎁 Esta oleada da arma: ", weapon_waves[current_wave]["name"])
	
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
	
	if alive == 0 and current_wave_enemies == 0:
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

func is_wave_5_active() -> bool:
	return current_wave == 5 and (is_wave_active or is_shop_active)

func set_max_concurrent_enemies(max_enemies: int):
	max_concurrent_enemies = max_enemies
	print("⚡ WaveManager: Máximo de enemigos cambiado a ", max_enemies)

# Función de depuración para probar una oleada específica
func debug_test_wave(wave: int):
	print("🧪 Probando configuración de oleada ", wave)
	var config = _get_enemy_config_for_wave(wave)
	print("Resultado: ", config)
	return config

func get_weapon_waves() -> Dictionary:
	return weapon_waves
