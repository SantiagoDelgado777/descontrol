extends Node
class_name EnemyGroupManager

# Cargar enum global
var EnemyState = preload("res://Resource/scripts/EnemyEnums.gd").EnemyState

# Señales para comunicación global
signal enemy_group_alerted(group_type: String, position: Vector3)
signal enemy_spawned(enemy: AdvancedEnemy)
signal enemy_died(enemy: AdvancedEnemy)

# Diccionario para gestionar grupos de enemigos
var enemy_groups: Dictionary = {}
var active_enemies: Array[AdvancedEnemy] = []

# Configuración de comportamientos de grupo
var group_behaviors: Dictionary = {
	"zombieman": {
		"pack_size": 3,
		"coordination": 0.7,
		"flanking": true,
		"support_range": 8.0,
		"bravery": 0.5
	},
	"shotgun_guy": {
		"pack_size": 2,
		"coordination": 0.8,
		"flanking": true,
		"support_range": 10.0,
		"bravery": 0.6
	},
	"imp": {
		"pack_size": 1,
		"coordination": 0.4,
		"flanking": false,
		"support_range": 15.0,
		"bravery": 0.7
	},
	"demon": {
		"pack_size": 1,
		"coordination": 0.3,
		"flanking": false,
		"support_range": 0.0,
		"bravery": 0.9
	}
}

func _ready():
	print("✅ EnemyGroupManager inicializado")
	add_to_group("enemy_group_manager")
	
	# Conectar con spawners si existen
	if get_tree().has_group("enemy_spawner"):
		var spawners = get_tree().get_nodes_in_group("enemy_spawner")
		for spawner in spawners:
			if spawner.has_signal("enemy_spawned"):
				spawner.enemy_spawned.connect(_on_spawner_enemy_spawned)

# ========== MANEJO DE SPAWNERS ==========

func _on_spawner_enemy_spawned(enemy: Node):
	"""Manejar enemigos spawnados por spawners"""
	if enemy is AdvancedEnemy:
		print("👶 Enemigo spawnado detectado: ", enemy.get_enemy_type())
		register_enemy(enemy)

# ========== REGISTRO DE ENEMIGOS ==========

func register_enemy(enemy: AdvancedEnemy):
	var enemy_type = enemy.get_enemy_type()
	
	# Inicializar grupo si no existe
	if not enemy_groups.has(enemy_type):
		enemy_groups[enemy_type] = []
	
	# Añadir enemigo al grupo
	enemy_groups[enemy_type].append(enemy)
	active_enemies.append(enemy)
	
	# Conectar señales del enemigo
	if not enemy.enemy_state_changed.is_connected(_on_enemy_state_changed):
		enemy.enemy_state_changed.connect(_on_enemy_state_changed.bind(enemy))
	
	if not enemy.enemy_died.is_connected(_on_enemy_died):
		enemy.enemy_died.connect(_on_enemy_died.bind(enemy))
	
	print("📝 Enemigo registrado: ", enemy_type, " - Total: ", enemy_groups[enemy_type].size())
	
	enemy_spawned.emit(enemy)

func unregister_enemy(enemy: AdvancedEnemy):
	var enemy_type = enemy.get_enemy_type()
	
	if enemy_groups.has(enemy_type):
		enemy_groups[enemy_type].erase(enemy)
		if enemy_groups[enemy_type].is_empty():
			enemy_groups.erase(enemy_type)
	
	active_enemies.erase(enemy)
	
	print("🗑️ Enemigo removido: ", enemy_type, " - Activos: ", active_enemies.size())

# ========== MANEJO DE SEÑALES ==========

func _on_enemy_state_changed(old_state: String, new_state: String, enemy: AdvancedEnemy):
	var enemy_type = enemy.get_enemy_type()
	
	# Comportamientos de grupo cuando un enemigo detecta al jugador
	if new_state == "CHASING" or new_state == "COMBAT_MELEE" or new_state == "COMBAT_RANGED":
		print("🚨 Alerta de grupo: ", enemy_type, " inició combate")
		alert_nearby_enemies(enemy.global_position, enemy_type, 15.0)
		
		# Comportamientos específicos por tipo
		handle_group_behavior(enemy)
	
	# Si un enemigo huye, puede causar pánico en el grupo
	elif new_state == "FLEEING" and randf() < 0.3:
		cause_panic(enemy.global_position, 10.0)

func _on_enemy_died(enemy_type: String, position: Vector3, experience: int, enemy: AdvancedEnemy):
	print("💀 Enemigo en grupo murió: ", enemy_type)
	unregister_enemy(enemy)
	enemy_died.emit(enemy)
	
	# Reacción del grupo a la muerte de un miembro
	handle_group_reaction_to_death(enemy)

# ========== COMPORTAMIENTOS COLECTIVOS ==========

func alert_nearby_enemies(alert_position: Vector3, alerting_type: String, alert_range: float = 15.0):
	print("🔊 Propagando alerta desde ", alerting_type, " en radio ", alert_range)
	
	for enemy in active_enemies:
		# Solo alertar enemigos dentro del rango y que no estén ya en combate
		if enemy.global_position.distance_to(alert_position) <= alert_range:
			# ✅ CORREGIDO - Usando el enum global
			if enemy.current_state in [EnemyState.IDLE, 
									 EnemyState.PATROLLING, 
									 EnemyState.ALERT]:
				
				# Chance de alerta basada en coordinación del grupo
				var behavior = group_behaviors.get(enemy.get_enemy_type(), {})
				var coordination = behavior.get("coordination", 0.5)
				
				if randf() < coordination:
					print("   ✅ Alertando a ", enemy.get_enemy_type())
					enemy.transition_to(EnemyState.ALERT)
					
					# Opcional: mover hacia la posición de alerta
					if enemy.has_method("set_investigation_position"):
						enemy.set_investigation_position(alert_position)

func handle_group_behavior(alerting_enemy: AdvancedEnemy):
	var enemy_type = alerting_enemy.get_enemy_type()
	var behavior = group_behaviors.get(enemy_type, {})
	
	if not behavior.get("flanking", false):
		return
	
	# Comportamiento de flanqueo para grupos coordinados
	var group_members = get_nearby_group_members(alerting_enemy, behavior.get("support_range", 10.0))
	
	if group_members.size() >= 2:
		assign_flanking_positions(alerting_enemy, group_members)

func get_nearby_group_members(center_enemy: AdvancedEnemy, range: float) -> Array[AdvancedEnemy]:
	var nearby_members: Array[AdvancedEnemy] = []
	var enemy_type = center_enemy.get_enemy_type()
	
	if enemy_groups.has(enemy_type):
		for enemy in enemy_groups[enemy_type]:
			if enemy != center_enemy and enemy.global_position.distance_to(center_enemy.global_position) <= range:
				nearby_members.append(enemy)
	
	return nearby_members

func assign_flanking_positions(center_enemy: AdvancedEnemy, group_members: Array[AdvancedEnemy]):
	var player = center_enemy.player
	if not player:
		return
	
	print("🎯 Asignando posiciones de flanqueo para ", group_members.size(), " enemigos")
	
	# Calcular posiciones de flanqueo alrededor del jugador
	var flank_positions = calculate_flank_positions(player.global_position, group_members.size())
	
	for i in range(min(group_members.size(), flank_positions.size())):
		var enemy = group_members[i]
		var flank_position = flank_positions[i]
		
		# Asignar posición de flanqueo al enemigo
		if enemy.has_method("set_flank_position"):
			enemy.set_flank_position(flank_position)

func calculate_flank_positions(center: Vector3, num_positions: int) -> Array[Vector3]:
	var positions: Array[Vector3] = []
	var radius = 5.0
	
	for i in range(num_positions):
		var angle = i * (2 * PI / num_positions)
		var offset = Vector3(sin(angle) * radius, 0, cos(angle) * radius)
		positions.append(center + offset)
	
	return positions

func cause_panic(panic_origin: Vector3, panic_range: float):
	print("😱 Propagando pánico desde ", panic_origin)
	
	for enemy in active_enemies:
		if enemy.global_position.distance_to(panic_origin) <= panic_range:
			var behavior = group_behaviors.get(enemy.get_enemy_type(), {})
			var bravery = behavior.get("bravery", 0.5)
			
			# Enemigos menos valientes tienen mayor chance de entrar en pánico
			if randf() > bravery * 0.5:
				if enemy.current_state != EnemyState.FLEEING:
					print("   😨 ", enemy.get_enemy_type(), " entra en pánico")
					enemy.transition_to(EnemyState.FLEEING)

func handle_group_reaction_to_death(dead_enemy: AdvancedEnemy):
	var enemy_type = dead_enemy.get_enemy_type()
	var behavior = group_behaviors.get(enemy_type, {})
	
	# Reacciones basadas en el tipo de enemigo
	match enemy_type:
		"zombieman", "shotgun_guy":
			# Enemigos humanos pueden volverse más agresivos o huir
			var nearby_members = get_nearby_group_members(dead_enemy, 8.0)
			for member in nearby_members:
				if randf() < 0.6:
					member.aggression = min(member.aggression + 0.2, 1.0)
					print("   😠 ", member.get_enemy_type(), " se vuelve más agresivo")
				else:
					member.bravery = max(member.bravery - 0.3, 0.0)
					print("   😨 ", member.get_enemy_type(), " se asusta")
		
		"demon":
			# Demonios se vuelven más agresivos
			var nearby_members = get_nearby_group_members(dead_enemy, 12.0)
			for member in nearby_members:
				member.aggression = min(member.aggression + 0.3, 1.0)
				print("   😡 ", member.get_enemy_type(), " enfurecido por la muerte")

# ========== SISTEMA DE COMUNICACIÓN ENTRE ENEMIGOS ==========

func communicate_attack_opportunity(attacker: AdvancedEnemy, target_position: Vector3, attack_type: String):
	# Un enemigo comunica una oportunidad de ataque al grupo
	var enemy_type = attacker.get_enemy_type()
	var behavior = group_behaviors.get(enemy_type, {})
	
	if behavior.get("coordination", 0.5) > 0.6:
		var nearby_members = get_nearby_group_members(attacker, behavior.get("support_range", 10.0))
		
		for member in nearby_members:
			if member != attacker and member.can_see_position(target_position):
				print("📢 ", attacker.get_enemy_type(), " coordinando ataque con ", member.get_enemy_type())
				
				# Miembro del grupo apoya el ataque
				if member.has_method("support_attack"):
					member.support_attack(target_position, attack_type)

# ========== FUNCIONES PÚBLICAS PARA ACCESO EXTERNO ==========

func get_enemy_count(enemy_type: String = "") -> int:
	if enemy_type == "":
		return active_enemies.size()
	else:
		return enemy_groups.get(enemy_type, []).size()

func get_nearby_enemies(position: Vector3, range: float, filter_type: String = "") -> Array[AdvancedEnemy]:
	var nearby: Array[AdvancedEnemy] = []
	
	for enemy in active_enemies:
		if enemy.global_position.distance_to(position) <= range:
			if filter_type == "" or enemy.get_enemy_type() == filter_type:
				nearby.append(enemy)
	
	return nearby

func is_group_alerted(enemy_type: String) -> bool:
	if enemy_groups.has(enemy_type):
		for enemy in enemy_groups[enemy_type]:
			if enemy.current_state in [EnemyState.CHASING, 
									 EnemyState.COMBAT_MELEE, 
									 EnemyState.COMBAT_RANGED]:
				return true
	return false

func get_group_center(enemy_type: String) -> Vector3:
	if enemy_groups.has(enemy_type) and not enemy_groups[enemy_type].is_empty():
		var center = Vector3.ZERO
		for enemy in enemy_groups[enemy_type]:
			center += enemy.global_position
		return center / enemy_groups[enemy_type].size()
	return Vector3.ZERO

func get_all_enemies() -> Array[AdvancedEnemy]:
	return active_enemies.duplicate()

func get_enemies_by_type(enemy_type: String) -> Array[AdvancedEnemy]:
	return enemy_groups.get(enemy_type, []).duplicate()

# ========== SISTEMA DE AGRUPAMIENTO DINÁMICO ==========

func form_squads():
	"""Formar escuadrones dinámicos basados en proximidad"""
	var squads: Array = []
	var processed_enemies: Array[AdvancedEnemy] = []
	
	for enemy in active_enemies:
		if enemy in processed_enemies:
			continue
		
		var squad = [enemy]
		processed_enemies.append(enemy)
		
		# Buscar enemigos cercanos del mismo tipo
		var nearby = get_nearby_enemies(enemy.global_position, 5.0, enemy.get_enemy_type())
		for nearby_enemy in nearby:
			if nearby_enemy not in processed_enemies:
				squad.append(nearby_enemy)
				processed_enemies.append(nearby_enemy)
		
		if squad.size() > 1:
			squads.append(squad)
			print("👥 Escuadrón formado: ", enemy.get_enemy_type(), " x", squad.size())
	
	return squads

func assign_squad_leader(squad: Array[AdvancedEnemy]) -> AdvancedEnemy:
	"""Asignar líder de escuadrón basado en agresión y salud"""
	var best_leader = squad[0]
	var best_score = 0.0
	
	for enemy in squad:
		var score = enemy.aggression + (enemy.get_health_percentage() * 0.5)
		if score > best_score:
			best_score = score
			best_leader = enemy
	
	print("👑 Líder de escuadrón: ", best_leader.get_enemy_type())
	return best_leader

# ========== DEBUG Y ESTADÍSTICAS ==========

func print_group_status():
	print("=== ESTADO DE GRUPOS DE ENEMIGOS ===")
	print("Total de enemigos activos: ", active_enemies.size())
	
	for enemy_type in enemy_groups:
		var group = enemy_groups[enemy_type]
		var alerted_count = 0
		var fighting_count = 0
		var fleeing_count = 0
		
		for enemy in group:
			if enemy.current_state in [EnemyState.CHASING, 
									 EnemyState.COMBAT_MELEE, 
									 EnemyState.COMBAT_RANGED]:
				fighting_count += 1
			elif enemy.current_state == EnemyState.ALERT:
				alerted_count += 1
			elif enemy.current_state == EnemyState.FLEEING:
				fleeing_count += 1
		
		print("  ", enemy_type, ": ", group.size(), 
			  " (Luchando: ", fighting_count, 
			  ", Alerta: ", alerted_count, 
			  ", Huyendo: ", fleeing_count, ")")
	
	# Mostrar escuadrones formados
	var squads = form_squads()
	if squads.size() > 0:
		print("--- Escuadrones Activos ---")
		for i in range(squads.size()):
			var squad = squads[i]
			print("  Escuadrón ", i + 1, ": ", squad[0].get_enemy_type(), " x", squad.size())
	
	print("=====================================")

func get_group_statistics() -> Dictionary:
	var stats = {
		"total_enemies": active_enemies.size(),
		"groups": {},
		"states": {
			"fighting": 0,
			"alert": 0,
			"fleeing": 0,
			"patrolling": 0,
			"idle": 0
		}
	}
	
	for enemy_type in enemy_groups:
		var group = enemy_groups[enemy_type]
		stats["groups"][enemy_type] = group.size()
		
		for enemy in group:
			match enemy.current_state:
				EnemyState.CHASING, EnemyState.COMBAT_MELEE, EnemyState.COMBAT_RANGED:
					stats["states"]["fighting"] += 1
				EnemyState.ALERT:
					stats["states"]["alert"] += 1
				EnemyState.FLEEING:
					stats["states"]["fleeing"] += 1
				EnemyState.PATROLLING:
					stats["states"]["patrolling"] += 1
				EnemyState.IDLE:
					stats["states"]["idle"] += 1
	
	return stats

# Función para ser llamada desde el debug del player
func debug_group_system():
	print_group_status()
	
	# Mostrar estadísticas detalladas
	var stats = get_group_statistics()
	print("=== ESTADÍSTICAS DETALLADAS ===")
	print("Estados: ", stats["states"])
	print("Grupos: ", stats["groups"])

# ========== LIMPIEZA Y GESTIÓN DE MEMORIA ==========

func cleanup_dead_enemies():
	"""Limpiar enemigos muertos de los registros"""
	var dead_enemies: Array[AdvancedEnemy] = []
	
	for enemy in active_enemies:
		if not is_instance_valid(enemy) or enemy.is_enemy_dead():
			dead_enemies.append(enemy)
	
	for dead_enemy in dead_enemies:
		unregister_enemy(dead_enemy)
	
	if dead_enemies.size() > 0:
		print("🧹 Limpiados ", dead_enemies.size(), " enemigos muertos")

func _process(delta):
	# Limpieza periódica cada 10 segundos
	if int(Time.get_time_dict_from_system()["second"]) % 10 == 0:
		cleanup_dead_enemies()

# ========== SISTEMA DE DIFICULTAD DINÁMICA ==========

func adjust_difficulty_based_on_player_performance(player_kills: int, player_health: float):
	"""Ajustar la dificultad basada en el rendimiento del jugador"""
	var coordination_boost = min(player_kills * 0.01, 0.3)  # Máximo 30% de boost
	var aggression_boost = min((1.0 - player_health) * 0.2, 0.4)  # Más agresivos si el jugador tiene poca vida
	
	for enemy_type in group_behaviors:
		var behavior = group_behaviors[enemy_type]
		# Aumentar coordinación y agresión basado en el rendimiento del jugador
		behavior["coordination"] = min(behavior.get("coordination", 0.5) + coordination_boost, 0.9)
	
	print("🎯 Dificultad ajustada: +", coordination_boost, " coordinación, +", aggression_boost, " agresión")

# ========== EVENTOS GLOBALES ==========

func trigger_global_alert(position: Vector3, alert_strength: float = 1.0):
	"""Alerta global que afecta a todos los enemigos"""
	print("🚨🚨🚨 ALERTA GLOBAL ACTIVADA 🚨🚨🚨")
	
	for enemy in active_enemies:
		var distance_factor = 1.0 - min(enemy.global_position.distance_to(position) / 50.0, 1.0)
		var alert_chance = alert_strength * distance_factor
		
		if randf() < alert_chance:
			if enemy.current_state in [EnemyState.IDLE, EnemyState.PATROLLING]:
				enemy.transition_to(EnemyState.ALERT)
				enemy.set_investigation_position(position)

func cause_global_panic(position: Vector3, panic_strength: float = 1.0):
	"""Pánico global que hace huir a los enemigos"""
	print("😱😱😱 PÁNICO GLOBAL ACTIVADO 😱😱😱")
	
	for enemy in active_enemies:
		var distance_factor = 1.0 - min(enemy.global_position.distance_to(position) / 30.0, 1.0)
		var panic_chance = panic_strength * distance_factor
		var behavior = group_behaviors.get(enemy.get_enemy_type(), {})
		var bravery = behavior.get("bravery", 0.5)
		
		if randf() > bravery * panic_chance:
			if enemy.current_state != EnemyState.FLEEING:
				enemy.transition_to(EnemyState.FLEEING)

# ========== SERIALIZACIÓN PARA GUARDADO ==========

func serialize_group_data() -> Dictionary:
	"""Serializar datos de grupos para guardar partida"""
	var data = {
		"active_enemies_count": active_enemies.size(),
		"groups": {}
	}
	
	for enemy_type in enemy_groups:
		data["groups"][enemy_type] = {
			"count": enemy_groups[enemy_type].size(),
			"average_aggression": 0.0,
			"average_health": 0.0
		}
		
		var total_aggression = 0.0
		var total_health = 0.0
		
		for enemy in enemy_groups[enemy_type]:
			total_aggression += enemy.aggression
			total_health += enemy.get_health_percentage()
		
		if enemy_groups[enemy_type].size() > 0:
			data["groups"][enemy_type]["average_aggression"] = total_aggression / enemy_groups[enemy_type].size()
			data["groups"][enemy_type]["average_health"] = total_health / enemy_groups[enemy_type].size()
	
	return data

func print_serialized_data():
	"""Imprimir datos serializados para debug"""
	var data = serialize_group_data()
	print("=== DATOS SERIALIZADOS DE GRUPOS ===")
	print("Total enemigos: ", data["active_enemies_count"])
	for enemy_type in data["groups"]:
		var group_data = data["groups"][enemy_type]
		print("  ", enemy_type, ": ", group_data["count"], 
			  " (Agresión: ", "%.2f" % group_data["average_aggression"],
			  ", Salud: ", "%.2f" % group_data["average_health"], ")")
