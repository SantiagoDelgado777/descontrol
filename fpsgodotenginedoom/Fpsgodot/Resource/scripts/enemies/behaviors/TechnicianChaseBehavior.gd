extends EnemyBehavior
class_name TechnicianChaseBehavior

var turret_cooldown: float = 5.0
var last_turret_time: float = -10.0
var max_turrets: int = 3
var active_turrets: Array = []
var buff_cooldown: float = 10.0
var last_buff_time: float = 0.0
var technician: TechnicianEnemy
var frames_without_vision: int = 0
const VISION_TOLERANCE_FRAMES: int = 30
var turret_timer: float = 0.0  # ⭐ IMPORTANTE: Timer que se incrementa con delta

func initialize(enemy_node):
	super.initialize(enemy_node)
	technician = enemy_node as TechnicianEnemy
	print("✅ [TechnicianChase] Inicializado con max_turrets=", max_turrets, " cooldown=", turret_cooldown)

func enter() -> void:
	frames_without_vision = 0
	turret_timer = turret_cooldown  # ⭐ Para que pueda colocar inmediatamente
	print("🔧 [TechnicianChase] Entrando al estado CHASE")

func update(delta: float) -> void:
	if not technician or not technician.target:
		enemy.change_behavior("patrol")
		return
	
	# ⭐ INCREMENTAR EL TIMER CADA FRAME
	turret_timer += delta
	
	var distance = technician.global_position.distance_to(technician.target.global_position)
	var can_see = enemy.vision_component.can_see_target()
	
	cleanup_destroyed_turrets()
	
	# Verificar si puede colocar torreta
	var can_place = (turret_timer >= turret_cooldown) and (active_turrets.size() < max_turrets)
	
	# DEBUG
	print("🔍 [TECH] can_see=", can_see, 
		  " | can_place=", can_place,
		  " | timer=", round(turret_timer * 10) / 10, "/", turret_cooldown,
		  " | turrets=", active_turrets.size(), "/", max_turrets,
		  " | distance=", round(distance * 10) / 10)
	
	# ⭐ PRIORIDAD #1: COLOCAR TORRETA
	if can_see and can_place:
		print("🔥🔥🔥 [TECH] ¡COLOCANDO TORRETA! 🔥🔥🔥")
		turret_timer = 0.0  # Resetear timer
		enemy.change_behavior("placing_turret")
		return
	
	# Buff a aliados (cada 10 segundos aproximadamente)
	if turret_timer >= buff_cooldown:
		print("✨ [TECH] Aplicando buff a aliados")
		apply_buff_to_allies()
		# No resetear timer aquí, dejar que siga
	
	# Si no ve al jugador
	if not can_see:
		frames_without_vision += 1
		if frames_without_vision >= VISION_TOLERANCE_FRAMES:
			enemy.change_behavior("investigate")
			return
		else:
			if enemy.movement_component:
				var last_pos = technician.get_last_known_position()
				if last_pos != Vector3.ZERO:
					enemy.movement_component.move_towards(last_pos)
			return
	else:
		frames_without_vision = 0
	
	# Ataque
	if distance <= enemy.enemy_stats.attack_range:
		enemy.change_behavior("attack")
		return
	
	# Huir si tiene poca vida
	if enemy.health_component.get_percentage() <= 0.25:
		enemy.change_behavior("flee")
		return
	
	# Perseguir
	enemy.movement_component.move_towards(technician.target.global_position)

func apply_buff_to_allies():
	var tree = enemy.get_tree()
	if not tree:
		return
	
	var allies = tree.get_nodes_in_group("Enemy")
	var buffed_count = 0
	
	for ally in allies:
		if ally == enemy or not is_instance_valid(ally):
			continue
		
		var distance = enemy.global_position.distance_to(ally.global_position)
		if distance <= 15.0 and buffed_count < 3:
			if ally.has_method("apply_buff"):
				ally.apply_buff("damage_boost", 1.2, 10.0)
				buffed_count += 1
				print("✨ [TECH] Buff aplicado a: ", ally.name)

func _on_turret_destroyed(turret):
	if turret in active_turrets:
		active_turrets.erase(turret)
		print("💥 [TECH] Torreta destruida, restantes: ", active_turrets.size())

func cleanup_destroyed_turrets():
	var alive = []
	for turret in active_turrets:
		if is_instance_valid(turret):
			alive.append(turret)
	active_turrets = alive
	if technician:
		technician.set_meta("active_turrets", active_turrets)

func get_state_name() -> String:
	return "chase"
