class_name LifestealHealingEffect
extends HealingEffect

var lifesteal_percentage: float
var is_permanent: bool
var duration: float
var current_time: float = 0.0
var player_node_ref: Node

func _init(p_lifesteal_percentage: float, p_is_permanent: bool = true, p_duration: float = 0.0, p_name: String = "Robo de Vida"):
	lifesteal_percentage = clamp(p_lifesteal_percentage, 0.0, 1.0)
	is_permanent = p_is_permanent
	duration = p_duration
	effect_name = p_name
	effect_description = "Roba %.1f%% del daño como salud" % (lifesteal_percentage * 100)
	
	# 🔥 NO activar aquí - se activará en apply_effect
	print("   🔧 LifestealEffect creado: ", effect_name)
	print("      percentage: ", lifesteal_percentage)
	print("      permanent: ", is_permanent)

func apply_effect(player_node: Node) -> void:
	"""Aplica el efecto al jugador - se llama cuando se equipa el arma"""
	print("🔥 LifestealHealingEffect.apply_effect() llamado")
	print("   player_node recibido: ", player_node)
	print("   player_node.name: ", player_node.name if player_node else "null")
	
	# Guardar referencia al jugador
	player_node_ref = player_node
	is_active = true
	current_time = 0.0
	
	print("💀 Robo de vida ACTIVADO: ", lifesteal_percentage * 100, "%")
	print("   player_node_ref guardado: ", player_node_ref)
	print("   player_node_ref válido? ", is_instance_valid(player_node_ref))

func on_damage_dealt(damage: int) -> void:
	"""Llama esta función cuando el jugador haga daño"""
	print("🔥🔥🔥 Lifesteal.on_damage_dealt() llamado con daño: ", damage)
	print("   player_node_ref: ", player_node_ref)
	print("   player_node_ref válido? ", is_instance_valid(player_node_ref))
	print("   is_active: ", is_active, " is_finished: ", is_finished)
	
	if not is_active or is_finished:
		print("   ⚠️ Lifesteal no activo (is_active=", is_active, ", is_finished=", is_finished, ")")
		return
	
	if damage <= 0:
		print("   ⚠️ Daño inválido: ", damage)
		return
	
	var heal_amount = ceil(damage * lifesteal_percentage)
	if heal_amount < 1:
		heal_amount = 1
	
	print("   💀 Calculando lifesteal: ", damage, " * ", lifesteal_percentage, " = ", heal_amount)
	
	var healed = false
	
	# 🔥 INTENTAR USAR player_node_ref PRIMERO
	if player_node_ref and is_instance_valid(player_node_ref):
		print("   ✅ player_node_ref válido")
		print("      Métodos disponibles:")
		print("      - has_method('heal'): ", player_node_ref.has_method("heal"))
		print("      - has_method('take_healing'): ", player_node_ref.has_method("take_healing"))
		
		if player_node_ref.has_method("heal"):
			print("   🎯 Llamando a player_node_ref.heal(", heal_amount, ")")
			player_node_ref.heal(heal_amount)
			print("   ✅ Lifesteal aplicado via player.heal(): +", heal_amount, " salud")
			healed = true
		elif player_node_ref.has_method("take_healing"):
			print("   🎯 Llamando a player_node_ref.take_healing(", heal_amount, ")")
			player_node_ref.take_healing(heal_amount)
			print("   ✅ Lifesteal aplicado via player.take_healing(): +", heal_amount, " salud")
			healed = true
		else:
			print("   ⚠️ player_node_ref no tiene método heal o take_healing")
	else:
		print("   ❌ player_node_ref NO válido o es null")
	
	# 🔥 FALLBACK a PlayerState
	if not healed and PlayerState:
		print("   🔄 Usando PlayerState como fallback")
		var old_health = PlayerState.health
		PlayerState.heal(heal_amount)
		var new_health = PlayerState.health
		print("   ✅ Lifesteal aplicado via PlayerState: +", heal_amount, " salud (", old_health, " -> ", new_health, ")")

func update_effect(delta: float) -> void:
	if not is_active or is_finished:
		return
	
	if is_permanent:
		return
	
	current_time += delta
	if current_time >= duration:
		print("💀 Robo de vida temporal terminado")
		stop_effect()

func stop_effect() -> void:
	is_active = false
	is_finished = true
	print("   🛑 Efecto Lifesteal detenido: ", effect_name)

func get_debug_info() -> Dictionary:
	return {
		"name": effect_name,
		"type": "Lifesteal",
		"percentage": lifesteal_percentage,
		"permanent": is_permanent,
		"active": is_active,
		"finished": is_finished,
		"player_ref": player_node_ref != null,
		"player_ref_valid": is_instance_valid(player_node_ref) if player_node_ref else false
	}
