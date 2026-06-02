extends Node
class_name HealthComponent

signal health_changed(current: int, max: int)
signal damaged(amount: int, is_fatal: bool)
signal died(hit_type: String)

var current_health: int
var max_health: int
var is_dead: bool = false
var damage_reduction: float = 0.0

func initialize(max_hp: int) -> void:
	max_health = max_hp
	current_health = max_hp

func take_damage(amount: int, hit_type: String = "default") -> void:
	if is_dead:
		return
	
	var final_damage = max(1, amount - damage_reduction)
	current_health -= final_damage
	
	var is_fatal = current_health <= 0
	
	damaged.emit(final_damage, is_fatal)
	health_changed.emit(current_health, max_health)
	
	if current_health <= 0:
		die(hit_type)

func die(hit_type: String = "default") -> void:
	if is_dead:
		return
	is_dead = true
	died.emit(hit_type)

func heal(amount: int) -> void:
	if is_dead:
		return
	current_health = min(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)

func get_percentage() -> float:
	return float(current_health) / float(max_health)
