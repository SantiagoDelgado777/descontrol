class_name FleeBehavior
extends EnemyBehavior

var flee_timer: float = 0.0
var flee_duration: float = 999.0
var flee_speed_multiplier: float = 1.5
var original_speed: float = 0.0
var flee_direction: Vector3 = Vector3.ZERO
var target_heal_area: HealthArea = null
var heal_area_search_timer: float = 0.0
var is_moving_to_heal_area: bool = false

func enter() -> void:
	flee_timer = 0.0
	flee_direction = Vector3.ZERO
	is_moving_to_heal_area = false
	target_heal_area = null
	
	if enemy and enemy.enemy_stats:
		flee_duration = enemy.enemy_stats.flee_duration
		flee_speed_multiplier = enemy.enemy_stats.flee_speed_multiplier
	
	if enemy and enemy.movement_component:
		original_speed = enemy.movement_component.speed
		enemy.movement_component.set_speed(original_speed * flee_speed_multiplier)
	
	_find_nearest_heal_area()
	
	if enemy.animation_component:
		enemy.animation_component.update_animation("flee")
	
	print("💨 [Flee] ", enemy.name, " ENTRÓ EN MODO HUÍDA!")

func update(delta: float) -> void:
	if not enemy or not enemy.movement_component:
		return
	
	flee_timer += delta
	heal_area_search_timer += delta
	
	var health_percent = enemy.health_component.get_percentage()
	if health_percent > 0.6:
		print("💪 [Flee] ", enemy.name, " se recuperó! Volviendo a chase")
		enemy.reset_fight_flight_decision()
		enemy.change_behavior("chase")
		return
	
	if target_heal_area and is_instance_valid(target_heal_area):
		var distance_to_area = enemy.global_position.distance_to(target_heal_area.global_position)
		
		if distance_to_area < 2.0:
			is_moving_to_heal_area = false
			enemy.movement_component.stop()
			return
		else:
			is_moving_to_heal_area = true
			enemy.movement_component.move_towards(target_heal_area.global_position)
			
			var direction = (target_heal_area.global_position - enemy.global_position).normalized()
			if direction.length() > 0:
				var target_rotation = atan2(direction.x, direction.z)
				enemy.rotation.y = target_rotation
			
			print("🏥 [Flee] ", enemy.name, " buscando área de curación... distancia: ", distance_to_area)
			return
	
	if heal_area_search_timer >= 2.0 and not is_moving_to_heal_area:
		heal_area_search_timer = 0.0
		_find_nearest_heal_area()
	
	if flee_timer >= flee_duration:
		print("⏰ [Flee] ", enemy.name, " terminó de huir, volviendo a chase")
		enemy.reset_fight_flight_decision()
		enemy.change_behavior("chase")
		return
	
	var player = get_tree().get_first_node_in_group("Player")
	if not player:
		enemy.reset_fight_flight_decision()
		enemy.change_behavior("patrol")
		return
	
	if Engine.get_process_frames() % 30 == 0:
		flee_direction = (enemy.global_position - player.global_position).normalized()
		flee_direction.y = 0
	
	var flee_position = enemy.global_position + flee_direction * 15.0
	enemy.movement_component.move_towards(flee_position)
	
	if flee_direction.length() > 0:
		var target_rotation = atan2(flee_direction.x, flee_direction.z)
		enemy.rotation.y = target_rotation

func _find_nearest_heal_area() -> void:
	var heal_areas = get_tree().get_nodes_in_group("HealthArea")
	
	if heal_areas.is_empty():
		target_heal_area = null
		return
	
	var closest_area: HealthArea = null
	var closest_distance: float = 9999.0
	
	for area in heal_areas:
		if not is_instance_valid(area):
			continue
		
		if area.has_method("heal_enemies") and not area.heal_enemies:
			continue
		
		var distance = enemy.global_position.distance_to(area.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest_area = area
	
	target_heal_area = closest_area
	
	if target_heal_area:
		print("🏥 [Flee] ", enemy.name, " encontró área de curación a ", closest_distance, " unidades")

func exit() -> void:
	if enemy and enemy.movement_component:
		enemy.movement_component.set_speed(original_speed)
	target_heal_area = null
	is_moving_to_heal_area = false

func get_state_name() -> String:
	if is_moving_to_heal_area and target_heal_area:
		return "seeking_heal"
	return "flee"
