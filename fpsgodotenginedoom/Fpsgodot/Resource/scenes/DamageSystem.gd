extends Node

class_name DamageSystem

# Señales
signal health_updated(health_value)
signal shield_updated(shield_value)
signal player_died

# Variables
var health: int = 100
var shield: int = 0
var max_shield: int = 100
var player: CharacterBody3D

func initialize(player_ref: CharacterBody3D):
	self.player = player_ref

func take_damage(damage: int):
	if player.god_mode: return
	
	var damage_to_shield = min(damage, shield)
	var damage_to_health = damage - damage_to_shield
	
	shield -= damage_to_shield
	health -= damage_to_health
	
	health_updated.emit(health)
	shield_updated.emit(shield)
	
	if health <= 0:
		player_died.emit()

func heal(amount: int):
	health = min(health + amount, 100)
	health_updated.emit(health)

func recharge_shield(amount: int):
	shield = min(shield + amount, max_shield)
	shield_updated.emit(shield)

func get_health() -> int:
	return health

func get_shield() -> int:
	return shield
