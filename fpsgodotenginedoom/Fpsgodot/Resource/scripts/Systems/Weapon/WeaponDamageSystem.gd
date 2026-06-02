# WeaponDamageSystem.gd
extends Node
class_name WeaponDamageSystem

# ===== SEÑALES =====
signal player_damage_updated(total_damage: int)

# ===== VARIABLES =====
var weapon_manager: WeaponManager
var current_total_damage: int = 10

# ===== INICIALIZACIÓN =====
func initialize(manager: WeaponManager) -> void:
	weapon_manager = manager
	print("💥 WeaponDamageSystem inicializado")

# ===== CÁLCULO DE DAÑO =====
func get_total_damage(weapon_data: Dictionary) -> int:
	if weapon_data.is_empty():
		return 0
	
	var base_damage = weapon_data.get("damage", 10)
	var weapon_id = weapon_data.get("weapon_type", -1)
	
	# Aplicar bonificaciones de nivel
	var level_system = _get_level_system()
	if level_system and weapon_id != -1:
		var stats = level_system.get_weapon_stats(weapon_id)
		var damage_bonus = stats.get("damage_bonus", 0)
		base_damage += damage_bonus
	
	# Aplicar mejoras de arma
	var upgrade_system = _get_upgrade_system()
	if upgrade_system and weapon_id != -1:
		var bonuses = upgrade_system.calculate_weapon_bonuses(weapon_id)
		base_damage = int(base_damage * bonuses.get("damage_multiplier", 1.0))
	
	current_total_damage = base_damage
	return base_damage

func update_damage(weapon_data: Dictionary) -> void:
	var damage = get_total_damage(weapon_data)
	player_damage_updated.emit(damage)

# ===== SISTEMAS EXTERNOS =====
func _get_level_system():
	return weapon_manager.get_tree().get_first_node_in_group("WeaponLevelSystem")

func _get_upgrade_system():
	return weapon_manager.get_node_or_null("WeaponUpgradeSystem")

# ===== APLICACIÓN DE DAÑO =====
func apply_damage_to_enemy(enemy: Node, damage: int) -> bool:
	if not enemy.has_method("take_damage"):
		return false
	
	enemy.take_damage(damage)
	
	# Notificar al sistema de curación
	var healing = weapon_manager.get_node_or_null("WeaponHealingIntegration")
	if healing:
		healing.notify_enemy_hit(damage)
	
	return true

func apply_damage_to_destructible(obj: Node, damage: int) -> bool:
	if obj.has_method("take_damage"):
		obj.take_damage(damage)
		return true
	elif obj.has_method("destroy"):
		obj.destroy()
		return true
	return false

# ===== DEBUG =====
func debug_status() -> void:
	print("   💥 DAMAGE SYSTEM:")
	print("      Daño actual: ", current_total_damage)
