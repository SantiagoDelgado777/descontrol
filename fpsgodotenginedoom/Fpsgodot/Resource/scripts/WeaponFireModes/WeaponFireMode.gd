# WeaponFireMode.gd (Clase base abstracta)
class_name WeaponFireMode
extends RefCounted

# Señales comunes
signal fired(hits: Array, total_damage: int)
signal ammo_consumed(amount: int)

# Referencias
var weapon_manager: Node
var weapon_data: Dictionary

func initialize(manager: Node, data: Dictionary) -> void:
	weapon_manager = manager
	weapon_data = data

# Método abstracto que cada modo debe implementar
func fire() -> Dictionary:
	assert(false, "fire() must be overridden by subclass")
	return {"success": false}

# Métodos comunes
func _get_camera() -> Camera3D:
	return weapon_manager.camera if weapon_manager else null

func _get_ammo_system():
	return weapon_manager.get_node("WeaponAmmoSystem") if weapon_manager else null

func _consume_ammo(amount: int) -> bool:
	var ammo_system = _get_ammo_system()
	if ammo_system and ammo_system.ammo >= amount:
		ammo_system.use_ammo(amount)
		ammo_consumed.emit(amount)
		return true
	return false

func _notify_healing_system():
	var healing = weapon_manager.get_node_or_null("WeaponHealingIntegration")
	if healing:
		healing.notify_weapon_fired()
