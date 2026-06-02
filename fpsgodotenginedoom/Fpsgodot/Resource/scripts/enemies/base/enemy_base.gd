extends CharacterBody3D
class_name BaseEnemy

signal died()
signal damaged(amount: int)
signal killed(experience: int)
signal state_changed(old_state: String, new_state: String)
signal target_acquired()
signal target_lost()
signal target_updated(position: Vector3)
signal enemy_hit(damage: int)
signal enemy_special_action(type: String, action: String)
signal enemy_killed(experience: int)
signal enemy_spoke(text: String, speaker_type: String)

var combat_effect_component: CombatEffectComponent
var health_component: HealthComponent
var movement_component: MovementComponent
var vision_component: VisionComponent
var animation_component: AnimationComponent
var audio_component: AudioComponent
var drop_component: DropComponent
var buff_component: BuffComponent
var lod_system: LODSystem
var knockback_component: KnockbackComponent
var death_animation_component: DeathAnimationComponent
var outline_material: StandardMaterial3D = null
var particle_pool: Node = null
var gore_pool: Node = null
var current_behavior: EnemyBehavior
var behaviors: Dictionary = {}

var enemy_type: String = "basic"
var _is_dead: bool = false
var enemy_stats: EnemyStats
var target: Node3D

var _fight_flight_decision_made: bool = false
var _fight_flight_choice: String = ""

@export var stats_resource: Resource
@export var type_override: String = ""
@export var avoidance_radius: float = 2.5
@export var avoidance_strength: float = 8.0

var has_spoken_on_death: bool = false
var has_spoken_on_damage: bool = false
var has_spoken_low_health: bool = false
var has_triggered_critical: bool = false

var _cached_enemies: Array = []
var _last_cache_update: float = 0
var _cache_update_interval: float = 0.5

func _ready():
	configure_collisions()
	
	add_to_group("Enemy")
	add_to_group("Enemigo")
	
	particle_pool = get_node("/root/ParticlePool")
	gore_pool = get_node("/root/GorePool")
	
	await get_tree().process_frame
	
	if stats_resource and stats_resource is EnemyStats:
		enemy_stats = stats_resource
	else:
		enemy_stats = load_default_stats()
	
	if type_override != "":
		enemy_type = type_override
	
	enemy_stats.spawn_position = global_position
	
	setup_components()
	setup_behaviors()
	_ensure_highlight_component()
	
	if enemy_stats.is_passive:
		change_behavior("passive")
	else:
		change_behavior("idle")
	
	if not target:
		target = get_tree().get_first_node_in_group("Player")

func configure_collisions():
	collision_layer = 1
	collision_mask = 1 | 2 | 4

func load_default_stats() -> EnemyStats:
	var stats = EnemyStats.new()
	stats.max_health = 100
	stats.damage = 5
	stats.speed = 5.0
	stats.attack_range = 3.0
	stats.attack_cooldown = 2.0
	stats.vision_range = 20.0
	stats.vision_angle = 120.0
	stats.experience_value = 25
	return stats

func get_vision_range() -> float:
	if enemy_stats:
		return enemy_stats.vision_range
	return 20.0

# En BaseEnemy.gd - Reemplazar el método setup_components()

func setup_components():
	health_component = HealthComponent.new()
	health_component.initialize(enemy_stats.max_health)
	health_component.damage_reduction = enemy_stats.get_stat("damage_reduction", 0.0)
	health_component.died.connect(_on_died)
	health_component.damaged.connect(_on_damaged)
	add_child(health_component)
	
	movement_component = MovementComponent.new()
	movement_component.speed = enemy_stats.speed
	var gravity_value = 30.0
	if enemy_stats and enemy_stats.has_stat("gravity"):
		gravity_value = enemy_stats.get_stat("gravity")
	movement_component.gravity = gravity_value
	add_child(movement_component)
	print("⚡ [", enemy_type, "] Gravedad configurada: ", movement_component.gravity)
	
	vision_component = VisionComponent.new()
	vision_component.range = enemy_stats.vision_range
	vision_component.angle = enemy_stats.vision_angle
	vision_component.target = target
	add_child(vision_component)
	
	animation_component = AnimationComponent.new()
	if has_node("AnimatedSprite3D"):
		animation_component.animated_sprite = $AnimatedSprite3D
	animation_component.enemy_type = enemy_type
	add_child(animation_component)
	
	audio_component = AudioComponent.new()
	if has_node("AudioStreamPlayer3D"):
		audio_component.audio_player = $AudioStreamPlayer3D
	add_child(audio_component)
	
	drop_component = DropComponent.new()
	match enemy_type:
		"basic", "fast", "rusher", "stalker", "berserker":
			drop_component.set_enemy_type(DropComponent.EnemyType.BASIC)
			drop_component.set_drop_chance(0.5)
		"sniper":
			drop_component.set_enemy_type(DropComponent.EnemyType.SNIPER)
			drop_component.set_drop_chance(0.3)
		"grenadier":
			drop_component.set_enemy_type(DropComponent.EnemyType.GRENADIER)
			drop_component.set_drop_chance(0.4)
		"technician":
			drop_component.set_enemy_type(DropComponent.EnemyType.TECHNICIAN)
			drop_component.set_drop_chance(0.35)
		"tank":
			drop_component.set_enemy_type(DropComponent.EnemyType.MELEE)
			drop_component.set_drop_chance(0.4)
		"commander":
			drop_component.set_enemy_type(DropComponent.EnemyType.BOSS)
			drop_component.set_drop_chance(0.8)
		_:
			drop_component.set_enemy_type(DropComponent.EnemyType.BASIC)
			drop_component.set_drop_chance(0.5)
	add_child(drop_component)
	
	buff_component = BuffComponent.new()
	add_child(buff_component)
	
	lod_system = LODSystem.new()
	add_child(lod_system)
	
	combat_effect_component = CombatEffectComponent.new()
	add_child(combat_effect_component)
	
	knockback_component = KnockbackComponent.new()
	add_child(knockback_component)
	
	death_animation_component = DeathAnimationComponent.new()
	add_child(death_animation_component)
	
	print("✅ CombatEffectComponent agregado")

# 🔥 NUEVO: Método para cargar stats específicas después de que enemy_stats esté listo
func load_specific_stats():
	# Este método debe ser sobrescrito por las clases hijas (MedicEnemy, etc.)
	pass

func apply_specific_stats() -> void:
	# Por defecto no hace nada - las clases hijas lo sobrescriben
	pass

func setup_behaviors():
	behaviors = {
		"idle": IdleBehavior.new(),
		"patrol": PatrolBehavior.new(),
		"chase": ChaseBehavior.new(),
		"attack": AttackBehavior.new(),
		"flee": FleeBehavior.new(),
		"hit": HitBehavior.new(),
		"dead": DeadBehavior.new(),
		"investigate": InvestigateBehavior.new(),
		"dodge": DodgeBehavior.new(),
		"aim": AimBehavior.new(),
		"throw": ThrowBehavior.new(),
		"heal": HealBehavior.new(),
		"placing_turret": PlaceTurretBehavior.new(),
		"charge": ChargeBehavior.new(),
		"berserk": BerserkBehavior.new(),
		"stealth": StealthBehavior.new(),
		"command": CommandBehavior.new(),
		"civil": CivilBehavior.new(),
		"knocked": KnockedBehavior.new()
	}
	
	print("📋 Behaviors disponibles: ", behaviors.keys())
	
	for behavior_name in behaviors:
		var behavior = behaviors[behavior_name]
		if behavior and behavior.has_method("initialize"):
			behavior.initialize(self)
			add_child(behavior)
			print("✅ Behavior inicializado: ", behavior_name)
		else:
			print("❌ Error inicializando behavior: ", behavior_name)

func change_behavior(behavior_name: String):
	if current_behavior:
		current_behavior.exit()
	
	if animation_component and animation_component.has_method("process"):
		animation_component.is_in_hit_animation = false
		animation_component.hit_animation_timer = 0.0
	
	current_behavior = behaviors.get(behavior_name)
	if current_behavior:
		current_behavior.enter()
		state_changed.emit("", behavior_name)

func _physics_process(delta):
	if _is_dead:
		return
	
	if combat_effect_component and combat_effect_component.is_launched:
		if movement_component:
			movement_component.apply_movement()
		move_and_slide()
		return
	
	if combat_effect_component and combat_effect_component.is_affected():
		if current_behavior and current_behavior.get_state_name() != "knocked":
			change_behavior("knocked")
		
		if movement_component:
			movement_component.apply_movement()
		
		move_and_slide()
		return
	
	if enemy_type == "civil":
		if current_behavior:
			current_behavior.update(delta)
		
		if movement_component:
			movement_component.apply_gravity(delta)
			movement_component.apply_movement()
		
		move_and_slide()
		
		if animation_component and current_behavior:
			var move_direction = movement_component.get_velocity()
			if move_direction.length() > 0.5:
				animation_component.update_direction_from_movement(move_direction)
			animation_component.update_animation(current_behavior.get_state_name())
		return
	
	var new_target = get_tree().get_first_node_in_group("Player")
	if new_target and is_instance_valid(new_target):
		target = new_target
		if vision_component:
			vision_component.target = target
	
	if lod_system and target:
		var distance = global_position.distance_to(target.global_position)
		lod_system.update_lod(delta, distance)
	
	apply_enemy_avoidance(delta)
	
	if current_behavior:
		current_behavior.update(delta)
	
	if movement_component:
		movement_component.apply_gravity(delta)
		movement_component.apply_movement()
	
	move_and_slide()
	
	if animation_component:
		var current_state_name = current_behavior.get_state_name() if current_behavior else "idle"
		var can_see_player = vision_component and vision_component.can_see_target()
		
		if can_see_player and current_state_name in ["chase", "attack", "aim", "throw"]:
			if target and is_instance_valid(target):
				animation_component.look_at_target(target.global_position)
		elif current_state_name in ["chase", "attack"] and not can_see_player:
			var last_pos = get_last_known_position()
			if last_pos != Vector3.ZERO:
				var direction = (last_pos - global_position).normalized()
				if direction.length() > 0.1:
					var angle = atan2(direction.x, direction.z)
					var dir = animation_component.calculate_direction_from_angle(angle)
					animation_component._set_direction(dir)
		elif current_state_name in ["investigate", "patrol", "idle"]:
			var move_direction = movement_component.get_velocity()
			if move_direction.length() > 0.5:
				animation_component.update_direction_from_movement(move_direction)
		else:
			var move_direction = movement_component.get_velocity()
			if move_direction.length() > 0.5:
				animation_component.update_direction_from_movement(move_direction)
	
	if animation_component:
		if current_behavior:
			animation_component.update_animation(current_behavior.get_state_name())
		else:
			animation_component.update_animation("idle")

func update_enemy_cache():
	var current_time = Time.get_ticks_msec() / 1000.0
	if current_time - _last_cache_update > _cache_update_interval:
		_cached_enemies = get_tree().get_nodes_in_group("Enemy")
		_last_cache_update = current_time

func apply_enemy_avoidance(delta: float) -> void:
	if not movement_component:
		return
	
	if current_behavior:
		var state = current_behavior.get_state_name()
		if state in ["attack", "charge", "throw", "dead"]:
			return
	
	update_enemy_cache()
	
	var avoidance_vector = Vector3.ZERO
	
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		if collider and collider.is_in_group("Enemy"):
			var normal = collision.get_normal()
			avoidance_vector += normal.normalized() * avoidance_strength * 2.0
	
	for other in _cached_enemies:
		if other == self or not is_instance_valid(other):
			continue
		
		if other.has_method("is_dead") and other.is_dead():
			continue
		
		var distance_sq = global_position.distance_squared_to(other.global_position)
		var radius_sq = avoidance_radius * avoidance_radius
		
		if distance_sq < radius_sq and distance_sq > 0.01:
			var distance = sqrt(distance_sq)
			var direction = (global_position - other.global_position).normalized()
			var strength = avoidance_strength * (1.0 - (distance / avoidance_radius))
			avoidance_vector += direction * strength
	
	if avoidance_vector.length() > 0:
		var current_velocity = movement_component.get_velocity()
		var avoidance_force = avoidance_vector * delta
		var new_velocity = current_velocity + avoidance_force
		
		var max_speed = movement_component.get_speed()
		if new_velocity.length() > max_speed:
			new_velocity = new_velocity.normalized() * max_speed
		
		movement_component.velocity = new_velocity

func speak_on_death():
	if has_spoken_on_death:
		return
	
	has_spoken_on_death = true
	
	var subtitle_manager = get_tree().get_first_node_in_group("SubtitleManager")
	if not subtitle_manager:
		return
	
	var death_messages = _get_death_messages_by_type()
	var selected_message = death_messages[randi() % death_messages.size()]
	
	subtitle_manager.display(selected_message, 2.5, null, "enemy")
	
	enemy_spoke.emit(selected_message, "enemy")
	
	var game_director = get_tree().get_first_node_in_group("GameDirector")
	if game_director and game_director.has_method("on_enemy_killed_with_subtitle"):
		game_director.on_enemy_killed_with_subtitle(enemy_type)
	
	print("🗣️ Enemigo ", enemy_type, " habló al morir: ", selected_message)

func speak_on_damage():
	if has_spoken_on_damage:
		return
	
	has_spoken_on_damage = true
	
	var subtitle_manager = get_tree().get_first_node_in_group("SubtitleManager")
	if not subtitle_manager:
		return
	
	var damage_messages = [
		"😖 ¡Duele! ¡Para!",
		"🩸 ¿Por qué... sigues atacando?",
		"😭 ¡Ya no puedo más!",
		"⚠️ ¡Ríndete! ¡No quiero matarte!",
		"💢 ¡Basta ya!"
	]
	
	var selected_message = damage_messages[randi() % damage_messages.size()]
	subtitle_manager.display(selected_message, 2.0, null, "enemy")
	enemy_spoke.emit(selected_message, "enemy")
	
	print("🗣️ Enemigo ", enemy_type, " habló al recibir daño: ", selected_message)

func speak_on_low_health():
	if has_spoken_low_health:
		return
	
	has_spoken_low_health = true
	
	var subtitle_manager = get_tree().get_first_node_in_group("SubtitleManager")
	if not subtitle_manager:
		return
	
	var low_health_messages = [
		"🫀 Mi corazón... se desacelera...",
		"⏳ El tiempo... se acaba...",
		"😔 Al menos... lo intenté...",
		"👋 Adiós... mundo cruel..."
	]
	
	var selected_message = low_health_messages[randi() % low_health_messages.size()]
	subtitle_manager.display(selected_message, 2.0, null, "enemy")
	enemy_spoke.emit(selected_message, "enemy")

func _get_death_messages_by_type() -> Array:
	match enemy_type:
		"basic":
			return [
				"💔 Solo quería proteger mi hogar...",
				"📜 Mi familia me espera...",
				"😢 No elegí esto...",
				"⚰️ Éramos personas antes de esto...",
				"🏠 Solo quiero volver a casa..."
			]
		"sniper":
			return [
				"🎯 Desde lejos... nunca vi su rostro...",
				"🔭 Solo seguía órdenes...",
				"💀 Mi mira... se nubla...",
				"📡 Perdí el objetivo... y la vida..."
			]
		"tank":
			return [
				"🛡️ Mi armadura... no protege del remordimiento...",
				"💪 Me dijeron que era fuerte... pero el sistema me usó...",
				"🏋️ Caigo... como un escudo roto...",
				"🔨 Hasta el hierro... se quiebra..."
			]
		"technician":
			return [
				"🔧 Solo reparaba máquinas... no sabía que yo también era una...",
				"⚙️ El sistema... me reprogramó...",
				"💻 Error crítico... humano detectado...",
				"📀 Formateando... conciencia..."
			]
		"grenadier":
			return [
				"💣 La última explosión... será mi conciencia...",
				"🔥 Todo lo que toco... explota... incluso yo...",
				"🧨 Este pin... lo saco yo mismo...",
				"💥 Al menos... muero con estilo..."
			]
		"berserker":
			return [
				"😤 La furia... se apaga... para siempre...",
				"💢 Mi rabia... no pudo salvarme...",
				"🤬 Maldigo... este ciclo...",
				"🗡️ Mi espada... se rompe conmigo..."
			]
		"commander":
			return [
				"🎖️ Mis soldados... los abandoné...",
				"📋 La misión... fue un fracaso...",
				"⭐ Mi estrella... se apaga...",
				"🏆 El premio... no vale la muerte..."
			]
		_:
			return [
				"💀 El ciclo... continúa sin mí...",
				"😔 Ojalá... hubiera otra forma...",
				"📖 Mi historia... termina aquí...",
				"🌑 La oscuridad... me recibe..."
			]

func _on_died(hit_type: String = "default"):
	if _is_dead:
		return
	
	_is_dead = true
	print("💀 [BaseEnemy] _on_died con hit_type: ", hit_type)
	
	if movement_component:
		movement_component.stop()
		movement_component.velocity = Vector3.ZERO
		movement_component.gravity = 0
	velocity = Vector3.ZERO
	
	collision_layer = 0
	collision_mask = 0
	
	_spawn_death_effect()
	_spawn_gore_effects()
	speak_on_death()
	
	var hc = get_node_or_null("HighlightComponent")
	if hc and hc.has_method("_on_damage_flash_finished"):
		hc._on_damage_flash_finished()
	
	if animation_component and animation_component.animated_sprite:
		animation_component.animated_sprite.visible = true
		animation_component.animated_sprite.modulate.a = 1.0
		animation_component.animated_sprite.material_override = null
		animation_component.is_in_hit_animation = false
		animation_component.is_playing_death_animation = false
	
	if death_animation_component:
		death_animation_component.request_custom_death(hit_type)
	else:
		if animation_component:
			animation_component.play_death("die")
	
	died.emit()
	killed.emit(enemy_stats.experience_value)
	enemy_killed.emit(enemy_stats.experience_value)
	
	if drop_component:
		drop_component.try_drop(global_position)
	
	var duration = 1.5
	await get_tree().create_timer(duration).timeout
	queue_free()

func _spawn_death_effect():
	if not particle_pool:
		return
	
	match enemy_type:
		"tank":
			particle_pool.spawn("explosion", global_position)
			particle_pool.spawn("smoke", global_position + Vector3(0, 1, 0))
			for i in range(3):
				var offset = Vector3(randf_range(-0.8, 0.8), randf_range(0, 0.5), randf_range(-0.8, 0.8))
				particle_pool.spawn("spark", global_position + offset)
		"grenadier":
			particle_pool.spawn("explosion", global_position)
			particle_pool.spawn("smoke", global_position)
			particle_pool.spawn("spark", global_position)
		"berserker":
			particle_pool.spawn("blood", global_position)
			particle_pool.spawn("blood", global_position + Vector3(0, 0.5, 0))
			particle_pool.spawn("blood", global_position + Vector3(0.3, 0.2, 0.3))
		"basic", "fast", "rusher":
			particle_pool.spawn("blood", global_position)
			particle_pool.spawn("blood", global_position + Vector3(0, 0.5, 0))
		_:
			particle_pool.spawn("blood", global_position)
			particle_pool.spawn("smoke", global_position)

func _spawn_gore_effects():
	if gore_pool and gore_pool.has_method("spawn_gib"):
		var gib_count = _get_gib_count_for_enemy()
		var splat_count = _get_splat_count_for_enemy()
		
		for i in range(gib_count):
			var offset = Vector3(randf_range(-0.5, 0.5), randf_range(0, 0.5), randf_range(-0.5, 0.5))
			var gib_type = _get_random_gib_type()
			gore_pool.spawn_gib(gib_type, global_position + offset)
		
		for i in range(splat_count):
			var offset = Vector3(randf_range(-1.0, 1.0), 0.05, randf_range(-1.0, 1.0))
			if gore_pool.has_method("spawn_blood_splat"):
				gore_pool.spawn_blood_splat(global_position + offset)
	elif particle_pool:
		for i in range(4):
			var offset = Vector3(randf_range(-0.4, 0.4), randf_range(0, 0.4), randf_range(-0.4, 0.4))
			particle_pool.spawn("spark", global_position + offset)
		for i in range(3):
			var offset = Vector3(randf_range(-0.6, 0.6), 0.05, randf_range(-0.6, 0.6))
			particle_pool.spawn("blood", global_position + offset)

func _get_gib_count_for_enemy() -> int:
	match enemy_type:
		"tank":
			return 15
		"berserker":
			return 10
		"basic", "fast", "rusher":
			return 6
		_:
			return 4

func _get_splat_count_for_enemy() -> int:
	match enemy_type:
		"tank":
			return 8
		"berserker":
			return 6
		"basic", "fast", "rusher":
			return 4
		_:
			return 3

func _get_random_gib_type() -> String:
	var random = randf()
	if random < 0.6:
		return "chunk"
	elif random < 0.9:
		return "organ"
	else:
		return "bone"

func _on_damaged(amount: int, is_fatal: bool = false):
	damaged.emit(amount)
	
	if particle_pool and not _is_dead:
		var offset = Vector3(randf_range(-0.3, 0.3), randf_range(0, 0.5), randf_range(-0.3, 0.3))
		particle_pool.spawn("blood", global_position + offset)
		if amount > 20:
			particle_pool.spawn("blood", global_position + Vector3(0, 0.3, 0))
	
	speak_on_damage()
	speak_on_low_health()
	
	var hc = get_node_or_null("HighlightComponent")
	if hc and hc.has_method("flash_damage"):
		hc.flash_damage()
	
	if audio_component:
		audio_component.play_hit()
	
	if not is_fatal and not _is_dead and animation_component:
		animation_component.play_hit()
	
	if not _is_dead and health_component and health_component.current_health > 0:
		# 🔥 PRIORIDAD 1: Para el médico, curarse a sí mismo si tiene baja salud
		if enemy_type == "medic" and health_component.get_percentage() <= 0.5:
			if current_behavior and current_behavior.get_state_name() != "heal":
				print("🏥 [Medic] Salud baja (", round(health_component.get_percentage() * 100), "%) - Cambiando a heal")
				change_behavior("heal")
			return
		
		# 🔥 PRIORIDAD 2: Para el médico, buscar aliados heridos para curar
		if enemy_type == "medic" and _find_injured_ally():
			if current_behavior and current_behavior.get_state_name() != "heal":
				print("🏥 [Medic] Aliado herido encontrado - Cambiando a heal")
				change_behavior("heal")
			return
		
		if current_behavior and current_behavior.get_state_name() == "passive":
			handle_passive_reaction()
			return
		
		if _fight_flight_decision_made and _fight_flight_choice == "fight":
			return
		
		if _fight_flight_decision_made and _fight_flight_choice == "flee":
			var health_percent = health_component.get_percentage()
			if health_percent > 0.6:
				_fight_flight_decision_made = false
				_fight_flight_choice = ""
				change_behavior("chase")
				return
			return
		
		if should_make_fight_or_flight_decision():
			make_fight_or_flight_decision()
			return
		
		if current_behavior and current_behavior.get_state_name() != "hit":
			change_behavior("hit")
			await get_tree().create_timer(0.3).timeout
			if not _is_dead:
				change_behavior("chase")

# 🔥 NUEVO: Método auxiliar para encontrar aliados heridos (para el médico)
func _find_injured_ally() -> BaseEnemy:
	if not enemy_stats:
		return null
	
	var allies = get_tree().get_nodes_in_group("Enemy")
	var heal_range = enemy_stats.heal_range if enemy_stats.has_stat("heal_range") else 15.0
	var most_injured: BaseEnemy = null
	var lowest_health: float = 1.0
	
	for ally in allies:
		if ally == self or not is_instance_valid(ally):
			continue
		
		if ally.has_method("get_enemy_type"):
			var ally_type = ally.get_enemy_type()
			if ally_type == "civil":
				continue
		
		if ally.has_method("get_health_percentage") and ally.has_method("is_alive") and ally.is_alive():
			var health_percent = ally.get_health_percentage()
			var distance = global_position.distance_to(ally.global_position)
			
			if health_percent < 0.7 and distance <= heal_range:
				if health_percent < lowest_health:
					lowest_health = health_percent
					most_injured = ally
	
	return most_injured

func should_make_fight_or_flight_decision() -> bool:
	if _is_dead:
		return false
	
	if _fight_flight_decision_made:
		return false
	
	if current_behavior:
		var state = current_behavior.get_state_name()
		if state == "attack" or state == "flee":
			return false
	
	if not enemy_stats.fight_or_flight_enabled:
		return false
	
	var health_percent = health_component.get_percentage()
	if health_percent > enemy_stats.flee_threshold:
		return false
	
	return true

func make_fight_or_flight_decision() -> void:
	var choice = "fight" if randf() < enemy_stats.fight_chance else "flee"
	
	_fight_flight_decision_made = true
	_fight_flight_choice = choice
	
	if choice == "fight":
		change_behavior("attack")
	else:
		change_behavior("flee")

func handle_passive_reaction() -> void:
	var choice = "fight" if randf() < 0.5 else "flee"
	
	_fight_flight_decision_made = true
	_fight_flight_choice = choice
	
	if choice == "fight":
		change_behavior("attack")
	else:
		change_behavior("flee")

func reset_fight_flight_decision() -> void:
	_fight_flight_decision_made = false
	_fight_flight_choice = ""

func take_damage(amount: int, hit_type: String = "default"):
	if health_component:
		if health_component.current_health - amount <= 0:
			if death_animation_component:
				death_animation_component.request_custom_death(hit_type)
		health_component.take_damage(amount, hit_type)

func get_health() -> int:
	return health_component.current_health if health_component else 0

func get_max_health() -> int:
	return health_component.max_health if health_component else 0

func get_health_percentage() -> float:
	return health_component.get_percentage() if health_component else 1.0

func is_alive() -> bool:
	return not _is_dead

func is_dead() -> bool:
	return _is_dead

func set_enemy_type(type_name: String):
	enemy_type = type_name
	if animation_component:
		animation_component.enemy_type = type_name

func get_enemy_type() -> String:
	return enemy_type

func get_state_name() -> String:
	if current_behavior:
		return current_behavior.get_state_name()
	return "idle"

func set_last_known_position(pos: Vector3) -> void:
	set_meta("last_known_player_position", pos)

func get_last_known_position() -> Vector3:
	if has_meta("last_known_player_position"):
		return get_meta("last_known_player_position")
	return Vector3.ZERO

func try_dodge() -> void:
	var dodge_chance_val = enemy_stats.get_stat("dodge_chance", 0.3)
	if randf() < dodge_chance_val:
		change_behavior("dodge")

func add_active_turret(turret) -> void:
	if not has_meta("active_turrets"):
		set_meta("active_turrets", [])
	var turrets = get_meta("active_turrets")
	turrets.append(turret)
	set_meta("active_turrets", turrets)

func remove_active_turret(turret) -> void:
	if has_meta("active_turrets"):
		var turrets = get_meta("active_turrets")
		turrets.erase(turret)
		set_meta("active_turrets", turrets)

func cleanup_turrets() -> void:
	if has_meta("active_turrets"):
		var turrets = get_meta("active_turrets")
		for turret in turrets:
			if is_instance_valid(turret):
				turret.queue_free()
		set_meta("active_turrets", [])

func apply_buff(buff_type: String, multiplier: float, duration: float) -> void:
	if buff_component:
		buff_component.add_buff(buff_type, duration, multiplier)

var is_targeted: bool = false

func set_targeted(targeted: bool) -> void:
	if is_targeted == targeted:
		return
	
	is_targeted = targeted
	
	if is_targeted:
		target_acquired.emit()
		if animation_component and animation_component.animated_sprite:
			set_outline_enabled(true)
	else:
		target_lost.emit()
		if animation_component and animation_component.animated_sprite:
			set_outline_enabled(false)

func is_player_targeting() -> bool:
	return is_targeted

func get_enemy_name() -> String:
	match enemy_type:
		"basic":
			return "Enemigo Básico"
		"sniper":
			return "Francotirador"
		"tank":
			return "Tanque"
		"medic":
			return "Médico"
		"stalker":
			return "Acechador"
		"technician":
			return "Técnico"
		"grenadier":
			return "Granadero"
		"berserker":
			return "Berserker"
		"commander":
			return "Comandante"
		"rusher":
			return "Corredor"
		"fast":
			return "Rápido"
		_:
			return "Enemigo"

func setup_outline() -> void:
	var mesh_instance = find_child("*", true, false)
	while mesh_instance and not (mesh_instance is MeshInstance3D):
		mesh_instance = mesh_instance.find_child("*", true, false)
	if not mesh_instance:
		return
	
	outline_material = StandardMaterial3D.new()
	outline_material.albedo_color = Color(1, 0, 0, 0.8)
	outline_material.emission = Color(1, 0, 0)
	outline_material.emission_energy_multiplier = 2.0
	outline_material.params_grow = true
	outline_material.params_grow_amount = 0.02
	outline_material.params_cull_mode = StandardMaterial3D.CULL_FRONT
	outline_material.params_blend_mode = StandardMaterial3D.BLEND_MODE_ADD
	set_meta("outline_mesh", mesh_instance)
	set_meta("outline_material", outline_material)

func set_outline_enabled(enabled: bool) -> void:
	if not has_meta("outline_mesh"):
		setup_outline()
		await get_tree().process_frame
	
	var mesh = get_meta("outline_mesh") if has_meta("outline_mesh") else null
	var material = get_meta("outline_material") if has_meta("outline_material") else null
	
	if not mesh or not material:
		return
	
	if enabled:
		mesh.material_overlay = material
	else:
		mesh.material_overlay = null

func debug_state() -> void:
	print("\n=== 🐛 DEBUG ENEMIGO: ", name, " ===")
	print("Estado actual: ", get_state_name())
	print("¿Está vivo? ", is_alive())
	print("Salud: ", get_health(), "/", get_max_health())
	print("Target: ", target.name if target and is_instance_valid(target) else "Ninguno")
	print("Distancia al player: ", global_position.distance_to(target.global_position) if target else "N/A")
	print("Rango de ataque: ", enemy_stats.attack_range if enemy_stats else "N/A")
	
	if vision_component:
		var can_see = vision_component.can_see_target()
		print("¿Ve al target? ", can_see)
		if can_see:
			print("Distancia de visión: ", global_position.distance_to(vision_component.get_target_position()))
			print("Ángulo: ", vision_component.angle)
	
	if current_behavior:
		print("Comportamiento actual: ", current_behavior.get_state_name())
	print("¿Ha hablado al morir? ", has_spoken_on_death)
	print("¿Ha hablado al recibir daño? ", has_spoken_on_damage)
	print("=============================\n")

func heal(amount: int) -> void:
	if health_component and not _is_dead:
		health_component.heal(amount)
		print("🏥 [", name, "] Recibió curación: +", amount, " HP")

func _ensure_highlight_component():
	if not has_node("HighlightComponent"):
		var hc = HighlightComponent.new()
		hc.name = "HighlightComponent"
		add_child(hc)

func _exit_tree():
	var hc = get_node_or_null("HighlightComponent")
	if hc and hc.has_method("cleanup"):
		hc.cleanup()

func apply_combat_effect(effect_type: int, params: Dictionary) -> void:
	if combat_effect_component:
		combat_effect_component.apply_effect(effect_type, params)

func is_affected_by_combat() -> bool:
	return combat_effect_component and combat_effect_component.is_affected()

func get_combat_effect_component() -> CombatEffectComponent:
	return combat_effect_component

func get_knockback_component() -> KnockbackComponent:
	return knockback_component

func apply_knockback(force: Vector3, strength: float, source: Node = null) -> void:
	if _is_dead:
		return
	
	var final_force = force
	
	if final_force.length() > 30.0:
		final_force = final_force.normalized() * 30.0
	
	if final_force.y > 5.0:
		final_force.y = 5.0
	elif final_force.y < -3.0:
		final_force.y = -3.0
	
	if knockback_component:
		knockback_component.start_knockback(final_force, source if source else self)
	
	if movement_component:
		movement_component.velocity = final_force
		velocity = final_force
	
	print("💥 [KNOCKBACK] ", name, " - VELOCIDAD: ", final_force.length())
	
	if has_method("change_behavior"):
		change_behavior("knocked")

func play_hit_animation(hit_type: String = "hit", duration: float = 0.3) -> void:
	if animation_component and animation_component.has_method("play_hit_effect"):
		animation_component.play_hit_effect(hit_type, duration)
	else:
		if animation_component:
			animation_component.play_hit()
