# res://Resource/scripts/Systems/Healing/healing_effects/PercentageHealingEffect.gd
class_name PercentageHealingEffect
extends HealingEffect

var percentage: float
var is_instant: bool
var duration: float
var current_time: float = 0.0

func _init(p_percentage: float, p_is_instant: bool = true, p_duration: float = 0.0, p_name: String = "Curación Porcentual"):
	percentage = clamp(p_percentage, 0.0, 1.0)
	is_instant = p_is_instant
	duration = p_duration
	effect_name = p_name
	effect_description = "Cura %.1f%% de la salud máxima" % (percentage * 100)

func apply_effect(player_node: Node) -> void:
	var heal_amount = ceil(PlayerState.max_health * percentage)
	
	if is_instant:
		PlayerState.heal(heal_amount)
		print("💚 +", heal_amount, " (", percentage * 100, "% de salud máxima)")
		stop_effect()
	else:
		is_active = true
		current_time = 0.0
		print("💚 Iniciando curación porcentual: ", percentage * 100, "% sobre ", duration, "s")

func update_effect(delta: float) -> void:
	if not is_active or is_finished or is_instant:
		return
	
	current_time += delta
	var progress = min(1.0, current_time / duration)
	var heal_amount = ceil(PlayerState.max_health * percentage * progress)
	
	# Aquí necesitarías llevar un registro de cuánto has curado ya
	# para no curar de más
	
	if current_time >= duration:
		var total_heal = ceil(PlayerState.max_health * percentage)
		PlayerState.heal(total_heal)
		stop_effect()
