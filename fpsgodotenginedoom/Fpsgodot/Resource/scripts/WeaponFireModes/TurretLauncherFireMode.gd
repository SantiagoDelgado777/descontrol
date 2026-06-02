class_name TurretLauncherFireMode
extends WeaponFireMode

var turret_scene = preload("res://Resource/scenes/weapons/PlayerTurret.tscn")
var active_turrets: Array = []
var max_turrets: int = 3
var turret_health: int = 80
var turret_damage: int = 20
var turret_fire_rate: float = 1.2
var turret_range: float = 18.0
var owner_player: Node = null

# 🔥 OFFSET MANUAL - AJUSTA SEGÚN TU MODELO
const HEIGHT_OFFSET: float = 0.9

func initialize(manager: Node, data: Dictionary) -> void:
	super.initialize(manager, data)
	
	if manager.has_method("get_player_node"):
		owner_player = manager.get_player_node()
	elif "player_node" in manager:
		owner_player = manager.player_node
	else:
		owner_player = manager.get_tree().get_first_node_in_group("Player")
	
	var turret_config = data.get("turret_config", {})
	max_turrets = turret_config.get("max_turrets", 3)
	turret_health = turret_config.get("health", 80)
	turret_damage = turret_config.get("damage", 20)
	turret_fire_rate = turret_config.get("fire_rate", 1.2)
	turret_range = turret_config.get("range", 18.0)
	
	print("🔫 Lanza Torretas inicializado (Solo para arma tipo 12)")

# 🔥 VERIFICAR QUE EL ARMA ACTUAL SEA LA CORRECTA
func _is_correct_weapon_equipped() -> bool:
	if not weapon_manager:
		return false
	
	var current_weapon = weapon_manager.current_weapon
	if current_weapon.is_empty():
		return false
	
	var weapon_type = current_weapon.get("weapon_type", -1)
	var is_turret_launcher = (weapon_type == 12) or current_weapon.get("is_turret_launcher", false)
	
	if not is_turret_launcher:
		print("⚠️ [Lanza Torretas] Arma actual NO es Lanza Torretas. Ignorando disparo.")
	
	return is_turret_launcher

func fire() -> Dictionary:
	var result = {"success": false, "hits": [], "total_damage": 0}
	
	# 🔥 CRÍTICO: Verificar que el arma correcta está equipada
	if not _is_correct_weapon_equipped():
		return result
	
	if not _consume_ammo(1):
		return result
	
	cleanup_destroyed_turrets()
	
	if active_turrets.size() >= max_turrets:
		if owner_player and owner_player.has_method("show_message"):
			owner_player.show_message("Máximo de torretas alcanzado")
		return result
	
	var placement = _get_turret_placement()
	
	if placement == Vector3.ZERO:
		if owner_player and owner_player.has_method("show_message"):
			owner_player.show_message("No hay superficie para colocar torreta")
		return result
	
	_place_turret(placement)
	result.success = true
	return result

func _get_turret_placement() -> Vector3:
	if not owner_player:
		return Vector3.ZERO
	
	var camera = owner_player.get_viewport().get_camera_3d()
	if not camera:
		return Vector3.ZERO
	
	var mouse_pos = owner_player.get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_direction = camera.project_ray_normal(mouse_pos)
	
	var space_state = owner_player.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		ray_origin, 
		ray_origin + ray_direction * 20.0
	)
	query.collision_mask = 1
	query.exclude = [owner_player]
	
	var result = space_state.intersect_ray(query)
	
	if result and result.normal.y > 0.5:
		return Vector3(result.position.x, result.position.y + HEIGHT_OFFSET, result.position.z)
	
	return Vector3.ZERO

func _place_turret(position: Vector3):
	var turret = turret_scene.instantiate()
	var world = owner_player.get_parent()
	if not world:
		world = owner_player.get_tree().current_scene
	
	world.add_child(turret)
	turret.global_position = position
	
	turret.setup({
		"health": turret_health,
		"damage": turret_damage,
		"fire_rate": turret_fire_rate,
		"range": turret_range,
		"owner": owner_player
	})
	
	if turret.has_signal("turret_destroyed"):
		turret.turret_destroyed.connect(_on_turret_destroyed)
	
	active_turrets.append(turret)

func _on_turret_destroyed(turret):
	if turret in active_turrets:
		active_turrets.erase(turret)

func cleanup_destroyed_turrets():
	var alive = []
	for turret in active_turrets:
		if is_instance_valid(turret):
			alive.append(turret)
	active_turrets = alive

func _consume_ammo(amount: int) -> bool:
	var ammo_system = weapon_manager.get_node("WeaponAmmoSystem")
	if not ammo_system:
		return false
	if ammo_system.ammo < amount:
		return false
	ammo_system.ammo -= amount
	return true
