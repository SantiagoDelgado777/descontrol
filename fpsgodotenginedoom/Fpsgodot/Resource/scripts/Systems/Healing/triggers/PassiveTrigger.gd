# res://Resource/scripts/Systems/Healing/triggers/PassiveTrigger.gd
class_name PassiveTrigger
extends HealingTrigger

var apply_interval: float
var time_since_last: float = 0.0

func _init(p_effect: HealingEffect, p_apply_interval: float = 1.0):
	super(p_effect, 0.0, -1)  # Sin cooldown, usos infinitos
	apply_interval = p_apply_interval
	trigger_name = "Pasivo"

func update(delta: float, player_node: Node) -> void:
	time_since_last += delta
	if time_since_last >= apply_interval:
		trigger(player_node)
		time_since_last = 0.0
