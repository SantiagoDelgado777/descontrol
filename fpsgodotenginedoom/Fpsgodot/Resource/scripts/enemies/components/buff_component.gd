class_name BuffComponent
extends Node

class ActiveBuff:
	var type: String
	var duration: float
	var multiplier: float
	var elapsed: float = 0.0
	var on_remove: Callable
	
	func _init(p_type: String, p_duration: float, p_multiplier: float):
		type = p_type
		duration = p_duration
		multiplier = p_multiplier

var active_buffs: Dictionary = {}
var enemy: BaseEnemy

func _ready() -> void:
	enemy = get_parent() as BaseEnemy

func add_buff(buff_type: String, duration: float, multiplier: float) -> void:
	if active_buffs.has(buff_type):
		# Renovar buff existente
		active_buffs[buff_type].duration = duration
		active_buffs[buff_type].elapsed = 0.0
	else:
		active_buffs[buff_type] = ActiveBuff.new(buff_type, duration, multiplier)
		_apply_buff_effect(buff_type, multiplier)

func update(delta: float) -> void:
	var to_remove: Array = []
	
	for buff_type in active_buffs.keys():
		var buff = active_buffs[buff_type]
		buff.elapsed += delta
		
		if buff.elapsed >= buff.duration:
			to_remove.append(buff_type)
	
	for buff_type in to_remove:
		remove_buff(buff_type)

func remove_buff(buff_type: String) -> void:
	if active_buffs.has(buff_type):
		_remove_buff_effect(buff_type, active_buffs[buff_type].multiplier)
		active_buffs.erase(buff_type)

func _apply_buff_effect(buff_type: String, multiplier: float) -> void:
	if not enemy:
		return
	
	match buff_type:
		"damage_boost":
			enemy.enemy_stats.damage = int(enemy.enemy_stats.damage * multiplier)
		"speed_boost":
			enemy.movement_component.set_speed(enemy.movement_component.speed * multiplier)
		"cooldown_reduction":
			enemy.enemy_stats.attack_cooldown = enemy.enemy_stats.attack_cooldown * multiplier

func _remove_buff_effect(buff_type: String, multiplier: float) -> void:
	if not enemy:
		return
	
	match buff_type:
		"damage_boost":
			enemy.enemy_stats.damage = int(enemy.enemy_stats.damage / multiplier)
		"speed_boost":
			enemy.movement_component.set_speed(enemy.movement_component.speed / multiplier)
		"cooldown_reduction":
			enemy.enemy_stats.attack_cooldown = enemy.enemy_stats.attack_cooldown / multiplier

func has_buff(buff_type: String) -> bool:
	return active_buffs.has(buff_type)

func get_buff_multiplier(buff_type: String) -> float:
	if active_buffs.has(buff_type):
		return active_buffs[buff_type].multiplier
	return 1.0

func clear_all_buffs() -> void:
	for buff_type in active_buffs.keys():
		remove_buff(buff_type)
