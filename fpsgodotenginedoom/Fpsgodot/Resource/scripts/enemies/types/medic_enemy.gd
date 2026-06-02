extends BaseEnemy
class_name MedicEnemy

var _heal_cooldown_timer: float = 0.0
var _ally_search_timer: float = 0.0
var _current_priority: String = ""

func _ready():
	enemy_type = "medic"
	super._ready()
	_initialize_medic_stats()

func _initialize_medic_stats() -> void:
	await get_tree().process_frame
	if enemy_stats:
		if enemy_stats.heal_amount <= 0:
			enemy_stats.heal_amount = 25
		if enemy_stats.heal_range <= 0:
			enemy_stats.heal_range = 15.0
		if enemy_stats.heal_cooldown <= 0:
			enemy_stats.heal_cooldown = 2.0
	else:
		enemy_stats = EnemyStats.new()
		enemy_stats.heal_amount = 25
		enemy_stats.heal_range = 15.0
		enemy_stats.heal_cooldown = 2.0

func _physics_process(delta: float):
	if _is_dead:
		return
	
	if _heal_cooldown_timer > 0:
		_heal_cooldown_timer -= delta
	
	# PRIORIDAD 1: Autocuración
	if get_health_percentage() <= 0.5 and _heal_cooldown_timer <= 0:
		if _current_priority != "self_heal":
			_current_priority = "self_heal"
			change_behavior("heal")
		super._physics_process(delta)
		return
	
	# PRIORIDAD 2: Buscar aliados heridos
	_ally_search_timer -= delta
	if _ally_search_timer <= 0 and _heal_cooldown_timer <= 0:
		_ally_search_timer = 1.0
		var injured_ally = _find_injured_ally()
		if injured_ally:
			if _current_priority != "ally_heal":
				_current_priority = "ally_heal"
				set_meta("heal_target", injured_ally)
				change_behavior("heal")
				super._physics_process(delta)
				return
	
	# PRIORIDAD 3: Comportamiento normal
	if _current_priority != "combat":
		_current_priority = "combat"
		if has_meta("heal_target"):
			remove_meta("heal_target")
	
	super._physics_process(delta)

func _find_injured_ally() -> BaseEnemy:
	if not enemy_stats:
		return null
	
	var allies = get_tree().get_nodes_in_group("Enemy")
	var heal_range = enemy_stats.heal_range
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

func get_enemy_name() -> String:
	return "Médico"
