extends CharacterBody3D
class_name AdvancedEnemy

# Señales mejoradas
signal enemy_died(enemy_type: String, position: Vector3, experience: int)
signal enemy_hit(damage: int, enemy_type: String, hit_position: Vector3)
signal enemy_attacked(enemy_type: String, attack_type: String)
signal enemy_state_changed(old_state: String, new_state: String)

# Cargar enum global
var EnemyState = preload("res://Resource/scripts/EnemyEnums.gd").EnemyState

# Configuración exportable
@export_category("Advanced Enemy Settings")
@export var enemy_type: String = "zombieman"
@export_group("Health & Stats")
@export var max_health: int = 150  # Aumentado para testing
@export var armor: int = 0
@export var experience_value: int = 25
@export_group("Movement")
@export var walk_speed: float = 2.5
@export var run_speed: float = 4.0
@export var turn_speed: float = 2.0
@export_group("Combat")
@export var melee_damage: int = 15
@export var ranged_damage: int = 10
@export var attack_cooldown: float = 1.5
@export var accuracy: float = 0.7
@export_group("AI Behavior")
@export var aggression: float = 0.8
@export var intelligence: float = 0.6
@export var bravery: float = 0.5

# Componentes
@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var detection_area: Area3D = $DetectionArea
@onready var attack_range_area: Area3D = $AttackRangeArea
@onready var hearing_area: Area3D = $HearingArea
@onready var sprite_3d: Sprite3D = $Sprite3D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var audio_player: AudioStreamPlayer3D = $AudioStreamPlayer3D
@onready var state_timer: Timer = $StateTimer

# Variables internas
var current_state: int = EnemyState.SPAWNING
var health: int
var player: Node3D
var target_position: Vector3
var last_known_player_position: Vector3
var patrol_points: Array[Vector3] = []
var current_patrol_index: int = 0
var is_player_visible: bool = false
var last_attack_time: float = 0.0
var pain_timer: float = 0.0
var stun_timer: float = 0.0
var flee_timer: float = 0.0

# Comportamientos específicos por tipo
var enemy_behaviors = {
	"zombieman": {
		"attack_types": ["melee", "ranged"],
		"special_ability": null,
		"group_behavior": true,
		"pain_threshold": 0.3
	}
}

func _ready():
	add_to_group("enemies")
	add_to_group(enemy_type)
	
	health = max_health
	setup_enemy()
	find_player()
	generate_patrol_points()
	
	# ✅ CONFIGURAR NavigationAgent3D MEJORADO
	if navigation_agent:
		# Esperar un frame para que la navegación esté lista
		await get_tree().process_frame
		
		# Configurar parámetros de navegación
		navigation_agent.path_desired_distance = 0.5
		navigation_agent.target_desired_distance = 0.5
		navigation_agent.path_max_distance = 50.0
		navigation_agent.avoidance_enabled = true
		print("✅ NavigationAgent3D configurado para ", enemy_type)
	else:
		print("❌ ERROR: NavigationAgent3D no encontrado en ", enemy_type)
	
	# Conectar señales de áreas
	if detection_area:
		detection_area.body_entered.connect(_on_detection_area_body_entered)
		detection_area.body_exited.connect(_on_detection_area_body_exited)
	else:
		print("❌ ERROR: DetectionArea no encontrado")
	
	if attack_range_area:
		attack_range_area.body_entered.connect(_on_attack_range_body_entered)
		attack_range_area.body_exited.connect(_on_attack_range_body_exited)
	else:
		print("❌ ERROR: AttackRangeArea no encontrado")
	
	if hearing_area:
		hearing_area.body_entered.connect(_on_hearing_area_body_entered)
	
	# Conectar señal del timer
	if state_timer:
		state_timer.timeout.connect(_on_state_timer_timeout)
	
	# Registrarse con el GroupManager
	var group_manager = get_tree().get_first_node_in_group("enemy_group_manager")
	if group_manager and group_manager.has_method("register_enemy"):
		group_manager.register_enemy(self)
	
	# Debug inicial
	debug_enemy_setup()
	
	transition_to(EnemyState.SPAWNING)

func _physics_process(delta):
	if current_state == EnemyState.DEAD:
		return
	
	# ✅ VERIFICAR SI EL JUGADOR SIGUE VÁLIDO
	if not is_instance_valid(player) or player == null:
		update_player_reference()
		if not player:
			# Si no hay jugador, volver a estado idle
			if current_state != EnemyState.IDLE and current_state != EnemyState.PATROLLING:
				transition_to(EnemyState.IDLE)
			return
	
	# Actualizar timers
	update_timers(delta)
	
	# Aplicar gravedad
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	
	# Ejecutar lógica del estado actual
	match current_state:
		EnemyState.SPAWNING:
			state_spawning(delta)
		EnemyState.IDLE:
			state_idle(delta)
		EnemyState.PATROLLING:
			state_patrolling(delta)
		EnemyState.INVESTIGATING:
			state_investigating(delta)
		EnemyState.ALERT:
			state_alert(delta)
		EnemyState.CHASING:
			state_chasing(delta)
		EnemyState.COMBAT_MELEE:
			state_combat_melee(delta)
		EnemyState.COMBAT_RANGED:
			state_combat_ranged(delta)
		EnemyState.COMBAT_SPECIAL:
			state_combat_special(delta)
		EnemyState.FLEEING:
			state_fleeing(delta)
		EnemyState.STUNNED:
			state_stunned(delta)
		EnemyState.DYING:
			state_dying(delta)
	
	move_and_slide()
	update_visuals()

# ========== SISTEMA DE DETECCIÓN CORREGIDO ==========

func can_see_player() -> bool:
	if not player or not is_instance_valid(player):
		return false
	
	var distance = global_position.distance_to(player.global_position)
	var sight_range = get_sight_range()
	
	# Verificar distancia
	if distance > sight_range:
		return false
	
	# VERIFICAR LÍNEA DE VISIÓN CORREGIDA
	var space_state = get_world_3d().direct_space_state
	var from_position = global_position + Vector3(0, 1, 0)  # Ojos del enemigo
	var to_position = player.global_position + Vector3(0, 1, 0)  # Cabeza del jugador
	
	var query = PhysicsRayQueryParameters3D.create(from_position, to_position)
	query.exclude = [self, player]  # ✅ IMPORTANTE: Excluir al jugador también
	query.collision_mask = 1  # Solo colisionar con layer 1 (default)
	query.collide_with_areas = false  # ✅ No colisionar con áreas
	query.collide_with_bodies = true  # ✅ Solo colisionar con cuerpos físicos
	
	var result = space_state.intersect_ray(query)
	
	if result.is_empty():
		is_player_visible = true
		last_known_player_position = player.global_position
		print("✅ ", enemy_type, " - ¡Jugador visible! Distancia: ", "%.1f" % distance)
		return true
	else:
		# ✅ DEBUG MEJORADO: Mostrar qué está bloqueando la visión
		var collider = result.collider
		var collider_name = collider.name if collider else "desconocido"
		print("🚫 ", enemy_type, " - Línea de visión bloqueada por: ", collider_name, " | Tipo: ", collider.get_class() if collider else "N/A")
		is_player_visible = false
		return false

# ========== FUNCIONES DE BÚSQUEDA DEL JUGADOR ==========

func find_player():
	"""Buscar al jugador en la escena"""
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]
		print("🎯 ", enemy_type, " encontró al jugador: ", player.name)
	else:
		print("⚠️ ", enemy_type, " no pudo encontrar al jugador")
		# Reintentar después de un tiempo si no encuentra al jugador
		await get_tree().create_timer(1.0).timeout
		if not player:
			find_player()  # Reintentar

func update_player_reference():
	"""Actualizar referencia al jugador (útil si el jugador cambia)"""
	if not is_instance_valid(player) or player == null:
		find_player()

# ========== CONFIGURACIÓN DEL ENEMIGO ==========

func setup_enemy():
	match enemy_type:
		"zombieman":
			setup_zombieman()
		"shotgun_guy":
			setup_shotgun_guy()
		"imp":
			setup_imp()
		"demon":
			setup_demon()
		_:
			setup_zombieman()  # Default

func setup_zombieman():
	max_health = 150  # Aumentado para testing
	health = max_health
	walk_speed = 2.5
	run_speed = 4.0
	melee_damage = 15
	ranged_damage = 10
	accuracy = 0.6
	aggression = 0.7
	bravery = 0.5

func setup_shotgun_guy():
	max_health = 100
	health = max_health
	walk_speed = 3.0
	run_speed = 5.0
	ranged_damage = 25
	accuracy = 0.8
	aggression = 0.9
	bravery = 0.6

func setup_imp():
	max_health = 120
	health = max_health
	walk_speed = 3.0
	run_speed = 5.0
	melee_damage = 20
	ranged_damage = 15
	accuracy = 0.7
	aggression = 0.8
	bravery = 0.7

func setup_demon():
	max_health = 200
	health = max_health
	walk_speed = 4.0
	run_speed = 7.0
	melee_damage = 30
	accuracy = 0.9
	aggression = 1.0
	bravery = 0.9

# ========== SISTEMA DE ESTADOS ==========

func transition_to(new_state: int):
	if current_state == new_state:
		return
	
	var old_state = current_state
	current_state = new_state
	
	exit_state(old_state)
	enter_state(new_state)
	
	print("🔄 ", enemy_type, " cambió estado: ", _get_state_name(old_state), " → ", _get_state_name(new_state))
	enemy_state_changed.emit(_get_state_name(old_state), _get_state_name(new_state))

func _get_state_name(state: int) -> String:
	match state:
		EnemyState.SPAWNING: return "SPAWNING"
		EnemyState.IDLE: return "IDLE"
		EnemyState.PATROLLING: return "PATROLLING"
		EnemyState.INVESTIGATING: return "INVESTIGATING"
		EnemyState.ALERT: return "ALERT"
		EnemyState.CHASING: return "CHASING"
		EnemyState.COMBAT_MELEE: return "COMBAT_MELEE"
		EnemyState.COMBAT_RANGED: return "COMBAT_RANGED"
		EnemyState.COMBAT_SPECIAL: return "COMBAT_SPECIAL"
		EnemyState.FLEEING: return "FLEEING"
		EnemyState.STUNNED: return "STUNNED"
		EnemyState.DYING: return "DYING"
		EnemyState.DEAD: return "DEAD"
		_: return "UNKNOWN"

func enter_state(state: int):
	match state:
		EnemyState.SPAWNING:
			play_animation("spawn")
			state_timer.start(1.0)
		EnemyState.IDLE:
			play_animation("idle")
			state_timer.start(randf_range(2.0, 5.0))
		EnemyState.PATROLLING:
			play_animation("walk")
			set_next_patrol_point()
		EnemyState.INVESTIGATING:
			play_animation("walk")
			state_timer.start(5.0)
		EnemyState.ALERT:
			play_animation("idle")
			state_timer.start(3.0)
		EnemyState.CHASING:
			play_animation("run")
			print("🚀 ", enemy_type, " - ¡INICIANDO PERSECUCIÓN ACTIVA!")
		EnemyState.FLEEING:
			play_animation("run")
			flee_timer = 10.0
			print("😨 ", enemy_type, " - Huyendo del jugador")
		EnemyState.STUNNED:
			play_animation("stun")
			stun_timer = 1.0
		EnemyState.DYING:
			play_animation("die")
			state_timer.start(3.0)

func exit_state(state: int):
	match state:
		EnemyState.INVESTIGATING:
			target_position = Vector3.ZERO
		EnemyState.CHASING:
			print("👋 ", enemy_type, " - Dejando de perseguir")

# ========== IMPLEMENTACIÓN DE ESTADOS ==========

func state_spawning(delta):
	velocity = Vector3.ZERO

func state_idle(delta):
	velocity = Vector3.ZERO
	
	if state_timer.is_stopped():
		if randf() < 0.3:
			transition_to(EnemyState.PATROLLING)
		else:
			state_timer.start(randf_range(2.0, 5.0))

func state_patrolling(delta):
	var current_speed = walk_speed
	
	if navigation_agent.is_navigation_finished():
		current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
		set_next_patrol_point()
		state_timer.start(1.0)
		transition_to(EnemyState.IDLE)
		return
	
	var next_position = navigation_agent.get_next_path_position()
	var direction = (next_position - global_position).normalized()
	
	velocity = direction * current_speed
	rotate_towards_direction(direction, delta)

func state_investigating(delta):
	var current_speed = walk_speed
	
	if navigation_agent.is_navigation_finished() or state_timer.is_stopped():
		transition_to(EnemyState.ALERT)
		return
	
	var next_position = navigation_agent.get_next_path_position()
	var direction = (next_position - global_position).normalized()
	
	velocity = direction * current_speed
	rotate_towards_direction(direction, delta)

func state_alert(delta):
	velocity = Vector3.ZERO
	
	if can_see_player():
		print("🎯 ", enemy_type, " - ¡Jugador visible desde estado ALERT! Cambiando a CHASING")
		transition_to(EnemyState.CHASING)
	elif state_timer.is_stopped():
		transition_to(EnemyState.PATROLLING)

func state_chasing(delta):
	if not player:
		print("❌ ", enemy_type, " - No hay jugador para perseguir")
		transition_to(EnemyState.ALERT)
		return
	
	# ✅ VERIFICAR SI EL PLAYER ES VÁLIDO
	if not is_instance_valid(player):
		find_player()
		if not player:
			transition_to(EnemyState.ALERT)
			return
	
	var current_speed = run_speed
	
	# ✅ ACTUALIZAR POSICIÓN DE NAVEGACIÓN
	navigation_agent.target_position = player.global_position
	
	# ✅ VERIFICAR SI HAY CAMINO VÁLIDO
	if not navigation_agent.is_target_reachable():
		print("❌ ", enemy_type, " - Objetivo no alcanzable")
		transition_to(EnemyState.ALERT)
		return
	
	if navigation_agent.is_navigation_finished():
		print("✅ ", enemy_type, " - Navegación completada")
		transition_to(EnemyState.ALERT)
		return
	
	# ✅ OBTENER SIGUIENTE POSICIÓN
	var next_position = navigation_agent.get_next_path_position()
	var direction = (next_position - global_position).normalized()
	
	# ✅ APLICAR MOVIMIENTO
	velocity.x = direction.x * current_speed
	velocity.z = direction.z * current_speed
	
	rotate_towards_direction(direction, delta)
	
	# ✅ VERIFICAR SI PUEDE ATACAR
	var distance_to_player = global_position.distance_to(player.global_position)
	if distance_to_player <= get_attack_range() and can_see_player():
		print("🎯 ", enemy_type, " - En rango de ataque, distancia: ", "%.1f" % distance_to_player)
		choose_combat_state()
	elif distance_to_player > get_sight_range() * 1.5:  # Mayor tolerancia
		print("👁️ ", enemy_type, " - Jugador muy lejos, volviendo a ALERT")
		transition_to(EnemyState.ALERT)
	elif not can_see_player():
		print("👁️ ", enemy_type, " - Jugador no visible durante persecución")

func state_combat_melee(delta):
	velocity = Vector3.ZERO
	
	if not player or not can_see_player():
		print("👁️ ", enemy_type, " - Jugador perdido en combate melee")
		transition_to(EnemyState.CHASING)
		return
	
	look_at_player()
	
	var current_time = Time.get_time_dict_from_system()["second"]
	if current_time - last_attack_time >= attack_cooldown:
		perform_melee_attack()
		last_attack_time = current_time
	
	var distance = global_position.distance_to(player.global_position)
	if distance > get_attack_range():
		print("📏 ", enemy_type, " - Jugador fuera de rango melee")
		transition_to(EnemyState.CHASING)

func state_combat_ranged(delta):
	if not player or not can_see_player():
		print("👁️ ", enemy_type, " - Jugador perdido en combate ranged")
		transition_to(EnemyState.CHASING)
		return
	
	perform_tactical_movement(delta)
	look_at_player()
	
	var current_time = Time.get_time_dict_from_system()["second"]
	if current_time - last_attack_time >= attack_cooldown:
		perform_ranged_attack()
		last_attack_time = current_time

func state_combat_special(delta):
	velocity = Vector3.ZERO
	
	if not player:
		transition_to(EnemyState.ALERT)
		return
	
	perform_special_attack()
	choose_combat_state()

func state_fleeing(delta):
	flee_timer -= delta
	
	if flee_timer <= 0:
		print("⏰ ", enemy_type, " - Fin del tiempo de huida")
		transition_to(EnemyState.ALERT)
		return
	
	if navigation_agent.is_navigation_finished():
		set_flee_position()
	
	var next_position = navigation_agent.get_next_path_position()
	var direction = (next_position - global_position).normalized()
	
	velocity = direction * run_speed
	rotate_towards_direction(direction, delta)

func state_stunned(delta):
	velocity = Vector3.ZERO
	stun_timer -= delta
	
	if stun_timer <= 0:
		if player and can_see_player():
			transition_to(EnemyState.CHASING)
		else:
			transition_to(EnemyState.ALERT)

func state_dying(delta):
	velocity = Vector3.ZERO

# ========== COMPORTAMIENTOS DE COMBAT ==========

func choose_combat_state():
	print("⚔️ ", enemy_type, " - Eligiendo estado de combate")
	
	var behavior = enemy_behaviors.get(enemy_type, {})
	var attack_types = behavior.get("attack_types", ["melee"])
	
	var distance_to_player = global_position.distance_to(player.global_position)
	var attack_range = get_attack_range()
	
	print("📏 ", enemy_type, " - Distancia: ", "%.1f" % distance_to_player, " | Rango ataque: ", attack_range)
	
	if distance_to_player <= attack_range * 0.8:  # Más cerca para melee
		if "melee" in attack_types:
			print("💥 ", enemy_type, " - Cambiando a combate cuerpo a cuerpo")
			transition_to(EnemyState.COMBAT_MELEE)
		else:
			print("🔫 ", enemy_type, " - Cambiando a combate a distancia (fallback)")
			transition_to(EnemyState.COMBAT_RANGED)
	else:  # Distancia media o lejana
		if "ranged" in attack_types:
			print("🔫 ", enemy_type, " - Cambiando a combate a distancia")
			transition_to(EnemyState.COMBAT_RANGED)
		elif "melee" in attack_types:
			print("💥 ", enemy_type, " - Acercándose para combate cuerpo a cuerpo")
			transition_to(EnemyState.CHASING)
	
	# Ocasionalmente usar ataque especial
	if behavior.get("special_ability") and randf() < 0.1:
		print("✨ ", enemy_type, " - ¡Ataque especial activado!")
		transition_to(EnemyState.COMBAT_SPECIAL)

func perform_melee_attack():
	print("💥 ", enemy_type, " ataque cuerpo a cuerpo!")
	enemy_attacked.emit(enemy_type, "melee")
	
	if player and player.has_method("take_damage"):
		player.take_damage(melee_damage)
		print("👊 ", enemy_type, " infligió ", melee_damage, " de daño al jugador")
	
	play_animation("attack_melee")

func perform_ranged_attack():
	print("🔫 ", enemy_type, " ataque a distancia!")
	enemy_attacked.emit(enemy_type, "ranged")
	
	# Lógica de proyectil
	spawn_projectile()
	play_animation("attack_ranged")

func perform_special_attack():
	var behavior = enemy_behaviors.get(enemy_type, {})
	var special_ability = behavior.get("special_ability")
	
	print("✨ ", enemy_type, " ataque especial: " + str(special_ability))
	enemy_attacked.emit(enemy_type, "special")
	
	match special_ability:
		"shotgun_blast":
			perform_shotgun_blast()
		"fireball":
			perform_fireball_attack()
		"charge":
			perform_charge_attack()

func perform_tactical_movement(delta):
	if randf() < 0.02:
		var dodge_direction = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		velocity += dodge_direction * walk_speed * 0.5

# ========== SISTEMA DE DAÑO ==========

func take_damage(damage_amount: int, damage_type: String = "bullet", attacker: Node3D = null):
	if current_state == EnemyState.DEAD or current_state == EnemyState.DYING:
		return
	
	var final_damage = damage_amount
	if armor > 0:
		final_damage = max(1, damage_amount - armor)
	
	health -= final_damage
	
	print("💥 ", enemy_type, " recibió " + str(final_damage) + " de daño - Salud: " + str(health))
	enemy_hit.emit(final_damage, enemy_type, global_position)
	
	handle_damage_effects(damage_type)
	
	var health_percentage = float(health) / float(max_health)
	var behavior = enemy_behaviors.get(enemy_type, {})
	
	if randf() < behavior.get("pain_threshold", 0.3):
		enter_pain_state()
	
	# Solo huir si tiene poca salud Y no es muy valiente
	if health_percentage < 0.3 and randf() > bravery and current_state != EnemyState.CHASING:
		print("😨 ", enemy_type, " - Salud baja, intentando huir")
		transition_to(EnemyState.FLEEING)
	
	if health <= 0:
		die()
	else:
		# Efecto visual de daño
		create_tween().tween_property(sprite_3d, "modulate", Color.RED, 0.1)
		create_tween().tween_property(sprite_3d, "modulate", Color.WHITE, 0.1)

func handle_damage_effects(damage_type: String):
	match damage_type:
		"explosive":
			if randf() < 0.5:
				enter_stun_state(2.0)
		"fire":
			start_burn_effect()
		"plasma":
			create_tween().tween_property(sprite_3d, "modulate", Color.CYAN, 0.2)

func enter_pain_state():
	print("😫 ", enemy_type, " entra en estado de dolor")
	pain_timer = 0.5
	play_animation("pain")
	
	# Si está en combate, retroceder un poco
	if current_state in [EnemyState.COMBAT_MELEE, EnemyState.COMBAT_RANGED, EnemyState.COMBAT_SPECIAL]:
		transition_to(EnemyState.CHASING)

func enter_stun_state(duration: float):
	stun_timer = duration
	transition_to(EnemyState.STUNNED)

func die():
	if current_state == EnemyState.DEAD:
		return
	
	print("💀 ", enemy_type, " murió! +" + str(experience_value) + " EXP")
	
	enemy_died.emit(enemy_type, global_position, experience_value)
	
	if player and player.has_method("process_enemy_kill"):
		player.process_enemy_kill(enemy_type, experience_value)
	
	# Desactivar colisión
	if has_node("CollisionShape3D"):
		$CollisionShape3D.disabled = true
	
	transition_to(EnemyState.DYING)

# ========== FUNCIONES DE UTILIDAD ==========

func rotate_towards_direction(direction: Vector3, delta: float):
	var target_angle = atan2(direction.x, direction.z)
	rotation.y = lerp_angle(rotation.y, target_angle, turn_speed * delta)

func look_at_player():
	if player:
		var direction = (player.global_position - global_position).normalized()
		var target_angle = atan2(direction.x, direction.z)
		rotation.y = target_angle

func generate_patrol_points():
	patrol_points.clear()
	for i in range(4):
		var angle = i * (2 * PI / 4)
		var distance = randf_range(3.0, 8.0)
		var point = global_position + Vector3(sin(angle) * distance, 0, cos(angle) * distance)
		patrol_points.append(point)

func set_next_patrol_point():
	if patrol_points.size() > 0:
		navigation_agent.target_position = patrol_points[current_patrol_index]
		print("🗺️ ", enemy_type, " - Nuevo punto de patrulla: ", current_patrol_index)

func set_flee_position():
	var flee_distance = 20.0
	var flee_direction = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	var target_pos = global_position + flee_direction * flee_distance
	navigation_agent.target_position = target_pos
	print("🏃 ", enemy_type, " - Huyendo hacia: ", target_pos)

func get_sight_range() -> float:
	match enemy_type:
		"zombieman": return 15.0
		"shotgun_guy": return 18.0
		"imp": return 20.0
		"demon": return 25.0
		_: return 15.0

func get_attack_range() -> float:
	match enemy_type:
		"zombieman": return 2.0
		"shotgun_guy": return 8.0
		"imp": return 12.0
		"demon": return 2.0
		_: return 5.0

func update_timers(delta):
	if pain_timer > 0:
		pain_timer -= delta

func update_visuals():
	var anim_name = "idle"
	match current_state:
		EnemyState.SPAWNING: anim_name = "spawn"
		EnemyState.IDLE: anim_name = "idle"
		EnemyState.PATROLLING, EnemyState.INVESTIGATING: anim_name = "walk"
		EnemyState.ALERT: anim_name = "idle"
		EnemyState.CHASING, EnemyState.FLEEING: anim_name = "run"
		EnemyState.COMBAT_MELEE: anim_name = "attack_melee"
		EnemyState.COMBAT_RANGED: anim_name = "attack_ranged"
		EnemyState.COMBAT_SPECIAL: anim_name = "attack_special"
		EnemyState.STUNNED: anim_name = "stun"
		EnemyState.DYING: anim_name = "die"
	
	play_animation(anim_name)

func play_animation(anim_name: String):
	if animation_player and animation_player.has_animation(anim_name):
		animation_player.play(anim_name)

# ========== SEÑALES DE ÁREAS ==========

func _on_detection_area_body_entered(body: Node3D):
	print("🔍 ", enemy_type, " - DetectionArea entró: ", body.name)
	
	if body.is_in_group("player"):
		player = body
		print("🎯 ", enemy_type, " - ¡Jugador detectado en área!")
		if can_see_player():
			print("🚀 ", enemy_type, " - Jugador visible, iniciando persecución")
			transition_to(EnemyState.CHASING)
		else:
			print("👁️ ", enemy_type, " - Jugador en área pero no visible, cambiando a ALERT")
			transition_to(EnemyState.ALERT)

func _on_detection_area_body_exited(body: Node3D):
	print("🔍 ", enemy_type, " - DetectionArea salió: ", body.name)
	
	if body == player:
		is_player_visible = false
		print("👋 ", enemy_type, " - Jugador salió del área de detección")
		if current_state == EnemyState.CHASING:
			print("🔍 ", enemy_type, " - Perdiendo jugador, cambiando a ALERT")
			transition_to(EnemyState.ALERT)

func _on_attack_range_body_entered(body: Node3D):
	print("⚔️ ", enemy_type, " - AttackRangeArea entró: ", body.name)
	
	if body.is_in_group("player") and can_see_player():
		print("🎯 ", enemy_type, " - ¡Jugador en rango de ataque!")
		choose_combat_state()

func _on_attack_range_body_exited(body: Node3D):
	print("⚔️ ", enemy_type, " - AttackRangeArea salió: ", body.name)
	
	if body.is_in_group("player"):
		print("📏 ", enemy_type, " - Jugador salió del rango de ataque")

func _on_hearing_area_body_entered(body: Node3D):
	pass

func _on_state_timer_timeout():
	match current_state:
		EnemyState.SPAWNING:
			transition_to(EnemyState.PATROLLING)
		EnemyState.IDLE:
			transition_to(EnemyState.PATROLLING)
		EnemyState.INVESTIGATING:
			transition_to(EnemyState.ALERT)
		EnemyState.ALERT:
			transition_to(EnemyState.PATROLLING)
		EnemyState.DYING:
			transition_to(EnemyState.DEAD)
			queue_free()

# ========== DEBUG ==========

func debug_enemy_setup():
	"""Debug para verificar configuración del enemigo"""
	print("=== DEBUG CONFIGURACIÓN ", enemy_type, " ===")
	print("✅ Salud: ", health, "/", max_health)
	print("✅ Estado: ", _get_state_name(current_state))
	print("✅ Player: ", "SÍ" if player else "NO")
	print("✅ NavigationAgent: ", "SÍ" if navigation_agent else "NO")
	print("✅ DetectionArea: ", "SÍ" if detection_area else "NO")
	print("✅ AttackRangeArea: ", "SÍ" if attack_range_area else "NO")
	print("==================================")

# ========== FUNCIONES PÚBLICAS ==========

func get_health_percentage() -> float:
	return float(health) / float(max_health)

func is_enemy_dead() -> bool:
	return current_state == EnemyState.DEAD

func get_enemy_type() -> String:
	return enemy_type

func set_enemy_type(type: String):
	enemy_type = type
	setup_enemy()

# Placeholder para implementaciones futuras
func spawn_projectile():
	pass

func perform_shotgun_blast():
	pass

func perform_fireball_attack():
	pass

func perform_charge_attack():
	pass

func start_burn_effect():
	pass

func _exit_tree():
	var group_manager = get_tree().get_first_node_in_group("enemy_group_manager")
	if group_manager and group_manager.has_method("unregister_enemy"):
		group_manager.unregister_enemy(self)
