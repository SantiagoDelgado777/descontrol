# res://Resource/scripts/Systems/Healing/triggers/OnFireTrigger.gd
class_name OnFireTrigger
extends HealingTrigger

func _init(p_effect: HealingEffect, p_cooldown: float = 0.0, p_max_uses: int = -1):
	super(p_effect, p_cooldown, p_max_uses)
	trigger_name = "Al Disparar"
