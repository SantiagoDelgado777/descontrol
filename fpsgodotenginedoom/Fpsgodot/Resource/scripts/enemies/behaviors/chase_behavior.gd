class_name ChaseBehavior
extends EnemyBehavior

var flee_health_threshold: float = 0.3
var frames_without_target: int = 0
var last_known_position: Vector3
const TOLERANCE_FRAMES: int = 15
var frames_without_vision: int = 0
const VISION_TOLERANCE_FRAMES: int = 30
var _searched_civilians: bool = false
var is_chasing_civil: bool = false
var search_timer: float = 0.0

func enter() -> void:
	frames_without_target = 0
	frames_without_vision = 0
	last_known_position = enemy.global_position if enemy else Vector3.ZERO
	is_chasing_civil = false
	_searched_civilians = false
	search_timer = 0.0
	print("🏃 [Chase] ", enemy.name, " ENTRÓ EN MODO PERSECUCIÓN")

func update(delta: float) -> void:
	if not enemy:
		return
	
	if enemy.has_method("is_dead") and enemy.is_dead():
		return
	
	if enemy.has_method("get_combat_effect_component"):
		var effect_comp = enemy.get_combat_effect_component()
		if effect_comp and effect_comp.is_launched:
			return
	
	if enemy.has_method("is_affected_by_combat") and enemy.is_affected_by_combat():
		return
	
	if not enemy.vision_component:
		enemy.change_behavior("idle")
		return
	
	var can_see_player = false
	var player = get_tree().get_first_node_in_group("Player")
	
	if player and is_instance_valid(player):
		can_see_player = enemy.vision_component.can_see_target()
		
		if can_see_player:
			if is_chasing_civil:
				is_chasing_civil = false
				enemy.vision_component.target = player
			frames_without_vision = 0
			frames_without_target = 0
			last_known_position = player.global_position
			_process_chase(delta, player, true)
			return
	
	if not can_see_player and not is_chasing_civil:
		frames_without_vision += 1
		
		if frames_without_vision >= VISION_TOLERANCE_FRAMES and not _searched_civilians:
			_searched_civilians = true
			var nearest_civil = find_nearest_civil()
			if nearest_civil:
				is_chasing_civil = true
				frames_without_vision = 0
				frames_without_target = 0
				enemy.vision_component.target = nearest_civil
				_process_chase(delta, nearest_civil, true)
				return
			else:
				enemy.change_behavior("investigate")
				return
		
		if last_known_position != Vector3.ZERO and enemy.movement_component:
			enemy.movement_component.move_towards(last_known_position)
		return
	
	if is_chasing_civil:
		var current_target = enemy.vision_component.get_target()
		if current_target and is_instance_valid(current_target):
			if current_target.has_method("is_dead") and current_target.is_dead():
				var new_civil = find_nearest_civil()
				if new_civil:
					enemy.vision_component.target = new_civil
					_process_chase(delta, new_civil, true)
				else:
					is_chasing_civil = false
					enemy.vision_component.target = player if player else null
					if not player:
						enemy.change_behavior("idle")
				return
			
			_process_chase(delta, current_target, true)
			return
	
	var current_target = enemy.vision_component.get_target()
	if current_target and is_instance_valid(current_target):
		_process_chase(delta, current_target, true)

func _process_chase(delta: float, target_node: Node3D, can_see: bool) -> void:
	if not enemy or not target_node:
		return
	
	if enemy.has_method("is_dead") and enemy.is_dead():
		return
	
	if enemy.has_method("is_affected_by_combat") and enemy.is_affected_by_combat():
		return
	
	var target_pos = target_node.global_position
	var distance = enemy.global_position.distance_to(target_pos)
	
	if enemy.movement_component:
		enemy.movement_component.apply_gravity(delta)
		enemy.movement_component.move_towards(target_pos)
	
	if distance <= enemy.enemy_stats.attack_range:
		if can_see:
			enemy.change_behavior("attack")

func find_nearest_civil() -> Node3D:
	var civilians = get_tree().get_nodes_in_group("Civil")
	var nearest: Node3D = null
	var nearest_distance: float = INF
	var max_search_distance: float = 40.0
	
	for civil in civilians:
		if not is_instance_valid(civil):
			continue
		if civil.has_method("is_dead") and civil.is_dead():
			continue
		
		if civil == enemy:
			continue
		
		if civil.has_method("get_state_name") and civil.get_state_name() == "civil":
			var distance = enemy.global_position.distance_to(civil.global_position)
			if distance < max_search_distance and distance < nearest_distance:
				nearest_distance = distance
				nearest = civil
	
	return nearest

func get_state_name() -> String:
	return "chase"

func exit() -> void:
	print("🚪 [Chase] ", enemy.name, " Saliendo del estado chase")
