extends Node
class_name DeathAnimationComponent

signal death_animation_finished()

var pending_hit_type: String = ""

func request_custom_death(hit_type: String) -> void:
	pending_hit_type = hit_type
	print("💀 [DeathAnimationComponent] Muerte por: ", hit_type)
	
	var parent = get_parent()
	if not parent:
		return
	
	var animation_comp = parent.animation_component
	if not animation_comp:
		return
	
	if animation_comp.is_in_hit_animation:
		animation_comp.is_in_hit_animation = false
		animation_comp.hit_animation_timer = 0.0
	
	var death_type = "die"
	
	match hit_type:
		"kick", "slide_kick", "air_kick", "air_kick_down":
			death_type = "die_kicked"
		"left_uppercut", "right_uppercut":
			death_type = "die_launched"
		"left_hook", "right_hook":
			death_type = "die_spinning"
		"left_backhand", "right_backhand":
			death_type = "die_knocked_back"
		"charged_attack":
			death_type = "die_exploded"
		_:
			death_type = "die"
	
	print("💀 [DeathAnimationComponent] Usando tipo de muerte: ", death_type)
	
	if animation_comp.has_method("play_death"):
		animation_comp.play_death(death_type)

func get_death_duration(hit_type: String = "") -> float:
	return 1.2  # Duración estándar para todas las animaciones de muerte
