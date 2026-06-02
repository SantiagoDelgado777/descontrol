# WeaponHealingIntegration.gd - Versión corregida
extends Node
class_name WeaponHealingIntegration

var weapon_manager: WeaponManager
var healing_manager: HealingManager
var slot_effects: Dictionary = {}
var slot_triggers: Dictionary = {}

func initialize(manager: WeaponManager) -> void:
	weapon_manager = manager
	_find_healing_manager()
	print("✅ WeaponHealingIntegration inicializado")

func _find_healing_manager() -> void:
	if weapon_manager and weapon_manager.player_node:
		if weapon_manager.player_node.has_node("HealingManager"):
			healing_manager = weapon_manager.player_node.get_node("HealingManager")
			print("   ✅ HealingManager encontrado: ", healing_manager)

func register_weapon_effects(slot: int, weapon_data: Dictionary) -> void:
	print("\n📝 [WeaponHealingIntegration] register_weapon_effects() INICIADO")
	print("   Slot: ", slot)
	print("   weapon_data tiene healing_effects? ", weapon_data.has("healing_effects"))
	
	if not healing_manager:
		print("   ❌ No se pueden registrar efectos: healing_manager no disponible")
		return
	
	if not weapon_data.has("healing_effects"):
		print("   ℹ️ El arma no tiene efectos curativos")
		return
	
	# 🔥 CRÍTICO: Limpiar efectos del slot ANTES de registrar nuevos
	clear_weapon_effects(slot)
	
	var effects = weapon_data.healing_effects
	print("   📝 Registrando ", effects.size(), " efectos curativos para slot ", slot)
	
	for i in range(effects.size()):
		var effect_data = effects[i]
		print("\n   --- Procesando efecto ", i+1, "/", effects.size(), " ---")
		print("      Datos: ", effect_data)
		_register_single_effect(slot, effect_data)
	
	print("   ✅ Registro completado para slot ", slot)
	print("   📊 HealingManager.active_effects.size() ahora = ", healing_manager.active_effects.size())

func _register_single_effect(slot: int, effect_data: Dictionary) -> void:
	if not healing_manager:
		print("      ❌ No healing_manager disponible")
		return
	
	print("      🔍 Creando efecto desde datos: ", effect_data)
	
	var effect = _create_effect_from_data(effect_data)
	if effect == null:
		print("      ❌ No se pudo crear el efecto: ", effect_data)
		return
	
	print("      ✅ Efecto creado: ", effect.effect_name)
	print("         Tipo: ", effect_data.type)
	print("         Trigger: ", effect_data.trigger)
	
	var trigger = _create_trigger_from_data(effect_data, effect)
	if trigger == null:
		print("      ❌ No se pudo crear el trigger para: ", effect_data)
		return
	
	print("      ✅ Trigger creado: ", trigger.trigger_name)
	
	var trigger_name = "weapon_" + str(slot) + "_" + effect_data.trigger
	healing_manager.register_trigger(trigger_name, trigger)
	print("      ✅ healing_manager.register_trigger() llamado con: ", trigger_name)
	
	if not slot_effects.has(slot):
		slot_effects[slot] = []
	slot_effects[slot].append(effect)
	
	if not slot_triggers.has(slot):
		slot_triggers[slot] = []
	slot_triggers[slot].append(trigger_name)
	
	if not has_meta("stored_triggers"):
		set_meta("stored_triggers", {})
	var stored_triggers = get_meta("stored_triggers")
	stored_triggers[trigger_name] = {
		"effect": effect,
		"effect_data": effect_data,
		"slot": slot
	}
	
	print("      ✅ Proceso de registro completado para: ", effect_data.type)

func _create_effect_from_data(data: Dictionary):
	if not healing_manager:
		return null
	
	match data.type:
		"lifesteal":
			return healing_manager.create_lifesteal(
				data.percentage,
				data.get("permanent", true),
				data.get("duration", 0.0),
				data.get("name", "Robo de Vida")
			)
		"stacking":
			return healing_manager.create_stacking_heal(
				data.initial,
				data.tick,
				data.interval,
				data.max_stacks,
				data.get("name", "Curación por Cargas")
			)
		"over_time":
			return healing_manager.create_over_time_heal(
				data.amount_per_sec,
				data.duration,
				data.get("name", "Regeneración")
			)
		"instant":
			return healing_manager.create_instant_heal(
				data.amount,
				data.get("name", "Curación Instantánea")
			)
		"percentage":
			return healing_manager.create_percentage_heal(
				data.percentage,
				data.get("is_instant", true),
				data.get("duration", 0.0),
				data.get("name", "Curación Porcentual")
			)
		_:
			print("      ❌ Tipo de efecto desconocido: ", data.type)
			return null

func _create_trigger_from_data(data: Dictionary, effect: HealingEffect):
	match data.trigger:
		"on_hit":
			return OnHitTrigger.new(effect)
		"on_kill":
			return OnKillTrigger.new(effect)
		"on_reload":
			return OnReloadTrigger.new(effect)
		"on_fire":
			return OnFireTrigger.new(effect)
		_:
			print("      ❌ Trigger desconocido: ", data.trigger)
			return null

# 🔥 MÉTODO MODIFICADO: clear_weapon_effects
# WeaponHealingIntegration.gd - Modificar clear_weapon_effects

func clear_weapon_effects(slot: int) -> void:
	"""Desactiva temporalmente los efectos del slot (para cambio de arma)"""
	if not healing_manager:
		return
	
	print("   🧹 Desactivando efectos del slot ", slot)
	
	# Eliminar triggers del HealingManager
	if slot_triggers.has(slot):
		for trigger_name in slot_triggers[slot]:
			healing_manager.remove_trigger(trigger_name)
			print("      🗑️ Trigger eliminado: ", trigger_name)
	
	# 🔥 NO eliminar slot_triggers, NO eliminar stored_triggers
	# Solo desactivar efectos en active_effects
	if slot_effects.has(slot):
		for effect in slot_effects[slot]:
			if is_instance_valid(effect):
				if effect in healing_manager.active_effects:
					healing_manager.active_effects.erase(effect)
					print("      🧹 Efecto eliminado de active_effects: ", effect.effect_name)
				
				# Solo desactivar, no marcar como terminado
				if effect.is_active:
					effect.is_active = false
					print("      ⏸️ Efecto desactivado temporalmente: ", effect.effect_name)
	
	print("   ✅ Efectos del slot ", slot, " desactivados temporalmente")
# 🔥 MÉTODO MODIFICADO: reactivate_weapon_effects
# WeaponHealingIntegration.gd - Modificar reactivate_weapon_effects

# WeaponHealingIntegration.gd - Modificar reactivate_weapon_effects

func reactivate_weapon_effects(slot: int) -> void:
	"""Reactivar efectos cuando se cambia a un arma en un slot"""
	if not healing_manager:
		return
	
	print("   ✨ Reactivando efectos del slot ", slot)
	
	# Verificar si hay efectos registrados para este slot
	if not slot_effects.has(slot):
		print("      ℹ️ No hay efectos registrados para el slot ", slot)
		print("   ✅ Efectos del slot ", slot, " reactivados (sin efectos)")
		return
	
	# Eliminar efectos existentes de active_effects para evitar duplicados
	var effects_to_remove = []
	for effect in healing_manager.active_effects:
		if slot_effects.has(slot) and effect in slot_effects[slot]:
			effects_to_remove.append(effect)
	
	for effect in effects_to_remove:
		healing_manager.active_effects.erase(effect)
		print("      🧹 Efecto eliminado de active_effects: ", effect.effect_name)
	
	# Reactivar efectos (marcar como activos)
	for effect in slot_effects[slot]:
		if is_instance_valid(effect) and not effect.is_active and not effect.is_finished:
			effect.is_active = true
			print("      ✅ Efecto reactivado: ", effect.effect_name)
	
	# Recrear triggers usando stored_triggers
	var stored_triggers = get_meta("stored_triggers", {})
	if slot_triggers.has(slot):
		for trigger_name in slot_triggers[slot]:
			if stored_triggers.has(trigger_name):
				var stored = stored_triggers[trigger_name]
				var trigger = _create_trigger_from_data(stored.effect_data, stored.effect)
				if trigger != null:
					healing_manager.register_trigger(trigger_name, trigger)
					print("      ✅ Trigger recreado: ", trigger_name)
	
	print("   ✅ Efectos del slot ", slot, " reactivados")

func clear_all_weapon_effects() -> void:
	if not healing_manager:
		return
	
	var slots = slot_triggers.keys() + slot_effects.keys()
	slots = slots.duplicate()
	
	for slot in slots:
		clear_weapon_effects(slot)
	
	print("🧹 Todos los efectos de armas eliminados")

func notify_weapon_fired() -> void:
	if healing_manager:
		healing_manager.on_weapon_fired()

func notify_enemy_hit(damage: int) -> void:
	if healing_manager:
		print("   📢 WeaponHealingIntegration.notify_enemy_hit() con daño: ", damage)
		healing_manager.on_enemy_hit(damage)

func notify_enemy_killed() -> void:
	if healing_manager:
		print("   💀 WeaponHealingIntegration.notify_enemy_killed() llamado")
		healing_manager.on_enemy_killed()

func notify_reload() -> void:
	if healing_manager:
		healing_manager.on_reload()

func debug_status() -> void:
	print("--- 🩸 WEAPON HEALING INTEGRATION ---")
	print("Healing Manager: ", "✅" if healing_manager else "❌")
	print("Slots con efectos: ", slot_effects.keys())
	for slot in slot_effects.keys():
		print("  Slot ", slot, ":")
		for effect in slot_effects[slot]:
			print("     - ", effect.effect_name, " (", effect.get_class(), ")")
	print("Slots con triggers: ", slot_triggers.keys())
	for slot in slot_triggers.keys():
		print("  Slot ", slot, ": ", slot_triggers[slot])

# WeaponHealingIntegration.gd - Agregar este método

func remove_weapon_effects_permanently(slot: int) -> void:
	"""Elimina permanentemente los efectos de un slot (cuando se vende el arma)"""
	if not healing_manager:
		return
	
	print("   🧹 ELIMINANDO PERMANENTEMENTE efectos del slot ", slot)
	
	# 1. Eliminar triggers del HealingManager
	if slot_triggers.has(slot):
		for trigger_name in slot_triggers[slot]:
			healing_manager.remove_trigger(trigger_name)
			print("      🗑️ Trigger eliminado permanentemente: ", trigger_name)
		slot_triggers.erase(slot)
	
	# 2. Eliminar stored_triggers
	if has_meta("stored_triggers"):
		var stored_triggers = get_meta("stored_triggers")
		var triggers_to_remove = []
		for trigger_name in stored_triggers.keys():
			if stored_triggers[trigger_name].get("slot") == slot:
				triggers_to_remove.append(trigger_name)
		for trigger_name in triggers_to_remove:
			stored_triggers.erase(trigger_name)
			print("      🗑️ Stored trigger eliminado: ", trigger_name)
	
	# 3. Eliminar efectos de active_effects y marcarlos como terminados
	if slot_effects.has(slot):
		for effect in slot_effects[slot]:
			if is_instance_valid(effect):
				if effect in healing_manager.active_effects:
					healing_manager.active_effects.erase(effect)
					print("      🧹 Efecto eliminado de active_effects: ", effect.effect_name)
				effect.is_active = false
				effect.is_finished = true
				print("      💀 Efecto marcado como terminado: ", effect.effect_name)
		slot_effects.erase(slot)
	
	print("   ✅ Efectos del slot ", slot, " eliminados permanentemente")
