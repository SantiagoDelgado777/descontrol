# res://Resource/scripts/Systems/Healing/healing_effects/HealingEffect.gd
class_name HealingEffect
extends RefCounted

signal effect_finished(effect: HealingEffect)

var effect_name: String = "Base Effect"
var effect_description: String = ""
var is_active: bool = false
var is_finished: bool = false

func apply_effect(player_node: Node) -> void:
	push_error("apply_effect() must be implemented by subclass")
	pass

func update_effect(delta: float) -> void:
	push_error("update_effect() must be implemented by subclass")
	pass

func stop_effect() -> void:
	is_active = false
	is_finished = true
	effect_finished.emit(self)

func get_debug_info() -> Dictionary:
	return {
		"name": effect_name,
		"active": is_active,
		"finished": is_finished
	}
