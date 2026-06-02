extends Node
class_name AnimationComponent

var animated_sprite: AnimatedSprite3D
var enemy_type: String = "basic"
var current_direction: String = "s"
var current_state: String = "idle"
var facing_target: bool = true
var update_counter: int = 0
var is_civilian_mode: bool = false
var is_playing_death_animation: bool = false
enum FacingMode { MOVEMENT, TARGET, HYBRID }
var facing_mode: FacingMode = FacingMode.TARGET
var target_node: Node3D = null
var last_movement_direction: Vector3 = Vector3.ZERO
var combat_mode: bool = false
var current_hit_type: String = "hit"
enum EnemyArchetype { BEAST, SOLDIER, HYBRID }
var archetype: EnemyArchetype = EnemyArchetype.BEAST
var current_hit_animation_duration: float = 0.0
signal direction_changed(new_direction: String)

var hit_animation_timer: float = 0.0
var is_in_hit_animation: bool = false
var pending_state: String = "idle"

func _ready():
	var parent = get_parent()
	
	if not animated_sprite:
		animated_sprite = parent.get_node_or_null("AnimatedSprite3D")
		if not animated_sprite:
			animated_sprite = parent.find_child("AnimatedSprite3D", true, false)
	
	if not animated_sprite:
		print("❌ [NPC] No se encontró AnimatedSprite3D en ", parent.name)
	else:
		print("✅ [NPC] AnimatedSprite3D encontrado en ", parent.name)
	
	if parent.has_method("get_target"):
		target_node = parent.get_target()
	
	if parent and parent.has_signal("movement_direction_changed"):
		parent.movement_direction_changed.connect(_on_movement_direction_changed)

func process(delta: float) -> void:
	if is_playing_death_animation:
		# No hacer nada durante la animación de muerte
		return
	
	if is_in_hit_animation:
		hit_animation_timer -= delta
		if hit_animation_timer <= 0:
			is_in_hit_animation = false
			if pending_state != current_state:
				update_animation(pending_state)
			else:
				update_animation(current_state)

func update_animation(state: String) -> void:
	if is_playing_death_animation:
		return
	
	if is_in_hit_animation and current_hit_type in ["uppercut", "launch"]:
		pending_state = state
		return
	
	if is_in_hit_animation:
		pending_state = state
		return
	
	if not animated_sprite or not animated_sprite.sprite_frames:
		return
	
	current_state = state
	
	if not is_civilian_mode:
		_update_facing_direction()
	
	var anim_name = get_animation_name_smart(state, current_direction)
	
	if animated_sprite.sprite_frames.has_animation(anim_name):
		if animated_sprite.animation != anim_name:
			animated_sprite.play(anim_name)
		return
	
	_fallback_animation(state)

func get_animation_name_smart(state: String, direction: String) -> String:
	var animation_type = _get_animation_type_for_state(state)
	
	if is_civilian_mode:
		return "%s_%s_%s" % [enemy_type, animation_type, direction]
	
	if state in ["attack", "aim", "throw", "charge"]:
		return "%s_%s_%s" % [enemy_type, animation_type, "s"]
	
	if archetype == EnemyArchetype.SOLDIER and state == "flee":
		if _is_moving_away_from_target():
			var opposite_dir = _get_opposite_direction(direction)
			return "%s_%s_%s" % [enemy_type, animation_type, opposite_dir]
	
	if archetype == EnemyArchetype.BEAST and state in ["chase", "flee", "patrol"]:
		return "%s_%s_%s" % [enemy_type, animation_type, direction]
	
	return "%s_%s_%s" % [enemy_type, animation_type, direction]

func set_civilian_mode(enabled: bool) -> void:
	is_civilian_mode = enabled
	if enabled:
		facing_mode = FacingMode.MOVEMENT
		set_combat_mode(false)
		print("🚶 [AnimationComponent] Modo CIVIL activado")
	else:
		print("⚔️ [AnimationComponent] Modo CIVIL desactivado")

func _get_animation_type_for_state(state: String) -> String:
	var animation_map = {
		"idle": "idle", "patrol": "walk", "investigate": "walk",
		"chase": "run", "flee": "run", "attack": "attack",
		"aim": "aim", "throw": "throw", "charge": "charge",
		"heal": "heal", "command": "command", "dodge": "dodge",
		"stealth": "sneak", "berserk": "berserk",
		"placing_turret": "deploy", "hit": "hit", "dead": "die",
		"hit_light": "hit_light",
		"hit_heavy": "hit_heavy",
		"hit_launch": "hit_launch",
		"hit_kick": "hit_kick",
		"hit_stun": "hit_stun",
		"hit_knockback": "hit_knockback"
	}
	return animation_map.get(state, "idle")

func _is_moving_away_from_target() -> bool:
	if not target_node or not is_instance_valid(target_node):
		return false
	
	var parent = get_parent()
	if not parent:
		return false
	
	var to_target = target_node.global_position - parent.global_position
	var move_dir = last_movement_direction.normalized()
	
	if move_dir.length() < 0.1:
		return false
	
	return move_dir.dot(to_target.normalized()) < -0.3

func _get_opposite_direction(direction: String) -> String:
	var opposites = {
		"n": "s", "s": "n", "e": "w", "w": "e",
		"ne": "sw", "nw": "se", "se": "nw", "sw": "ne"
	}
	return opposites.get(direction, direction)

func _fallback_animation(state: String) -> void:
	if not animated_sprite or not animated_sprite.sprite_frames:
		return
	
	var animations = animated_sprite.sprite_frames.get_animation_names()
	var animation_type = _get_animation_type_for_state(state)
	
	var no_dir_anim = "%s_%s" % [enemy_type, animation_type]
	if no_dir_anim in animations:
		if animated_sprite.animation != no_dir_anim:
			animated_sprite.play(no_dir_anim)
		return
	
	var generic_anim = "%s_%s" % [enemy_type, state]
	if generic_anim in animations:
		if animated_sprite.animation != generic_anim:
			animated_sprite.play(generic_anim)
		return
	
	var idle_anim = "%s_idle" % enemy_type
	if idle_anim in animations:
		if animated_sprite.animation != idle_anim:
			animated_sprite.play(idle_anim)
		return
	
	if animations.size() > 0:
		if animated_sprite.animation != animations[0]:
			animated_sprite.play(animations[0])

func _update_facing_direction():
	match facing_mode:
		FacingMode.MOVEMENT:
			if last_movement_direction.length() > 0.1:
				var angle = atan2(last_movement_direction.x, last_movement_direction.z)
				var new_dir = calculate_direction_from_angle(angle)
				_set_direction(new_dir)
		
		FacingMode.TARGET:
			if target_node and is_instance_valid(target_node):
				_set_direction("s")
		
		FacingMode.HYBRID:
			if current_state in ["attack", "aim", "throw", "charge"]:
				if target_node and is_instance_valid(target_node):
					_set_direction("s")
			elif current_state in ["chase", "flee", "patrol"]:
				if last_movement_direction.length() > 0.1:
					var angle = atan2(last_movement_direction.x, last_movement_direction.z)
					var new_dir = calculate_direction_from_angle(angle)
					_set_direction(new_dir)
			else:
				if target_node and is_instance_valid(target_node) and combat_mode:
					_set_direction("s")

func _set_direction(new_direction: String):
	if new_direction != current_direction:
		current_direction = new_direction
		direction_changed.emit(current_direction)
		update_animation(current_state)

func calculate_direction_from_angle(angle_rad: float) -> String:
	var angle_deg = rad_to_deg(angle_rad)
	angle_deg = fmod(angle_deg + 360, 360)
	
	if is_civilian_mode:
		if angle_deg >= 315 or angle_deg < 45:
			return "s"
		elif angle_deg >= 45 and angle_deg < 135:
			return "e"
		elif angle_deg >= 135 and angle_deg < 225:
			return "w"
		else:
			return "s"
	
	if angle_deg >= 337.5 or angle_deg < 22.5:
		return "s"
	elif angle_deg >= 22.5 and angle_deg < 67.5:
		return "se"
	elif angle_deg >= 67.5 and angle_deg < 112.5:
		return "e"
	elif angle_deg >= 112.5 and angle_deg < 157.5:
		return "ne"
	elif angle_deg >= 157.5 and angle_deg < 202.5:
		return "n"
	elif angle_deg >= 202.5 and angle_deg < 247.5:
		return "nw"
	elif angle_deg >= 247.5 and angle_deg < 292.5:
		return "w"
	else:
		return "sw"

func update_direction_from_movement(movement_vector: Vector3) -> void:
	last_movement_direction = movement_vector
	
	if movement_vector.length() < 0.1:
		return
	
	if facing_mode == FacingMode.MOVEMENT:
		var angle = atan2(movement_vector.x, movement_vector.z)
		var new_direction = calculate_direction_from_angle(angle)
		_set_direction(new_direction)

func look_at_target(target_pos: Vector3) -> void:
	if not target_pos:
		return
	
	if facing_mode == FacingMode.TARGET or (facing_mode == FacingMode.HYBRID and current_state in ["attack", "aim", "throw", "charge"]):
		_set_direction("s")

func set_facing_mode(mode: int):
	facing_mode = mode

func set_combat_mode(enabled: bool):
	combat_mode = enabled
	if enabled:
		facing_mode = FacingMode.HYBRID
	else:
		facing_mode = FacingMode.MOVEMENT

func set_target(new_target: Node3D):
	target_node = new_target

func set_archetype(archetype_type: int):
	archetype = archetype_type

func play_hit_effect(hit_type: String = "hit", duration: float = 0.3) -> void:
	if is_playing_death_animation:
		return
	
	var actual_duration = duration
	
	if hit_type == "kick" or hit_type == "air_kick" or hit_type == "slide_kick":
		if animated_sprite and animated_sprite.sprite_frames:
			var hit_animation = _get_hit_animation_name(hit_type)
			var full_anim_name = "%s_%s" % [hit_animation, current_direction]
			if animated_sprite.sprite_frames.has_animation(full_anim_name):
				var frame_count = animated_sprite.sprite_frames.get_frame_count(full_anim_name)
				var anim_fps = animated_sprite.sprite_frames.get_animation_speed(full_anim_name)
				if anim_fps > 0:
					actual_duration = frame_count / float(anim_fps)
	
	current_hit_type = hit_type
	current_hit_animation_duration = actual_duration  # Guardar duración
	
	var hit_animation = _get_hit_animation_name(hit_type)
	
	if not animated_sprite or not animated_sprite.sprite_frames:
		return
	
	var full_anim_name = "%s_%s" % [hit_animation, current_direction]
	
	if not animated_sprite.sprite_frames.has_animation(full_anim_name):
		full_anim_name = hit_animation
		if not animated_sprite.sprite_frames.has_animation(full_anim_name):
			full_anim_name = "%s_hit_s" % enemy_type
			if not animated_sprite.sprite_frames.has_animation(full_anim_name):
				play_hit()
				return
	
	is_in_hit_animation = true
	hit_animation_timer = actual_duration
	pending_state = current_state
	
	animated_sprite.play(full_anim_name)
	print("💥 [AnimationComponent] Reproduciendo: ", full_anim_name, " por ", actual_duration, "s")

# Añadir función para obtener la duración actual
func get_current_hit_animation_duration() -> float:
	return current_hit_animation_duration

func _get_hit_animation_name(hit_type: String) -> String:
	match hit_type:
		"jab", "left_jab", "right_jab":
			return "%s_hit_light" % enemy_type
		"hook", "left_hook", "right_hook":
			return "%s_hit_heavy" % enemy_type
		"uppercut", "left_uppercut", "right_uppercut", "launch":
			return "%s_hit_launch" % enemy_type
		"kick", "slide_kick", "air_kick", "air_kick_down":
			return "%s_hit_kick" % enemy_type
		"stun", "stagger":
			return "%s_hit_stun" % enemy_type
		"knockback":
			return "%s_hit_knockback" % enemy_type
		_:
			return "%s_hit" % enemy_type

func play_hit() -> void:
	update_animation("hit")
	await get_tree().create_timer(0.3).timeout
	if not get_parent().is_dead():
		update_animation("idle")

func play_death(death_type: String = "die") -> void:
	if not animated_sprite or not animated_sprite.sprite_frames:
		return
	
	is_playing_death_animation = true
	is_in_hit_animation = false
	hit_animation_timer = 0.0
	
	if animated_sprite and not animated_sprite.visible:
		animated_sprite.visible = true
	
	var death_anim = "%s_%s_%s" % [enemy_type, death_type, current_direction]
	
	print("💀 [AnimationComponent] Buscando animación de muerte: ", death_anim)
	
	if animated_sprite.sprite_frames.has_animation(death_anim):
		animated_sprite.play(death_anim)
		print("💀 [AnimationComponent] ✅ Reproduciendo: ", death_anim)
		print("💀 [AnimationComponent] Frames totales: ", animated_sprite.sprite_frames.get_frame_count(death_anim))
		return
	
	var fallback_anim = "%s_die_%s" % [enemy_type, current_direction]
	if animated_sprite.sprite_frames.has_animation(fallback_anim):
		print("⚠️ [AnimationComponent] Usando fallback: ", fallback_anim)
		animated_sprite.play(fallback_anim)
		return
	
	var generic_anim = "%s_die_s" % enemy_type
	if animated_sprite.sprite_frames.has_animation(generic_anim):
		print("⚠️ [AnimationComponent] Usando genérico: ", generic_anim)
		animated_sprite.play(generic_anim)
	else:
		update_animation("dead")

func _on_movement_direction_changed(direction: Vector3) -> void:
	update_direction_from_movement(direction)

func get_current_facing_info() -> Dictionary:
	return {
		"mode": facing_mode,
		"direction": current_direction,
		"state": current_state,
		"combat_mode": combat_mode,
		"archetype": archetype,
		"has_target": target_node != null and is_instance_valid(target_node)
	}

func play_custom_animation(anim_name: String, duration: float) -> bool:
	if not animated_sprite or not animated_sprite.sprite_frames:
		return false
	
	var full_anim = "%s_%s_%s" % [enemy_type, anim_name, current_direction]
	
	print("💀 [AnimationComponent] Buscando animación: ", full_anim)
	
	if animated_sprite.sprite_frames.has_animation(full_anim):
		is_in_hit_animation = false
		hit_animation_timer = 0.0
		animated_sprite.play(full_anim)
		print("💀 [AnimationComponent] Reproduciendo: ", full_anim)
		return true
	
	var fallback_anim = "%s_%s_s" % [enemy_type, anim_name]
	if animated_sprite.sprite_frames.has_animation(fallback_anim):
		print("⚠️ [AnimationComponent] Usando fallback: ", fallback_anim)
		animated_sprite.play(fallback_anim)
		return true
	
	print("❌ [AnimationComponent] No se encontró animación")
	return false
