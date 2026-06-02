class_name GrenadierChaseBehavior
extends EnemyBehavior

var grenade_cooldown: float = 4.0
var last_grenade_time: float = 0.0
var grenadier: GrenadierEnemy

# 🔥 DISTANCIAS PARA LANZAR GRANADAS
var min_grenade_distance: float = 8.0
var max_grenade_distance: float = 20.0
var preferred_grenade_distance: float = 14.0

func initialize(enemy_node):
	super.initialize(enemy_node)
	grenadier = enemy_node as GrenadierEnemy
	
	# 🔥 CARGAR CONFIGURACIÓN DESDE EnemyStats
	if grenadier and grenadier.enemy_stats:
		min_grenade_distance = grenadier.enemy_stats.get_stat("min_grenade_distance", 8.0)
		max_grenade_distance = grenadier.enemy_stats.get_stat("max_grenade_distance", 20.0)
		preferred_grenade_distance = grenadier.enemy_stats.get_stat("preferred_grenade_distance", 14.0)
		grenade_cooldown = grenadier.enemy_stats.get_stat("grenade_cooldown", 4.0)
		
		print("💣 [Grenadier] Configurado - Distancia min: ", min_grenade_distance, 
			  " max: ", max_grenade_distance, " cooldown: ", grenade_cooldown)

func enter() -> void:
	pass

func update(delta: float) -> void:
	if not grenadier or not grenadier.target:
		enemy.change_behavior("patrol")
		return
	
	# 🔥 VERIFICAR LÍNEA DE VISIÓN
	var can_see = enemy.vision_component.can_see_target()
	
	if not can_see:
		if enemy.movement_component:
			var last_pos = grenadier.get_last_known_position()
			if last_pos != Vector3.ZERO:
				enemy.movement_component.move_towards(last_pos)
		return
	
	var distance = grenadier.global_position.distance_to(grenadier.target.global_position)
	var current_time = Time.get_ticks_msec() / 1000.0
	
	# 🔥 DEBUG: Mostrar distancia cada cierto tiempo
	if not grenadier.has_meta("last_debug_time"):
		grenadier.set_meta("last_debug_time", 0.0)
	
	var last_debug = grenadier.get_meta("last_debug_time")
	if current_time - last_debug > 2.0:
		print("💣 [Grenadier] Distancia al player: ", distance, 
			  " | Rango lanzamiento: ", min_grenade_distance, "-", max_grenade_distance)
		grenadier.set_meta("last_debug_time", current_time)
	
	# 🔥 VERIFICAR SI PUEDE LANZAR GRANADA
	var can_throw = current_time - last_grenade_time >= grenade_cooldown
	var in_throw_range = distance <= max_grenade_distance and distance >= min_grenade_distance
	
	if can_throw and in_throw_range:
		if enemy.vision_component.has_line_of_sight():
			print("💣💣💣 [Grenadier] LANZANDO GRANADA! Distancia: ", distance)
			enemy.change_behavior("throw")
			last_grenade_time = current_time
			return
	
	# 🔥 SI ESTÁ DEMASIADO CERCA, ALEJARSE
	if distance < min_grenade_distance:
		var direction_away = (grenadier.global_position - grenadier.target.global_position).normalized()
		var flee_position = grenadier.global_position + direction_away * enemy.enemy_stats.speed * delta
		enemy.movement_component.move_towards(flee_position)
		# No mostrar log cada frame, solo cada cierto tiempo
		if not grenadier.has_meta("last_flee_log") or current_time - grenadier.get_meta("last_flee_log") > 1.0:
			print("🏃 [Grenadier] Demasiado cerca (", distance, "m) - Alejándose")
			grenadier.set_meta("last_flee_log", current_time)
		return
	
	# 🔥 SI ESTÁ DEMASIADO LEJOS, ACERCARSE
	if distance > max_grenade_distance:
		enemy.movement_component.move_towards(grenadier.target.global_position)
		if not grenadier.has_meta("last_approach_log") or current_time - grenadier.get_meta("last_approach_log") > 1.0:
			print("🏃 [Grenadier] Demasiado lejos (", distance, "m) - Acercándose")
			grenadier.set_meta("last_approach_log", current_time)
		return
	
	# 🔥 EN RANGO ÓPTIMO - Moverse lateralmente (strafing)
	if distance <= max_grenade_distance and distance >= min_grenade_distance:
		_strafe_around_target(delta)
	
	# 🔥 HUIDA POR SALUD BAJA
	if enemy.health_component.get_percentage() <= 0.25:
		print("🏃 [Grenadier] Salud baja - Huyendo!")
		enemy.change_behavior("flee")

func _strafe_around_target(delta: float):
	"""Movimiento lateral alrededor del objetivo para ser más difícil de golpear"""
	if not grenadier or not grenadier.target:
		return
	
	var to_target = (grenadier.target.global_position - grenadier.global_position).normalized()
	
	# Calcular dirección perpendicular (strafe)
	var strafe_direction = Vector3(-to_target.z, 0, to_target.x)
	
	# Cambiar dirección ocasionalmente
	if not grenadier.has_meta("strafe_timer"):
		grenadier.set_meta("strafe_timer", 0.0)
		grenadier.set_meta("strafe_direction", 1)
	
	var strafe_timer = grenadier.get_meta("strafe_timer")
	strafe_timer += delta
	
	if strafe_timer > 3.0:
		# Cambiar dirección cada 3 segundos
		var current_dir = grenadier.get_meta("strafe_direction")
		grenadier.set_meta("strafe_direction", -current_dir)
		grenadier.set_meta("strafe_timer", 0.0)
	else:
		grenadier.set_meta("strafe_timer", strafe_timer)
	
	var strafe_mult = grenadier.get_meta("strafe_direction")
	var strafe_velocity = strafe_direction * enemy.enemy_stats.speed * 0.7 * strafe_mult
	
	# Mantener distancia óptima
	var to_target_distance = grenadier.global_position.distance_to(grenadier.target.global_position)
	var ideal_distance = preferred_grenade_distance
	
	if to_target_distance > ideal_distance + 1.0:
		# Acercarse
		var forward_velocity = to_target * enemy.enemy_stats.speed * 0.5
		enemy.movement_component.velocity = forward_velocity + strafe_velocity
	elif to_target_distance < ideal_distance - 1.0:
		# Alejarse
		var backward_velocity = -to_target * enemy.enemy_stats.speed * 0.5
		enemy.movement_component.velocity = backward_velocity + strafe_velocity
	else:
		# Solo strafe
		enemy.movement_component.velocity = strafe_velocity

func get_state_name() -> String:
	return "chase"
