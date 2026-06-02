extends WeaponFireMode
class_name ShotgunFireMode

const DEFAULT_PELLETS: int = 8
const DEFAULT_SPREAD: float = 0.3
const DEFAULT_RANGE_MULTIPLIER: float = 2.5

var pellets: int
var spread: float
var range_multiplier: float
var penetration: int = 1
var damage_per_pellet: int = 0

func initialize(manager: Node, data: Dictionary) -> void:
	super.initialize(manager, data)
	
	pellets = data.get("pellets", DEFAULT_PELLETS)
	spread = data.get("spread", DEFAULT_SPREAD)
	range_multiplier = data.get("range_multiplier", DEFAULT_RANGE_MULTIPLIER)
	penetration = data.get("penetration", 1)
	
	var total_damage = data.get("damage", 30)
	damage_per_pellet = max(1, total_damage / pellets)
	
	print("ShotgunFireMode: ", pellets, " pellets, ", damage_per_pellet, " dmg/pellet, spread: ", spread)

func fire() -> Dictionary:
	var result = {
		"success": false,
		"hits": [],
		"total_damage": 0,
		"ammo_used": 0,
		"pellets_fired": pellets,
		"pellets_hit": 0,
		"enemies_hit": []
	}
	
	if not _consume_ammo(1):
		return result
	
	result.ammo_used = 1
	
	var all_hits = []
	var total_damage = 0
	var enemies_hit_set = []
	
	for i in range(pellets):
		var pellet_results = _fire_single_pellet(i)
		
		for hit in pellet_results:
			if hit.hit:
				all_hits.append(hit)
				total_damage += hit.damage
				result.pellets_hit += 1
				
				if hit.collider and hit.collider.is_in_group("Enemy"):
					if hit.collider not in enemies_hit_set:
						enemies_hit_set.append(hit.collider)
	
	result.success = result.pellets_hit > 0
	result.hits = all_hits
	result.total_damage = total_damage
	result.enemies_hit = enemies_hit_set
	
	_create_shotgun_effects()
	fired.emit(result.hits, result.total_damage)
	
	if result.pellets_hit > 0:
		print("Shotgun: ", result.pellets_hit, "/", pellets, " hits, ", enemies_hit_set.size(), " enemies, dmg: ", total_damage)
	
	return result

func _fire_single_pellet(pellet_index: int) -> Array:
	var results = []
	var direction = _calculate_pellet_direction()
	var max_distance = _get_base_range() * range_multiplier
	var camera = _get_camera()
	
	if not camera:
		return results
	
	var current_origin = camera.global_position
	var remaining_distance = max_distance
	var hits_this_pellet = 0
	var last_hit_collider = null
	
	while hits_this_pellet <= penetration and remaining_distance > 0:
		var hit_data = _perform_raycast_from_point(current_origin, direction, remaining_distance)
		
		if not hit_data.hit:
			break
		
		if hit_data.collider == last_hit_collider:
			current_origin = hit_data.position + direction * 0.5
			remaining_distance -= 0.5
			continue
		
		var distance_traveled = current_origin.distance_to(hit_data.position)
		
		_create_pellet_impact(hit_data.position, hit_data.normal, pellet_index)
		
		results.append({
			"hit": true,
			"position": hit_data.position,
			"normal": hit_data.normal,
			"collider": hit_data.collider,
			"damage": damage_per_pellet,
			"pellet_index": pellet_index,
			"penetration_count": hits_this_pellet
		})
		
		_apply_damage(hit_data.collider, damage_per_pellet)
		
		current_origin = hit_data.position + direction * 0.2
		remaining_distance -= distance_traveled
		hits_this_pellet += 1
		last_hit_collider = hit_data.collider
	
	return results

func _calculate_pellet_direction() -> Vector3:
	var camera = _get_camera()
	if not camera:
		return Vector3.FORWARD
	
	var base_direction = -camera.global_transform.basis.z
	
	var spread_x = randf_range(-spread, spread)
	var spread_y = randf_range(-spread, spread)
	
	var spread_vector = camera.global_transform.basis.x * spread_x + camera.global_transform.basis.y * spread_y
	
	return (base_direction + spread_vector).normalized()

func _perform_raycast_from_point(origin: Vector3, direction: Vector3, max_distance: float) -> Dictionary:
	var camera = _get_camera()
	if not camera:
		return {"hit": false}
	
	var space_state = camera.get_world_3d().direct_space_state
	var end = origin + direction * max_distance
	
	var query = PhysicsRayQueryParameters3D.create(origin, end)
	query.collision_mask = 0b011
	
	if weapon_manager and weapon_manager.player_node:
		query.exclude = [weapon_manager.player_node]
	
	var result = space_state.intersect_ray(query)
	
	if result:
		return {
			"hit": true,
			"collider": result.collider,
			"position": result.position,
			"normal": result.normal
		}
	
	return {"hit": false}

func _get_base_range() -> float:
	if weapon_manager and weapon_manager.ray:
		return abs(weapon_manager.ray.target_position.z)
	return 50.0

func _apply_damage(collider: Node, damage: int) -> void:
	if not collider:
		return
	
	if collider.is_in_group("Enemy"):
		if collider.has_method("take_damage"):
			collider.take_damage(damage)
			
			var healing = weapon_manager.get_node_or_null("WeaponHealingIntegration")
			if healing:
				healing.notify_enemy_hit(damage)

func _create_pellet_impact(position: Vector3, normal: Vector3, pellet_index: int) -> void:
	var decal_system = weapon_manager.get_node("WeaponDecalSystem")
	if decal_system:
		decal_system.spawn_bullet_decal(position, normal)

func _create_shotgun_effects() -> void:
	if AudioManager:
		AudioManager.play_sound("shotgun_fire")
