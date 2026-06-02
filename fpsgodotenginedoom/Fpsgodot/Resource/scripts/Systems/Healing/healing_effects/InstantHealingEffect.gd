# res://Resource/scripts/Systems/Healing/healing_effects/InstantHealingEffect.gd
class_name InstantHealingEffect
extends HealingEffect

var heal_amount: int

func _init(p_heal_amount: int, p_name: String = "Curación Instantánea"):
	heal_amount = p_heal_amount
	effect_name = p_name
	effect_description = "Cura %d puntos de salud instantáneamente" % heal_amount

func apply_effect(player_node: Node) -> void:
	PlayerState.heal(heal_amount)
	print("💚 +", heal_amount, " salud (instantánea)")
	stop_effect()  # Termina inmediatamente después de aplicar

func update_effect(delta: float) -> void:
	# No hace nada en updates
	pass
