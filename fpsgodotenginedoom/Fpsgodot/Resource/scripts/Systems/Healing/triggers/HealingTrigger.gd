# res://Resource/scripts/Systems/Healing/triggers/HealingTrigger.gd
class_name HealingTrigger
extends RefCounted

signal triggered(effect: HealingEffect)

var trigger_name: String = "Base Trigger"
var effect_to_apply: HealingEffect
var cooldown: float = 0.0
var last_trigger_time: float = 0.0
var max_uses: int = -1  # -1 = infinito
var uses_remaining: int = -1

func _init(p_effect: HealingEffect, p_cooldown: float = 0.0, p_max_uses: int = -1):
	effect_to_apply = p_effect
	cooldown = p_cooldown
	max_uses = p_max_uses
	uses_remaining = p_max_uses

func can_trigger() -> bool:
	if max_uses > 0 and uses_remaining <= 0:
		return false
	
	if cooldown > 0:
		var time_since_last = Time.get_unix_time_from_system() - last_trigger_time
		if time_since_last < cooldown:
			return false  # <-- CORREGIDO: false minúscula
	
	return true

func trigger(player_node: Node) -> bool:
	if not can_trigger():
		return false
	
	effect_to_apply.apply_effect(player_node)
	last_trigger_time = Time.get_unix_time_from_system()
	
	if max_uses > 0:
		uses_remaining -= 1
		if uses_remaining <= 0:
			print("⚠️ Trigger sin usos restantes")
	
	triggered.emit(effect_to_apply)
	return true

func reset_uses():
	uses_remaining = max_uses
