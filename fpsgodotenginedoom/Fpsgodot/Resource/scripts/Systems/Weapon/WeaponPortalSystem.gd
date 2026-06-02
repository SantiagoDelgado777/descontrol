# WeaponPortalSystem.gd
extends Node
class_name WeaponPortalSystem

# ===== CONSTANTES =====
const PORTAL_SCENE_PATH: String = "res://Resource/scenes/portal.tscn"
const PORTAL_OFFSET: float = 0.2

# ===== VARIABLES =====
var weapon_manager: WeaponManager
var player_node: Node
var ray: RayCast3D

var portal_entrance: Node3D = null
var portal_exit: Node3D = null
var portal_scene: PackedScene = preload("res://Resource/scenes/portal.tscn")

# ===== INICIALIZACIÓN =====
func initialize(manager: WeaponManager) -> void:
	weapon_manager = manager
	player_node = manager.player_node
	ray = manager.ray
	print("🌀 WeaponPortalSystem inicializado")

# ===== DISPARAR PORTAL =====
func fire_portal(portal_mode: int) -> bool:
	if not ray or not _has_ammo():
		return false
	
	ray.force_raycast_update()
	if not ray.is_colliding():
		AudioManager.play_sound("error")
		return false
	
	var collision_point = ray.get_collision_point()
	var collision_normal = ray.get_collision_normal()
	
	var portal = _create_portal()
	if not portal:
		return false
	
	_position_portal(portal, collision_point, collision_normal)
	
	_consume_ammo()
	_update_portal_reference(portal_mode, portal)
	
	if portal_entrance and portal_exit:
		_connect_portals()
	
	AudioManager.play_sound("portal_place")
	return true

func _has_ammo() -> bool:
	var ammo_system = weapon_manager.get_node("WeaponAmmoSystem")
	return ammo_system and ammo_system.ammo > 0

func _consume_ammo() -> void:
	var ammo_system = weapon_manager.get_node("WeaponAmmoSystem")
	if ammo_system:
		ammo_system.use_ammo(1)

# ===== CREACIÓN DE PORTALES =====
func _create_portal() -> Node3D:
	if not portal_scene:
		if not ResourceLoader.exists(PORTAL_SCENE_PATH):
			return null
		portal_scene = load(PORTAL_SCENE_PATH)
	
	if not portal_scene:
		return null
	
	var portal = portal_scene.instantiate()
	var root = _get_scene_root()
	if not root:
		root = player_node.get_tree().root
	
	root.add_child(portal)
	return portal

func _get_scene_root() -> Node:
	if player_node and player_node.get_tree():
		return player_node.get_tree().current_scene
	return null

func _position_portal(portal: Node3D, position: Vector3, normal: Vector3) -> void:
	portal.global_position = position + normal * PORTAL_OFFSET
	portal.visible = true

func _update_portal_reference(portal_mode: int, portal: Node3D) -> void:
	if portal_mode == 0:  # Portal azul (entrada)
		if portal_entrance and is_instance_valid(portal_entrance):
			portal_entrance.queue_free()
		portal.is_entrance = true
		portal.portal_color = Color(0, 0.8, 1)
		portal_entrance = portal
	else:  # Portal naranja (salida)
		if portal_exit and is_instance_valid(portal_exit):
			portal_exit.queue_free()
		portal.is_entrance = false
		portal.portal_color = Color(1, 0.5, 0)
		portal_exit = portal

func _connect_portals() -> void:
	if not portal_entrance or not portal_exit:
		return
	
	# Conectar usando métodos si existen
	if portal_entrance.has_method("set_other_portal"):
		portal_entrance.set_other_portal(portal_exit)
	if portal_exit.has_method("set_other_portal"):
		portal_exit.set_other_portal(portal_entrance)
	
	# Conectar usando propiedades si existen
	if "other_portal_node" in portal_entrance:
		portal_entrance.other_portal_node = portal_exit
	if "other_portal_node" in portal_exit:
		portal_exit.other_portal_node = portal_entrance
	
	print("✅ Portales conectados")

# ===== LIMPIEZA =====
func clear_portals() -> void:
	if portal_entrance and is_instance_valid(portal_entrance):
		portal_entrance.queue_free()
		portal_entrance = null
	
	if portal_exit and is_instance_valid(portal_exit):
		portal_exit.queue_free()
		portal_exit = null

# ===== DEBUG =====
func debug_status() -> void:
	print("   🌀 PORTAL SYSTEM:")
	print("      Portal entrada: ", "✅" if portal_entrance else "❌")
	print("      Portal salida: ", "✅" if portal_exit else "❌")
