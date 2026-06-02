extends Node
class_name CombatEffects

enum EffectType {
	STUN,
	LAUNCH,
	KNOCKBACK,
	STAGGER,
	FLOATING,
	GROUND_SLAM,
	WALL_SPLAT,
	DISORIENT,
	WEAK,
	CRIPPLED
}

var combo_effects = {
	"left_jab": {
		"effect": EffectType.STAGGER,
		"duration": 0.8,
		"force": 2.0,
		"stun_chance": 0.1,
		"combo_requirement": 0
	},
	"right_jab": {
		"effect": EffectType.STAGGER,
		"duration": 0.8,
		"force": 5.0,
		"stun_chance": 0.1,
		"combo_requirement": 0
	},
	"left_hook": {
		"effect": EffectType.STUN,
		"duration": 1.0,
		"force": 8.0,
		"stun_chance": 0.3,
		"combo_requirement": 2
	},
	"right_hook": {
		"effect": EffectType.STUN,
		"duration": 1.0,
		"force": 8.0,
		"stun_chance": 0.3,
		"combo_requirement": 2
	},
	"left_uppercut": {
		"effect": EffectType.LAUNCH,
		"duration": 0.5,
		"force": 8.0,
		"launch_height": 1.0,
		"combo_requirement": 3
	},
	"right_uppercut": {
		"effect": EffectType.LAUNCH,
		"duration": 2.0,
		"force": 15.0,
		"launch_height": 5.0,
		"combo_requirement": 3
	},
	"left_backhand": {
		"effect": EffectType.KNOCKBACK,
		"duration": 1.2,
		"force": 15.0,
		"combo_requirement": 1
	},
	"right_backhand": {
		"effect": EffectType.KNOCKBACK,
		"duration": 1.2,
		"force": 15.0,
		"combo_requirement": 1
	},
	"charged_attack": {
		"effect": EffectType.LAUNCH,
		"duration": 2.0,
		"force": 25.0,
		"launch_height": 8.0,
		"stun_chance": 0.8,
		"combo_requirement": 0
	},
	"kick": {
		"effect": EffectType.KNOCKBACK,
		"duration": 1.2,
		"force": 2.0,
		"stun_duration": 1.2,
		"stun_chance": 0.5
	},
	"slide_kick": {
		"effect": EffectType.GROUND_SLAM,
		"duration": 1.8,
		"force": 20.0,
		"stun_duration": 1.8,
		"stun_chance": 0.7,
		"wall_damage": 15
	},
	"air_kick": {
		"effect": EffectType.FLOATING,
		"duration": 1.5,
		"force": 15.0,
		"float_duration": 1.8,
		"stun_chance": 0.5
	},
	"air_kick_down": {
		"effect": EffectType.GROUND_SLAM,
		"duration": 1.5,
		"force": 18.0,
		"stun_duration": 1.5,
		"stun_chance": 0.6,
		"slam_damage": 10
	}
}

var combo_special_effects = {
	"rapid_combo": {
		"trigger_count": 3,
		"effect": EffectType.STUN,
		"duration": 1.0,
		"message": "🔥 ¡COMBO RÁPIDO! Enemigo aturdido"
	},
	"heavy_combo": {
		"trigger_count": 4,
		"effect": EffectType.LAUNCH,
		"duration": 1.5,
		"message": "💥 ¡COMBO PESADO! Enemigo por los aires"
	},
	"devastating_combo": {
		"trigger_count": 5,
		"effect": EffectType.GROUND_SLAM,
		"duration": 2.0,
		"message": "⚡ ¡COMBO DEVASTADOR! Impacto crítico"
	}
}

var parent_combat_system: CombatSystem

func initialize(combat_system: CombatSystem) -> void:
	parent_combat_system = combat_system
	print("✅ CombatEffects inicializado")

func _get_hit_animation_type_from_attack(attack_type: String) -> String:
	match attack_type:
		"left_jab", "right_jab":
			return "jab"
		"left_hook", "right_hook":
			return "hook"
		"left_uppercut", "right_uppercut", "charged_attack":
			return "uppercut"
		"kick":
			return "kick"
		"slide_kick":
			return "slide_kick"
		"air_kick", "air_kick_down":
			return "air_kick"
		_:
			return "hit"

func apply_attack_effect(enemy: Node, attack_type: String, combo_count: int = 0, is_critical: bool = false, damage: int = 0) -> void:
	if not enemy:
		return
	
	var hit_anim_type = _get_hit_animation_type_from_attack(attack_type)
	if enemy.has_method("play_hit_animation"):
		var anim_duration = 0.3
		if "uppercut" in attack_type:
			anim_duration = 1.5
		elif "kick" in attack_type:
			anim_duration = 1.125
		enemy.play_hit_animation(hit_anim_type, anim_duration)
		print("🎬 [CombatEffects] play_hit_animation: ", hit_anim_type)
	
	if damage > 0:
		show_damage_number(enemy, damage, is_critical, attack_type)
	
	var effect_config = combo_effects.get(attack_type)
	if not effect_config:
		effect_config = {
			"effect": EffectType.STAGGER,
			"duration": 0.8,
			"force": 5.0
		}
	
	if effect_config.get("combo_requirement", 0) > combo_count:
		print("   ⚠️ Combo insuficiente para ", attack_type, " (necesita ", effect_config.combo_requirement, ")")
		effect_config = combo_effects.get("left_jab")
	
	var stun_chance = effect_config.get("stun_chance", 0.0)
	var should_stun = stun_chance > 0 and (randf() < stun_chance or is_critical)
	
	var effect_type = effect_config.effect
	var duration = effect_config.duration
	var force = effect_config.get("force", 10.0)
	
	if is_critical:
		effect_type = _upgrade_effect(effect_type)
		duration *= 1.5
		force *= 1.5
		show_critical_effect(enemy)
		print("   💫 ¡EFECTO MEJORADO POR CRÍTICO!")
	
	var effect_params = {
		"duration": duration,
		"force": force,
		"source": parent_combat_system.player_node,
		"attack_type": attack_type
	}
	
	match effect_type:
		EffectType.STUN:
			effect_params["stun_duration"] = effect_config.get("stun_duration", duration)
			print("   ⚡ APLICANDO STUN: ", duration, "s")
		EffectType.LAUNCH:
			effect_params["launch_height"] = effect_config.get("launch_height", 5.0)
			effect_params["fall_damage"] = true
			print("   🚀 APLICANDO LAUNCH: Altura ", effect_params.launch_height)
		EffectType.GROUND_SLAM:
			effect_params["slam_damage"] = effect_config.get("slam_damage", 5)
			effect_params["wall_damage"] = effect_config.get("wall_damage", 10)
			print("   💥 APLICANDO GROUND SLAM! Daño adicional: ", effect_params.slam_damage)
		EffectType.FLOATING:
			effect_params["float_duration"] = effect_config.get("float_duration", duration)
			print("   🎈 APLICANDO FLOATING: ", effect_params.float_duration, "s")
		EffectType.KNOCKBACK:
			effect_params["knockback_multiplier"] = 1.5 if "slide" in attack_type else 1.0
			print("   👟 APLICANDO KNOCKBACK: Fuerza ", force)
	
	if enemy.has_method("get_combat_effect_component"):
		var effect_component = enemy.get_combat_effect_component()
		if effect_component:
			effect_component.apply_effect(effect_type, effect_params)
		else:
			print("   ⚠️ Enemy tiene método get_combat_effect_component pero devolvió null")
	else:
		print("   ⚠️ Enemy NO tiene método get_combat_effect_component")
	
	if should_stun and effect_type != EffectType.STUN:
		var stun_params = {
			"duration": effect_config.get("stun_duration", 0.5),
			"force": force * 0.5
		}
		if enemy.has_method("get_combat_effect_component"):
			var effect_component = enemy.get_combat_effect_component()
			if effect_component:
				effect_component.apply_effect(EffectType.STUN, stun_params)
		print("   ✨ ¡EFECTO ADICIONAL: STUN por ", stun_params.duration, "s!")
	
	_show_effect_feedback(enemy, effect_type, is_critical)

func check_combo_special_effect(enemy: Node, combo_count: int) -> bool:
	if combo_count < 3:
		return false
	
	var effect_applied = false
	
	for effect_name in combo_special_effects:
		var special = combo_special_effects[effect_name]
		if combo_count >= special.trigger_count:
			var special_params = {
				"duration": special.duration,
				"source": parent_combat_system.player_node,
				"combo_count": combo_count
			}
			
			if enemy.has_method("get_combat_effect_component"):
				var effect_component = enemy.get_combat_effect_component()
				if effect_component:
					effect_component.apply_effect(special.effect, special_params)
			
			if parent_combat_system and parent_combat_system.has_method("show_combo_message"):
				parent_combat_system.show_combo_message(special.message)
			
			_show_combo_feedback(enemy, special.message)
			print("🎉 ", special.message)
			effect_applied = true
			break
	
	return effect_applied

func show_damage_number(enemy: Node, damage: int, is_critical: bool = false, attack_type: String = "") -> void:
	if not enemy or not enemy.is_inside_tree():
		return
	
	var label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 1.8, 0)
	label.pixel_size = 0.005
	label.no_depth_test = true
	
	if is_critical:
		label.text = "💥 " + str(damage) + " !"
		label.modulate = Color(1, 0.2, 0.2)
		label.font_size = 36
	else:
		match attack_type:
			"left_jab", "right_jab":
				label.text = str(damage)
				label.modulate = Color(0.8, 0.8, 0.8)
				label.font_size = 20
			"left_hook", "right_hook":
				label.text = str(damage)
				label.modulate = Color(1, 0.8, 0)
				label.font_size = 24
			"left_uppercut", "right_uppercut":
				label.text = str(damage)
				label.modulate = Color(1, 0.5, 0)
				label.font_size = 28
			"kick", "slide_kick", "air_kick":
				label.text = str(damage)
				label.modulate = Color(0.5, 0.8, 1)
				label.font_size = 24
			_:
				label.text = str(damage)
				label.modulate = Color(1, 1, 1)
				label.font_size = 24
	
	enemy.add_child(label)
	
	var tween = enemy.create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", 4.5, 2.0)
	tween.parallel().tween_property(label, "position:x", randf_range(-0.8, 0.8), 1.5)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.2)
	tween.tween_callback(label.queue_free)

func show_heal_number(enemy: Node, amount: int) -> void:
	if not enemy or not enemy.is_inside_tree():
		return
	
	var label = Label3D.new()
	label.text = "+" + str(amount)
	label.modulate = Color(0.3, 1, 0.3)
	label.font_size = 20
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 2.0, 0)
	label.pixel_size = 0.005
	label.no_depth_test = true
	
	enemy.add_child(label)
	
	var tween = enemy.create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", 3.5, 1.5)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(label.queue_free)

func show_critical_effect(enemy: Node) -> void:
	if not enemy or not enemy.is_inside_tree():
		return
	
	var ring = Label3D.new()
	ring.text = "✨ CRÍTICO ✨"
	ring.modulate = Color(1, 0.8, 0)
	ring.font_size = 28
	ring.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ring.position = Vector3(0, 2.5, 0)
	ring.pixel_size = 0.005
	ring.no_depth_test = true
	
	enemy.add_child(ring)
	
	var tween = enemy.create_tween()
	tween.parallel().tween_property(ring, "position:y", 4.0, 1.5)
	tween.parallel().tween_property(ring, "modulate:a", 0.0, 1.0)
	tween.tween_callback(ring.queue_free)

func _upgrade_effect(effect: EffectType) -> EffectType:
	var upgrade_map = {
		EffectType.STAGGER: EffectType.STUN,
		EffectType.STUN: EffectType.KNOCKBACK,
		EffectType.KNOCKBACK: EffectType.LAUNCH,
		EffectType.LAUNCH: EffectType.GROUND_SLAM
	}
	return upgrade_map.get(effect, effect)

func _show_effect_feedback(enemy: Node, effect: EffectType, is_critical: bool) -> void:
	if not enemy or not enemy.is_inside_tree():
		return
	
	var label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 2.2, 0)
	label.pixel_size = 0.005
	label.no_depth_test = true
	
	label.text = _get_effect_text(effect, is_critical)
	label.modulate = _get_effect_color(effect)
	label.font_size = 24
	
	enemy.add_child(label)
	
	var tween = enemy.create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", 4.0, 2.0)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.2)
	tween.tween_callback(label.queue_free)

func _show_combo_feedback(enemy: Node, message: String) -> void:
	if not enemy or not enemy.is_inside_tree():
		return
	
	var label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 2.5, 0)
	label.pixel_size = 0.005
	label.no_depth_test = true
	
	label.text = message
	label.modulate = Color(1, 0.5, 1)
	label.font_size = 26
	
	enemy.add_child(label)
	
	var tween = enemy.create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", 4.5, 2.0)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.2)
	tween.tween_callback(label.queue_free)

func _get_effect_text(effect: EffectType, is_critical: bool) -> String:
	var base_text = ""
	match effect:
		EffectType.STUN: base_text = "⚡ ¡ATURDIDO!"
		EffectType.LAUNCH: base_text = "🚀 ¡POR LOS AIRES!"
		EffectType.KNOCKBACK: base_text = "💨 ¡RETROCESO!"
		EffectType.STAGGER: base_text = "😵 ¡TAMBALEO!"
		EffectType.FLOATING: base_text = "🎈 FLOTANDO!"
		EffectType.GROUND_SLAM: base_text = "💥 ¡IMPACTO!"
		EffectType.WALL_SPLAT: base_text = "🧱 ¡CONTRA PARED!"
		EffectType.DISORIENT: base_text = "🌀 ¡DESORIENTADO!"
		EffectType.WEAK: base_text = "💔 ¡DEBILITADO!"
		EffectType.CRIPPLED: base_text = "🦯 ¡LISIADO!"
		_: base_text = "💢 ¡GOLPE!"
	
	if is_critical:
		return "✨ " + base_text + " ✨"
	return base_text

func _get_effect_color(effect: EffectType) -> Color:
	match effect:
		EffectType.STUN: return Color(1, 0.8, 0)
		EffectType.LAUNCH: return Color(0.5, 0, 1)
		EffectType.KNOCKBACK: return Color(1, 0.5, 0)
		EffectType.STAGGER: return Color(1, 0.3, 0.3)
		EffectType.FLOATING: return Color(0.3, 0.8, 1)
		EffectType.GROUND_SLAM: return Color(1, 0.2, 0.2)
		EffectType.WALL_SPLAT: return Color(0.8, 0.4, 0)
		EffectType.DISORIENT: return Color(0.5, 0.8, 0.5)
		EffectType.WEAK: return Color(0.8, 0.3, 0.8)
		EffectType.CRIPPLED: return Color(0.6, 0.6, 0.6)
		_: return Color(1, 1, 1)
