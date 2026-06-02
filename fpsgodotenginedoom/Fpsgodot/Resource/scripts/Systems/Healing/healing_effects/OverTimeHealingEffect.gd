# res://Resource/scripts/Systems/Healing/healing_effects/OverTimeHealingEffect.gd
class_name OverTimeHealingEffect
extends HealingEffect

var heal_per_second: float
var duration: float
var current_time: float = 0.0
var total_healed: int = 0

func _init(p_heal_per_second: float, p_duration: float, p_name: String = "Regeneración"):
	heal_per_second = p_heal_per_second
	duration = p_duration
	effect_name = p_name
	effect_description = "Cura %.1f salud por segundo durante %.1f segundos" % [heal_per_second, duration]

func apply_effect(player_node: Node) -> void:
	is_active = true
	current_time = 0.0
	total_healed = 0
	print("💚 Iniciando regeneración: ", heal_per_second, "/s por ", duration, "s")

func update_effect(delta: float) -> void:
	if not is_active or is_finished:
		return
	
	current_time += delta
	var heal_this_frame = heal_per_second * delta
	PlayerState.heal(ceil(heal_this_frame))
	total_healed += ceil(heal_this_frame)
	
	if current_time >= duration:
		print("💚 Regeneración completada - Total curado: ", total_healed)
		stop_effect()

func get_debug_info() -> Dictionary:
	var info = super.get_debug_info()
	info["progress"] = current_time / duration if duration > 0 else 0
	info["time_remaining"] = max(0, duration - current_time)
	info["total_healed"] = total_healed
	return info
