# WeaponDecalSystem.gd
extends Node
class_name WeaponDecalSystem

# ===== CONSTANTES =====
const MAX_DECALS: int = 15
const DECAL_LIFETIME: float = 25.0
const DECAL_OFFSET: float = 0.02

# ===== VARIABLES =====
var weapon_manager: WeaponManager
var decal_scene: PackedScene = preload("res://Resource/scenes/decal/bullet_decal.tscn")
var spawned_decals: Array = []
var decal_enabled: bool = true

# ===== INICIALIZACIÓN =====
func initialize(manager: WeaponManager) -> void:
	weapon_manager = manager
	print("🎯 WeaponDecalSystem inicializado")

# ===== SPAWN DE DECALS =====
func spawn_bullet_decal(position: Vector3, normal: Vector3) -> void:
	if not decal_enabled or not decal_scene:
		return
	
	var decal_instance = decal_scene.instantiate()
	var scene_root = _get_scene_root()
	
	if not scene_root:
		return
	
	scene_root.add_child(decal_instance)
	
	# Posicionar el decal
	decal_instance.global_position = position + normal * DECAL_OFFSET
	decal_instance.look_at(position + normal, Vector3.UP)
	
	# Configurar lifetime
	if decal_instance.has_method("set_lifetime"):
		decal_instance.set_lifetime(DECAL_LIFETIME)
	
	_manage_decal_limit(decal_instance)

func _get_scene_root() -> Node:
	if weapon_manager.player_node and weapon_manager.player_node.get_tree():
		return weapon_manager.player_node.get_tree().current_scene
	return null

func _manage_decal_limit(new_decal: Node3D) -> void:
	spawned_decals.append(new_decal)
	
	if spawned_decals.size() > MAX_DECALS:
		var oldest_decal = spawned_decals.pop_front()
		if is_instance_valid(oldest_decal):
			oldest_decal.queue_free()

# ===== CONFIGURACIÓN =====
func set_decal_enabled(enabled: bool) -> void:
	decal_enabled = enabled

func clear_all_decals() -> void:
	for decal in spawned_decals:
		if is_instance_valid(decal):
			decal.queue_free()
	spawned_decals.clear()

# ===== DEBUG =====
func debug_status() -> void:
	print("   🎯 DECAL SYSTEM:")
	print("      Decals activos: ", spawned_decals.size(), "/", MAX_DECALS)
	print("      Decals habilitados: ", decal_enabled)
