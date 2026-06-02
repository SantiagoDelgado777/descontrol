extends EnemyBehavior
class_name KnockedBehavior

var knockback_timer: float = 0.0
var knockback_duration: float = 0.8
var hit_animation_duration: float = 0.0
var was_in_launch: bool = false

func enter() -> void:
	knockback_timer = 0.0
	knockback_duration = 0.8
	hit_animation_duration = 0.0
	was_in_launch = false
	
	if enemy and enemy.has_method("get_combat_effect_component"):
		var effect_comp = enemy.get_combat_effect_component()
		if effect_comp and effect_comp.is_launched:
			was_in_launch = true
			knockback_duration = 2.0
	
	if enemy and enemy.animation_component:
		hit_animation_duration = enemy.animation_component.get_current_hit_animation_duration()
		if hit_animation_duration > 0:
			knockback_duration = max(knockback_duration, hit_animation_duration + 0.1)
	
	if enemy and enemy.has_method("get_combat_effect_component"):
		var effects = enemy.get_combat_effect_component()
		if effects:
			var max_duration = 0.0
			for effect_type in effects.active_effects:
				var dur = effects.active_effects[effect_type]
				if dur > max_duration:
					max_duration = dur
			if max_duration > 0:
				knockback_duration = max(knockback_duration, max_duration)
	
	print("💫 [KNOCKED] Enemigo entró en estado de knockback por ", knockback_duration, "s")

func update(delta: float) -> void:
	if not enemy or enemy.is_dead():
		return
	
	if was_in_launch:
		var still_in_launch = false
		if enemy.has_method("get_combat_effect_component"):
			var effect_comp = enemy.get_combat_effect_component()
			if effect_comp:
				still_in_launch = effect_comp.is_launched
		
		if not still_in_launch:
			_recover_from_knockback()
			return
		
		if enemy.is_on_floor():
			if enemy.has_method("get_combat_effect_component"):
				var effect_comp = enemy.get_combat_effect_component()
				if effect_comp and effect_comp.is_launched:
					effect_comp.is_launched = false
					effect_comp._restore_enemy_gravity()
					effect_comp.effect_ended.emit(effect_comp.EffectType.LAUNCH)
			_recover_from_knockback()
			return
		
		knockback_timer += delta
		
		if knockback_timer >= knockback_duration:
			_recover_from_knockback()
		return
	
	knockback_timer += delta
	
	if enemy.animation_component and enemy.animation_component.is_in_hit_animation:
		return
	
	var knockback_active = false
	if enemy and enemy.has_method("get_knockback_component"):
		var kb_comp = enemy.get_knockback_component()
		if kb_comp:
			knockback_active = kb_comp.is_in_knockback
	
	if not knockback_active or knockback_timer >= knockback_duration:
		_recover_from_knockback()

func _recover_from_knockback() -> void:
	if not enemy or enemy.is_dead():
		return
	
	if enemy.has_method("get_knockback_component"):
		var kb_comp = enemy.get_knockback_component()
		if kb_comp:
			kb_comp.end_knockback()
	
	if enemy.has_method("get_combat_effect_component"):
		var effect_comp = enemy.get_combat_effect_component()
		if effect_comp and effect_comp.is_launched:
			effect_comp.is_launched = false
			effect_comp._restore_enemy_gravity()
	
	if enemy.vision_component and enemy.vision_component.can_see_target():
		enemy.change_behavior("chase")
	else:
		enemy.change_behavior("idle")
	
	print("✅ [KNOCKED] Enemigo recuperado después de ", knockback_timer, "s")

func get_state_name() -> String:
	return "knocked"
