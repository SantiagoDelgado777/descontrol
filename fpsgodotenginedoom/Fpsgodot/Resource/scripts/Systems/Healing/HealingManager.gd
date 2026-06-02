extends Node
class_name HealingManager

signal healing_effect_applied(effect_name: String, amount: int)
signal healing_trigger_activated(trigger_name: String)

var active_effects: Array[HealingEffect] = []
var active_triggers: Dictionary = {}
var player_node: Node

func initialize(player: Node) -> void:
	player_node = player
	print("✅ HealingManager inicializado")

func _process(delta: float) -> void:
	var effects_to_remove: Array[HealingEffect] = []
	
	for effect in active_effects:
		if effect.is_finished:
			effects_to_remove.append(effect)
		else:
			effect.update_effect(delta)
	
	for effect in effects_to_remove:
		active_effects.erase(effect)
	
	for trigger_name in active_triggers:
		var trigger = active_triggers[trigger_name]
		if trigger is PassiveTrigger:
			trigger.update(delta, player_node)

func apply_healing_effect(effect: HealingEffect) -> void:
	effect.apply_effect(player_node)
	if not effect.is_finished:
		active_effects.append(effect)
	healing_effect_applied.emit(effect.effect_name, 0)

func create_instant_heal(amount: int, name: String = "Curación Instantánea") -> InstantHealingEffect:
	return InstantHealingEffect.new(amount, name)

func create_over_time_heal(amount_per_sec: float, duration: float, name: String = "Regeneración") -> OverTimeHealingEffect:
	return OverTimeHealingEffect.new(amount_per_sec, duration, name)

func create_percentage_heal(percentage: float, is_instant: bool = true, duration: float = 0.0, name: String = "Curación Porcentual") -> PercentageHealingEffect:
	return PercentageHealingEffect.new(percentage, is_instant, duration, name)

func create_stacking_heal(initial: int, tick: int, interval: float, max_stacks: int, name: String = "Curación por Cargas") -> StackingHealingEffect:
	return StackingHealingEffect.new(initial, tick, interval, max_stacks, name)

func create_lifesteal(percentage: float, permanent: bool = true, duration: float = 0.0, name: String = "Robo de Vida") -> LifestealHealingEffect:
	print("   🔧 Creando LifestealEffect: ", name)
	print("      percentage: ", percentage)
	print("      permanent: ", permanent)
	print("      duration: ", duration)
	
	var effect = LifestealHealingEffect.new(percentage, permanent, duration, name)
	
	if permanent:
		effect.is_active = true
		print("      ✅ Efecto permanente activado")
	
	return effect

func register_trigger(trigger_name: String, trigger: HealingTrigger) -> void:
	active_triggers[trigger_name] = trigger
	print("✅ Trigger registrado: ", trigger_name, " (", trigger.trigger_name, ")")
	
	if not trigger or not trigger.effect_to_apply:
		print("   ⚠️ Trigger sin efecto asociado")
		return
	
	var effect = trigger.effect_to_apply
	
	if effect is LifestealHealingEffect:
		print("   🔧 Procesando LifestealEffect: ", effect.effect_name)
		
		if not effect.player_node_ref:
			print("      🔥 Llamando a apply_effect() para asignar referencia...")
			effect.apply_effect(player_node)
			print("      ✅ apply_effect() completado")
		
		if not effect.is_active:
			print("      ⚠️ Efecto no activo, activando...")
			effect.is_active = true
	
	if effect not in active_effects:
		active_effects.append(effect)
		print("   ✅ Efecto añadido a active_effects (ahora hay ", active_effects.size(), " efectos)")
	else:
		print("   ⏩ Efecto ya estaba en active_effects")

func remove_trigger(trigger_name: String) -> void:
	if trigger_name in active_triggers:
		var trigger = active_triggers[trigger_name]
		
		if trigger and trigger.effect_to_apply:
			trigger.effect_to_apply.is_active = false
			print("   ⏸️ Efecto desactivado: ", trigger.effect_to_apply.effect_name)
		
		active_triggers.erase(trigger_name)
		print("🗑️ Trigger eliminado: ", trigger_name)

func trigger_event(event_type: String, event_data = null) -> bool:
	if event_type in active_triggers:
		var trigger = active_triggers[event_type]
		var success = trigger.trigger(player_node)
		if success:
			healing_trigger_activated.emit(trigger.trigger_name)
		return success
	return false

func on_weapon_fired() -> void:
	trigger_event("on_fire")

func on_enemy_hit(damage: int) -> void:
	print("🎯 HealingManager.on_enemy_hit() llamado con daño: ", damage)
	print("   active_effects.size() = ", active_effects.size())
	
	for i in range(active_effects.size()):
		var effect = active_effects[i]
		print("   Efecto[", i, "]: ", effect.effect_name, 
			  " (", effect.get_class(), ") - Activo: ", effect.is_active)
	
	var triggered = trigger_event("on_hit")
	print("   trigger_event('on_hit') result: ", triggered)
	
	var lifesteal_found = false
	for effect in active_effects:
		if effect is LifestealHealingEffect:
			lifesteal_found = true
			print("   💀 Encontrado LifestealEffect: ", effect.effect_name)
			print("      is_active: ", effect.is_active, " is_finished: ", effect.is_finished)
			
			if effect.is_active and not effect.is_finished:
				effect.on_damage_dealt(damage)
			else:
				print("      ⚠️ Efecto no activo o terminado")
	
	if not lifesteal_found:
		print("   ⚠️ No se encontró ningún LifestealEffect en active_effects")
		
		var types = {}
		for effect in active_effects:
			types[effect.get_class()] = types.get(effect.get_class(), 0) + 1
		if types.size() > 0:
			print("   Tipos de efectos presentes: ", types)

func on_enemy_killed() -> void:
	print("💀 HealingManager.on_enemy_killed() llamado")
	trigger_event("on_kill")

func on_reload() -> void:
	print("🔄 HealingManager.on_reload() llamado")
	trigger_event("on_reload")

func clear_all_effects() -> void:
	for effect in active_effects:
		effect.stop_effect()
	active_effects.clear()
	print("🧹 Todos los efectos de curación limpiados")

func get_active_effects_info() -> Array[Dictionary]:
	var info = []
	for effect in active_effects:
		info.append(effect.get_debug_info())
	return info

func debug_status() -> void:
	print("=== 💚 HEALING MANAGER ===")
	print("Efectos activos: ", active_effects.size())
	for i in range(active_effects.size()):
		var effect = active_effects[i]
		print("  [", i+1, "] ", effect.effect_name, " - Activo: ", effect.is_active, " - Clase: ", effect.get_class())
	
	print("Triggers registrados: ", active_triggers.size())
	for trigger_name in active_triggers:
		var trigger = active_triggers[trigger_name]
		print("  - ", trigger_name, ": ", trigger.trigger_name, " (Usos: ", trigger.uses_remaining, ")")
		if trigger.effect_to_apply:
			print("     Efecto: ", trigger.effect_to_apply.effect_name)

func remove_weapon_triggers(slot: int) -> void:
	var prefix = "weapon_" + str(slot)
	var triggers_to_remove = []
	
	for trigger_name in active_triggers.keys():
		if trigger_name.begins_with(prefix):
			triggers_to_remove.append(trigger_name)
	
	for trigger_name in triggers_to_remove:
		var trigger = active_triggers[trigger_name]
		
		if trigger and trigger.effect_to_apply and trigger.effect_to_apply in active_effects:
			trigger.effect_to_apply.stop_effect()
			active_effects.erase(trigger.effect_to_apply)
			print("   🧹 Efecto asociado eliminado de active_effects")
		
		active_triggers.erase(trigger_name)
		print("   🗑️ Trigger eliminado: ", trigger_name)
	
	print("   🧹 Triggers del arma slot ", slot, " eliminados: ", triggers_to_remove.size())

func remove_all_weapon_triggers() -> void:
	var triggers_to_remove = []
	
	for trigger_name in active_triggers.keys():
		if trigger_name.begins_with("weapon_"):
			triggers_to_remove.append(trigger_name)
	
	for trigger_name in triggers_to_remove:
		var trigger = active_triggers[trigger_name]
		
		if trigger and trigger.effect_to_apply and trigger.effect_to_apply in active_effects:
			trigger.effect_to_apply.stop_effect()
			active_effects.erase(trigger.effect_to_apply)
		
		active_triggers.erase(trigger_name)
	
	print("🧹 Todos los triggers de armas eliminados: ", triggers_to_remove.size())

func remove_effect_by_name(effect_name: String) -> void:
	var effects_to_remove = []
	
	for effect in active_effects:
		if effect.effect_name == effect_name:
			effects_to_remove.append(effect)
			effect.stop_effect()
	
	for effect in effects_to_remove:
		active_effects.erase(effect)
	
	print("🧹 Efectos eliminados: ", effects_to_remove.size())
