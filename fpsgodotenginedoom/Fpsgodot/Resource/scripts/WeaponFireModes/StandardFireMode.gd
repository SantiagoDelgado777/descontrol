# StandardFireMode.gd (VERSIÓN CORREGIDA)
class_name StandardFireMode
extends WeaponFireMode

var ray: RayCast3D
var damage_system: WeaponDamageSystem  # 🔥 AÑADIR REFERENCIA

func initialize(manager: Node, data: Dictionary) -> void:
	super.initialize(manager, data)
	_find_raycast()
	# 🔥 OBTENER REFERENCIA AL SISTEMA DE DAÑO
	damage_system = weapon_manager.get_node("WeaponDamageSystem")

func _find_raycast() -> void:
	if weapon_manager.player_node and weapon_manager.player_node.has_node("Head/Camera3D/RayCast3D"):
		ray = weapon_manager.player_node.get_node("Head/Camera3D/RayCast3D")

func fire() -> Dictionary:
	var result = {
		"success": false,
		"hits": [],
		"total_damage": 0
	}
	
	# Consumir munición
	if not _consume_ammo(1):
		return result
	
	# Realizar disparo
	if _perform_shot():
		var damage = _calculate_damage()
		result.success = true
		result.total_damage = damage
		
		# Obtener información del hit
		if ray and ray.is_colliding():
			var collider = ray.get_collider()
			result.hits.append({
				"collider": collider,
				"position": ray.get_collision_point(),
				"damage": damage
			})
	
	return result

func _perform_shot() -> bool:
	if not ray:
		return false
	
	ray.force_raycast_update()
	_handle_shot_result()
	return true

func _handle_shot_result() -> void:
	if not ray.is_colliding():
		print("⚠️ [StandardFireMode] Raycast no colisionó")
		return
	
	var collider = ray.get_collider()
	var position = ray.get_collision_point()
	var normal = ray.get_collision_normal()
	var damage = _calculate_damage()
	
	# DEBUG: Mostrar qué se golpeó
	print("🎯 [StandardFireMode] Colisión detectada:")
	print("   - Objeto: ", collider.name)
	print("   - Layer: ", collider.collision_layer)
	print("   - Grupo Enemy: ", collider.is_in_group("Enemy"))
	
	# SIEMPRE generar decal (incluso antes de verificar si es enemigo)
	_create_impact_effect(position, normal, "impact")
	
	# Luego aplicar daño si es enemigo
	if collider.is_in_group("Enemy"):
		print("💥 [StandardFireMode] Impacto en enemigo - Daño: ", damage)
		if damage_system:
			damage_system.apply_damage_to_enemy(collider, damage)
		elif collider.has_method("take_damage"):
			collider.take_damage(damage)

func _calculate_damage() -> int:
	if damage_system:
		return damage_system.get_total_damage(weapon_data)
	
	# Fallback
	var level_system = _get_level_system()
	var base_damage = weapon_data.get("damage", 10)
	var weapon_id = weapon_data.get("weapon_type", -1)
	
	if level_system and weapon_id != -1:
		var stats = level_system.get_weapon_stats(weapon_id)
		var damage_bonus = stats.get("damage_bonus", 0)
		base_damage += damage_bonus
	
	return base_damage

func _apply_damage_to_enemy(enemy: Node, damage: int) -> void:
	# ❌ ELIMINAR ESTE MÉTODO - YA NO SE USA
	# Ahora usamos damage_system.apply_damage_to_enemy()
	pass

func _create_impact_effect(position: Vector3, normal: Vector3, type: String) -> void:
	print("🎯 [StandardFireMode] Creando impacto - Tipo: ", type, " Posición: ", position)
	
	# 🔥 GENERAR DECAL SIEMPRE (sin condiciones)
	var decal_system = weapon_manager.get_node("WeaponDecalSystem")
	if decal_system:
		decal_system.spawn_bullet_decal(position, normal)
		print("   ✅ Decal generado")
	else:
		print("   ❌ No se encontró WeaponDecalSystem")
	
	# Sonido (opcional, puede fallar silenciosamente)
	if AudioManager:
		AudioManager.play_sound("bullet_impact_" + type)

func _get_level_system():
	return weapon_manager.get_tree().get_first_node_in_group("WeaponLevelSystem")
