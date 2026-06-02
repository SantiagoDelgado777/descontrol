# res://Resource/scripts/Systems/Healing/healing_effects/StackingHealingEffect.gd
class_name StackingHealingEffect
extends HealingEffect

var initial_heal: int
var tick_heal: int
var tick_interval: float
var max_stacks: int
var current_stacks: int = 0
var time_since_last_tick: float = 0.0

func _init(p_initial_heal: int, p_tick_heal: int, p_tick_interval: float, p_max_stacks: int, p_name: String = "Curación por Cargas"):
	initial_heal = p_initial_heal
	tick_heal = p_tick_heal
	tick_interval = p_tick_interval
	max_stacks = p_max_stacks
	effect_name = p_name
	effect_description = "Cura %d inicial y %d cada %.1fs hasta %d cargas" % [initial_heal, tick_heal, tick_interval, max_stacks]

func apply_effect(player_node: Node) -> void:
	PlayerState.heal(initial_heal)
	current_stacks = 1
	is_active = true
	time_since_last_tick = 0.0
	print("💚 Carga 1: +", initial_heal, " salud")

func add_stack() -> bool:
	if current_stacks >= max_stacks:
		print("   ⚠️ Ya se alcanzó el máximo de cargas (", max_stacks, ")")
		return false
	
	current_stacks += 1
	print("   📦 Carga ", current_stacks, "/", max_stacks, " añadida")
	
	# Aplicar curación inmediata al añadir stack
	PlayerState.heal(tick_heal)
	print("   💚 +", tick_heal, " salud por nueva carga")
	
	return true

func update_effect(delta: float) -> void:
	if not is_active or is_finished or current_stacks <= 1:
		return
	
	time_since_last_tick += delta
	
	if time_since_last_tick >= tick_interval:
		var stacks_to_heal = current_stacks - 1
		PlayerState.heal(tick_heal * stacks_to_heal)
		print("💚 +", tick_heal * stacks_to_heal, " salud (", stacks_to_heal, " cargas activas)")
		time_since_last_tick = 0.0

func stop_effect() -> void:
	print("💚 Efecto de cargas terminado - Total cargas: ", current_stacks)
	super.stop_effect()
