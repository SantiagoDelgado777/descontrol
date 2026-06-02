extends BaseEnemy
class_name StalkerEnemy

var is_camouflaged: bool = false
var camouflage_cooldown: float = 6.0
var last_camouflage_time: float = 0.0
var camouflage_duration: float = 4.0
var backstab_multiplier: float = 2.5

func _ready():
	enemy_type = "stalker"
	super._ready()

func setup_components():
	super.setup_components()
	if enemy_stats:
		camouflage_cooldown = enemy_stats.get_stat("camouflage_cooldown", 6.0)
		camouflage_duration = enemy_stats.get_stat("camouflage_duration", 4.0)
		backstab_multiplier = enemy_stats.get_stat("backstab_multiplier", 2.5)

func setup_behaviors():
	super.setup_behaviors()

func _physics_process(delta: float):
	if _is_dead:
		return
	
	var current_time = Time.get_unix_time_from_system()
	
	if not is_camouflaged and current_time - last_camouflage_time >= camouflage_cooldown:
		if movement_component and movement_component.get_velocity().length() < 0.5:
			activate_camouflage()
			last_camouflage_time = current_time
			return
	
	super._physics_process(delta)
	
	if current_behavior and current_behavior.get_state_name() == "chase":
		var player = target
		if not player or not is_instance_valid(player):
			change_behavior("patrol")
			return
		
		if movement_component:
			if is_camouflaged:
				movement_component.speed = enemy_stats.speed * 0.7
			else:
				movement_component.speed = enemy_stats.speed
		
		var distance = global_position.distance_to(player.global_position)
		
		if distance <= enemy_stats.attack_range and is_behind_target(player):
			perform_backstab(player)
		elif distance <= enemy_stats.attack_range:
			change_behavior("attack")
		
		if health_component.get_percentage() <= 0.2:
			change_behavior("flee")

func activate_camouflage():
	is_camouflaged = true
	last_camouflage_time = Time.get_unix_time_from_system()
	
	if animation_component and animation_component.animated_sprite:
		animation_component.animated_sprite.modulate = Color(0.3, 0.3, 0.3, 0.5)
	
	await get_tree().create_timer(camouflage_duration).timeout
	if not _is_dead:
		deactivate_camouflage()

func deactivate_camouflage():
	is_camouflaged = false
	if animation_component and animation_component.animated_sprite:
		animation_component.animated_sprite.modulate = Color.WHITE

func perform_backstab(target: Node3D):
	if not target:
		return
	
	var final_damage = int(enemy_stats.damage * backstab_multiplier)
	
	if target.has_method("take_damage"):
		target.take_damage(final_damage)
		if audio_component:
			audio_component.play_attack()
		spawn_backstab_effect()
	
	if is_camouflaged:
		deactivate_camouflage()

func is_behind_target(target: Node3D) -> bool:
	if not target:
		return false
	
	var to_target = (target.global_position - global_position).normalized()
	var target_forward = -target.global_transform.basis.z
	var angle = rad_to_deg(to_target.angle_to(target_forward))
	
	return abs(angle) < 45.0

func spawn_backstab_effect():
	var effect_text = Label3D.new()
	effect_text.text = "⚡ BACKSTAB! ⚡"
	effect_text.font_size = 32
	effect_text.modulate = Color(1, 0.5, 0)
	effect_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	effect_text.position = Vector3(0, 2, 0)
	
	add_child(effect_text)
	
	var tween = create_tween()
	tween.tween_property(effect_text, "position:y", effect_text.position.y + 1.0, 0.8)
	tween.tween_property(effect_text, "modulate:a", 0.0, 0.8)
	tween.tween_callback(effect_text.queue_free).set_delay(0.8)

func get_enemy_name() -> String:
	return "Acechador"

func get_enemy_type() -> String:
	return "stalker"
