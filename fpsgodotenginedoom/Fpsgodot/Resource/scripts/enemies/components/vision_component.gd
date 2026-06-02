extends Node
class_name VisionComponent

var range: float = 20.0
var angle: float = 120.0
var target: Node3D

func can_see_target() -> bool:
	if not target or not is_instance_valid(target):
		return false
	
	var parent = get_parent() as CharacterBody3D
	if not parent:
		return false
	
	var distance = parent.global_position.distance_to(target.global_position)
	if distance > range:
		return false
	
	# 🔥 Si está muy cerca, considerar que puede ver
	if distance < 1.5:
		print("👁️ [Vision] Distancia muy corta (", distance, "), ataque permitido")
		return true
	
	var direction_to_target = (target.global_position - parent.global_position).normalized()
	var forward = -parent.global_transform.basis.z
	var dot = forward.dot(direction_to_target)
	var angle_to_target = rad_to_deg(acos(clamp(dot, -1.0, 1.0)))
	
	if abs(angle_to_target) > angle / 2:
		return false
	
	return has_line_of_sight()

func has_line_of_sight() -> bool:
	var parent = get_parent() as CharacterBody3D
	if not parent or not target:
		return false
	
	var space_state = parent.get_world_3d().direct_space_state
	
	# 🔥 IMPORTANTE: El origen debe estar FUERA de la collision shape del enemigo
	# Usar un offset hacia adelante para evitar la propia colisión
	var forward_dir = (target.global_position - parent.global_position).normalized()
	var origin_offset = forward_dir * 0.5  # 0.5 unidades hacia adelante
	
	var from = parent.global_position + Vector3(0, 1.0, 0) + origin_offset
	var to = target.global_position + Vector3(0, 1.0, 0)
	
	var query = PhysicsRayQueryParameters3D.create(from, to)
	
	# 🔥 Excluir al propio enemigo (capa 1)
	query.exclude = [parent]
	
	# 🔥 Detectar paredes (capa 2)
	query.collision_mask = 2  # Capa de paredes
	
	# Opcional: También detectar al player para confirmar
	# query.collision_mask = 2 | 4  # Paredes (2) + Player (4)
	
	var result = space_state.intersect_ray(query)
	
	# DEBUG: Mostrar qué detecta
	if not result.is_empty():
		var collider = result.collider
		print("🔍 [Vision] Raycast chocó con: ", collider.name if collider else "desconocido")
	
	# Si no hay colisión, hay línea de visión
	if result.is_empty():
		return true
	
	# Si colisionó con el target, hay visión
	var collider = result.collider
	if collider == target:
		return true
	
	# Si colisionó con una pared (u otro obstáculo), NO hay visión
	return false

func get_target_position() -> Vector3:
	if target and is_instance_valid(target):
		return target.global_position
	return Vector3.ZERO

func get_target() -> Node3D:
	return target

func can_see_player() -> bool:
	return can_see_target()
