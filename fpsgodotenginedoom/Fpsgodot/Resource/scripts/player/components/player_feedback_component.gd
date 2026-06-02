# player_feedback_component.gd
extends Node
class_name PlayerFeedbackComponent

signal camera_shake_started(intensity)
signal camera_shake_ended
signal damage_flash_performed
signal headbob_triggered(type)

@export_category("Camera Shake")
@export var shake_decay: float = 2.0
@export var shake_max_offset: float = 0.5
@export var shake_rotation_intensity: float = 0.1

@export_category("Damage Feedback")
@export var damage_flash_color: Color = Color(1, 0.2, 0.2, 0.5)
@export var damage_flash_duration: float = 0.2
@export var low_health_threshold: float = 0.25
@export var low_health_pulse_speed: float = 2.0

@export_category("Head Bob - Caminar")
@export var enable_walk_headbob: bool = true
@export var walk_headbob_intensity: float = 0.05
@export var walk_headbob_speed: float = 10.0
@export var run_headbob_intensity: float = 0.08
@export var run_headbob_speed: float = 14.0
@export var crouch_headbob_intensity: float = 0.03
@export var crouch_headbob_speed: float = 8.0

@export_category("Head Bob - Disparo")
@export var enable_fire_headbob: bool = true
@export var fire_headbob_intensity: float = 0.1
@export var fire_headbob_duration: float = 0.15
@export var fire_kickback: Vector3 = Vector3(-0.2, 0.1, -0.3)

@export_category("Head Bob - Patadas")
@export var enable_kick_headbob: bool = true
@export var kick_headbob_intensity: float = 0.25
@export var kick_headbob_duration: float = 0.3
@export var kick_kickback: Vector3 = Vector3(-0.4, 0.5, -0.8)

@export_category("Head Bob - Dash")
@export var enable_dash_headbob: bool = true
@export var dash_headbob_intensity: float = 0.15
@export var dash_headbob_duration: float = 0.2

@export_category("Efectos Visuales")
@export var blood_screen_scene: PackedScene
@export var hit_marker_scene: PackedScene
@export var damage_number_scene: PackedScene
@export var pickup_effect_scene: PackedScene

@export_category("Decals")
@export var decal_scene: PackedScene
@export var max_decals: int = 15
@export var decal_lifetime: float = 25.0
@export var decal_enabled: bool = true

var player: CharacterBody3D
var camera: Camera3D
var head: Node3D
var blood_screen: Control
var hit_marker: Control
var camera_original_position: Vector3
var head_original_position: Vector3

var camera_shake_trauma: float = 0.0
var is_shaking: bool = false

var is_fire_headbob_running: bool = false
var is_kick_headbob_running: bool = false
var is_dash_headbob_running: bool = false
var fire_headbob_timer: float = 0.0
var kick_headbob_timer: float = 0.0
var dash_headbob_timer: float = 0.0

var walk_headbob_time: float = 0.0
var is_moving: bool = false
var is_sprinting: bool = false
var is_crouching: bool = false
var was_on_floor: bool = true

var spawned_decals: Array = []
var low_health_pulse_timer: float = 0.0

func setup(player_node: CharacterBody3D, camera_node: Camera3D, head_node: Node3D):
	player = player_node
	camera = camera_node
	head = head_node
	
	if camera:
		camera_original_position = camera.position
	
	if head:
		head_original_position = head.position
	
	initialize_ui_elements()
	print("✅ PlayerFeedbackComponent inicializado")

func initialize_ui_elements():
	var ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	ui_layer.name = "FeedbackUI"
	player.add_child(ui_layer)
	
	if blood_screen_scene:
		blood_screen = blood_screen_scene.instantiate()
		ui_layer.add_child(blood_screen)
		blood_screen.hide()
	
	if hit_marker_scene:
		hit_marker = hit_marker_scene.instantiate()
		ui_layer.add_child(hit_marker)
		hit_marker.hide()

func process_feedback(delta: float):
	process_camera_shake(delta)
	process_headbob(delta)
	process_visual_effects(delta)

# ========== CAMERA SHAKE ==========

func add_camera_shake(trauma: float):
	if not camera:
		return
	
	camera_shake_trauma = min(camera_shake_trauma + trauma, 1.0)
	
	if not is_shaking:
		is_shaking = true
		camera_shake_started.emit(trauma)

func process_camera_shake(delta: float):
	if not camera:
		return
	
	if camera_original_position == Vector3.ZERO:
		camera_original_position = camera.position
	
	if camera_shake_trauma > 0:
		var shake = camera_shake_trauma * camera_shake_trauma
		var offset = Vector3(
			randf_range(-shake, shake) * shake_max_offset,
			randf_range(-shake, shake) * shake_max_offset,
			randf_range(-shake, shake) * shake_max_offset * 0.5
		)
		
		var rotation_offset = Vector3(
			randf_range(-shake, shake) * shake_rotation_intensity,
			randf_range(-shake, shake) * shake_rotation_intensity,
			randf_range(-shake, shake) * shake_rotation_intensity * 0.3
		)
		
		camera.position = camera_original_position + offset
		camera.rotation = rotation_offset
		
		camera_shake_trauma = max(camera_shake_trauma - shake_decay * delta, 0.0)
	else:
		if is_shaking:
			camera.position = camera_original_position
			camera.rotation = Vector3.ZERO
			is_shaking = false
			camera_shake_ended.emit()

# ========== HEAD BOBBING ==========

func update_movement_state(moving: bool, sprinting: bool, crouching: bool, on_floor: bool):
	is_moving = moving
	is_sprinting = sprinting
	is_crouching = crouching
	
	if on_floor and not was_on_floor:
		trigger_landing_headbob()
	
	was_on_floor = on_floor

func process_headbob(delta: float):
	if not head:
		return
	
	process_fire_headbob(delta)
	process_kick_headbob(delta)
	process_dash_headbob(delta)
	
	if enable_walk_headbob and is_moving and player.is_on_floor() and not is_any_headbob_running():
		process_walk_headbob(delta)
	else:
		if not is_any_headbob_running():
			walk_headbob_time = 0.0
			head.position = head.position.lerp(head_original_position, delta * 5.0)

func process_walk_headbob(delta: float):
	var intensity = walk_headbob_intensity
	var speed = walk_headbob_speed
	
	if is_sprinting:
		intensity = run_headbob_intensity
		speed = run_headbob_speed
	elif is_crouching:
		intensity = crouch_headbob_intensity
		speed = crouch_headbob_speed
	
	walk_headbob_time += delta * speed
	
	var bob_offset = Vector3(
		sin(walk_headbob_time * 2.0) * intensity * 0.3,
		sin(walk_headbob_time * 2.0) * intensity,
		0
	)
	
	head.position = head_original_position + bob_offset

func trigger_fire_headbob(weapon_type: int = -1):
	if not enable_fire_headbob or is_fire_headbob_running:
		return
	
	is_fire_headbob_running = true
	fire_headbob_timer = 0.0
	headbob_triggered.emit("fire")
	
	var kickback = fire_kickback
	var intensity = fire_headbob_intensity
	
	match weapon_type:
		3: kickback = Vector3(-0.15, 0.05, -0.2)
		4: kickback = Vector3(-0.3, 0.15, -0.4)
		5: kickback = Vector3(-0.1, 0.05, -0.15)
		7: kickback = Vector3(-0.1, 0.03, -0.1)
		8: kickback = Vector3(-0.2, 0.1, -0.25)
	
	var target_pos = head_original_position + kickback * intensity
	
	var tween = player.create_tween()
	tween.set_parallel(true)
	tween.tween_property(head, "position", target_pos, fire_headbob_duration * 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(head, "position", head_original_position, fire_headbob_duration * 0.7).set_delay(fire_headbob_duration * 0.3).set_ease(Tween.EASE_IN_OUT)

func process_fire_headbob(delta: float):
	if not is_fire_headbob_running:
		return
	
	fire_headbob_timer += delta
	
	if fire_headbob_timer >= fire_headbob_duration:
		is_fire_headbob_running = false
		fire_headbob_timer = 0.0

func trigger_kick_headbob(kick_type: String = "normal"):
	if not enable_kick_headbob or is_kick_headbob_running:
		return
	
	is_kick_headbob_running = true
	kick_headbob_timer = 0.0
	headbob_triggered.emit("kick")
	
	var kickback = kick_kickback
	var intensity = kick_headbob_intensity
	
	match kick_type:
		"slide":
			kickback = Vector3(-0.6, 0.7, -1.2)
			intensity = 0.35
		"air":
			kickback = Vector3(-0.5, 0.8, -1.0)
			intensity = 0.3
	
	var target_pos = head_original_position + kickback * intensity
	
	var tween = player.create_tween()
	tween.set_parallel(true)
	tween.tween_property(head, "position", target_pos, kick_headbob_duration * 0.2).set_ease(Tween.EASE_OUT)
	tween.tween_property(head, "position", head_original_position, kick_headbob_duration * 0.8).set_delay(kick_headbob_duration * 0.2).set_ease(Tween.EASE_IN_OUT)

func process_kick_headbob(delta: float):
	if not is_kick_headbob_running:
		return
	
	kick_headbob_timer += delta
	
	if kick_headbob_timer >= kick_headbob_duration:
		is_kick_headbob_running = false
		kick_headbob_timer = 0.0

func trigger_dash_headbob():
	if not enable_dash_headbob or is_dash_headbob_running:
		return
	
	is_dash_headbob_running = true
	dash_headbob_timer = 0.0
	headbob_triggered.emit("dash")
	
	var target_pos = head_original_position + Vector3(0, -dash_headbob_intensity * 0.5, dash_headbob_intensity)
	
	var tween = player.create_tween()
	tween.set_parallel(true)
	tween.tween_property(head, "position", target_pos, dash_headbob_duration * 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(head, "position", head_original_position, dash_headbob_duration * 0.7).set_delay(dash_headbob_duration * 0.3).set_ease(Tween.EASE_IN_OUT)

func process_dash_headbob(delta: float):
	if not is_dash_headbob_running:
		return
	
	dash_headbob_timer += delta
	
	if dash_headbob_timer >= dash_headbob_duration:
		is_dash_headbob_running = false
		dash_headbob_timer = 0.0

func trigger_landing_headbob():
	var tween = player.create_tween()
	tween.tween_property(head, "position:y", head_original_position.y - 0.1, 0.05).set_ease(Tween.EASE_OUT)
	tween.tween_property(head, "position:y", head_original_position.y, 0.1).set_ease(Tween.EASE_IN_OUT)

func is_any_headbob_running() -> bool:
	return is_fire_headbob_running or is_kick_headbob_running or is_dash_headbob_running

func reset_headbob():
	is_fire_headbob_running = false
	is_kick_headbob_running = false
	is_dash_headbob_running = false
	fire_headbob_timer = 0.0
	kick_headbob_timer = 0.0
	dash_headbob_timer = 0.0
	
	if head:
		var tween = player.create_tween()
		tween.tween_property(head, "position", head_original_position, 0.2)

# ========== DAMAGE FEEDBACK ==========

func play_damage_feedback(damage: int, is_critical: bool = false):
	damage_flash_performed.emit()
	
	if blood_screen:
		show_damage_flash()
	
	if damage_number_scene and camera:
		show_damage_number(damage, is_critical)
	
	if hit_marker:
		show_hit_marker()

func show_damage_flash():
	if not blood_screen:
		return
	
	blood_screen.show()
	blood_screen.modulate = damage_flash_color
	
	var tween = player.create_tween()
	tween.tween_property(blood_screen, "modulate:a", 0.0, damage_flash_duration)
	tween.tween_callback(func(): blood_screen.hide())

func show_damage_number(damage: int, is_critical: bool):
	var number_instance = damage_number_scene.instantiate()
	player.get_tree().current_scene.add_child(number_instance)
	
	if number_instance.has_method("set_damage"):
		number_instance.set_damage(damage, is_critical)
	
	if number_instance.has_method("set_position_at_world"):
		var target_pos = player.global_position + Vector3(0, 1.5, 0)
		number_instance.set_position_at_world(target_pos)

func show_hit_marker():
	if not hit_marker:
		return
	
	hit_marker.show()
	hit_marker.modulate = Color.WHITE
	
	var tween = player.create_tween()
	tween.tween_property(hit_marker, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): hit_marker.hide())

func play_death_effect():
	add_camera_shake(0.8)
	
	if blood_screen:
		blood_screen.show()
		blood_screen.modulate = Color(0.5, 0, 0, 1)
		
		var tween = player.create_tween()
		tween.tween_property(blood_screen, "modulate:a", 0.0, 2.0)

func start_damage_flash(duration: float):
	if blood_screen:
		blood_screen.show()
		blood_screen.modulate = damage_flash_color
		
		var tween = player.create_tween()
		tween.tween_property(blood_screen, "modulate:a", 0.0, duration)
		tween.tween_callback(func(): blood_screen.hide())

# ========== PICKUP FEEDBACK ==========

func play_pickup_effect(item_type: String):
	if pickup_effect_scene:
		var effect = pickup_effect_scene.instantiate()
		player.add_child(effect)
		
		if effect.has_method("play_for_item"):
			effect.play_for_item(item_type)
		else:
			var tween = effect.create_tween()
			tween.tween_property(effect, "scale", Vector3.ONE * 1.5, 0.2)
			tween.tween_property(effect, "scale", Vector3.ZERO, 0.3)
			tween.tween_callback(func(): effect.queue_free())

func play_level_up_effect(weapon_id: int):
	add_camera_shake(0.3)
	
	if hit_marker:
		hit_marker.show()
		hit_marker.modulate = Color(1, 0.8, 0, 1)
		
		var tween = player.create_tween()
		tween.tween_property(hit_marker, "modulate:a", 0.0, 0.5)
		tween.tween_callback(func(): hit_marker.hide())

# ========== DECALS ==========

func spawn_bullet_decal(position: Vector3, normal: Vector3):
	if not decal_enabled or not decal_scene:
		return
	
	var decal_instance = decal_scene.instantiate()
	player.get_tree().current_scene.add_child(decal_instance)
	
	decal_instance.global_position = position + normal * 0.02
	decal_instance.look_at(position + normal, Vector3.UP)
	
	if decal_instance.has_method("set_lifetime"):
		decal_instance.set_lifetime(decal_lifetime)
	
	manage_decal_limit(decal_instance)

func manage_decal_limit(new_decal: Node3D):
	spawned_decals.append(new_decal)
	
	if spawned_decals.size() > max_decals:
		var oldest_decal = spawned_decals.pop_front()
		if is_instance_valid(oldest_decal):
			if oldest_decal.has_method("cleanup"):
				oldest_decal.cleanup()
			else:
				oldest_decal.queue_free()

func clear_all_decals():
	for decal in spawned_decals:
		if is_instance_valid(decal):
			decal.queue_free()
	spawned_decals.clear()

# ========== VISUAL EFFECTS ==========

func process_visual_effects(delta: float):
	if player.has_method("get_health_percentage"):
		var health_percent = player.get_health_percentage()
		
		if health_percent <= low_health_threshold:
			low_health_pulse_timer += delta * low_health_pulse_speed
			
			if blood_screen:
				var alpha = 0.3 + sin(low_health_pulse_timer) * 0.2
				blood_screen.show()
				blood_screen.modulate = Color(1, 0, 0, alpha)
		else:
			if blood_screen and blood_screen.visible and blood_screen.modulate.a > 0:
				blood_screen.modulate.a = max(blood_screen.modulate.a - delta * 2.0, 0.0)
				if blood_screen.modulate.a <= 0:
					blood_screen.hide()

func play_muzzle_flash(weapon_type: int):
	if weapon_type == -1:
		return
	
	if has_node("MuzzleFlash"):
		var flash = $MuzzleFlash
		flash.show()
		
		var tween = player.create_tween()
		tween.tween_property(flash, "modulate:a", 0.0, 0.05)
		tween.tween_callback(func(): 
			flash.hide()
			flash.modulate.a = 1.0
		)

func play_tracer_effect(from: Vector3, to: Vector3):
	var tracer_scene = preload("res://Resource/scenes/shield_hit_effect.tscn")#("res://Resource/scenes/effects/tracer.tscn")
	if not tracer_scene:
		return
	
	var tracer = tracer_scene.instantiate()
	player.get_tree().current_scene.add_child(tracer)
	
	if tracer.has_method("set_points"):
		tracer.set_points(from, to)
	
	var tween = player.create_tween()
	tween.tween_callback(func(): tracer.queue_free()).set_delay(0.1)

# ========== UTILIDADES ==========

func set_headbob_enabled(enabled: bool):
	enable_walk_headbob = enabled
	enable_fire_headbob = enabled
	enable_kick_headbob = enabled
	enable_dash_headbob = enabled
	
	if not enabled:
		reset_headbob()

func set_camera_shake_enabled(enabled: bool):
	if not enabled:
		camera_shake_trauma = 0.0
		if camera:
			camera.position = camera_original_position

func set_decal_enabled(enabled: bool):
	decal_enabled = enabled
	if not enabled:
		clear_all_decals()

func save_state() -> Dictionary:
	return {
		"camera_original_position": camera_original_position,
		"head_original_position": head_original_position
	}

func load_state(data: Dictionary):
	if data.has("camera_original_position"):
		camera_original_position = data.camera_original_position
	if data.has("head_original_position"):
		head_original_position = data.head_original_position

func get_camera_shake_intensity() -> float:
	return camera_shake_trauma

func is_camera_shaking() -> bool:
	return is_shaking
