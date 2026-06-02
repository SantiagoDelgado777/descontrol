extends Area3D
class_name HealthArea

@export var heal_per_second: int = 10
@export var heal_interval: float = 0.5
@export var one_time: bool = false
@export var heal_type: String = "health"
@export var apply_buff: bool = false
@export var buff_duration: float = 5.0
@export var buff_speed_multiplier: float = 1.2
@export var visual_effect: PackedScene
@export var heal_enemies: bool = true
@export var heal_player: bool = true
@export var heal_number_color: Color = Color.GREEN
@export var effect_color: Color = Color(0.3, 1, 0.3, 0.5)

var affected_bodies: Dictionary = {}
var healed_bodies: Dictionary = {}
var active_buffs: Dictionary = {}

func _ready():
	add_to_group("HealthArea")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	if Engine.is_editor_hint():
		_show_debug_area()

func _on_body_entered(body: Node):
	var should_heal = false
	
	if heal_player and body.is_in_group("Player"):
		should_heal = true
	elif heal_enemies and (body.is_in_group("Enemy") or body.is_in_group("Enemigo")):
		should_heal = true
	
	if not should_heal:
		return
	
	if not body.has_method("heal") and not body.has_method("add_shield"):
		return
	
	if one_time:
		if not healed_bodies.has(body):
			_apply_heal(body)
			healed_bodies[body] = true
		return
	
	if not affected_bodies.has(body):
		var timer = Timer.new()
		timer.wait_time = heal_interval
		timer.one_shot = false
		timer.timeout.connect(_apply_heal.bind(body))
		add_child(timer)
		timer.start()
		
		affected_bodies[body] = timer
		
		_apply_heal(body)
		
		if apply_buff:
			_apply_buff(body)

func _on_body_exited(body: Node):
	if affected_bodies.has(body):
		var timer = affected_bodies[body]
		timer.stop()
		timer.queue_free()
		affected_bodies.erase(body)
	
	if active_buffs.has(body):
		var buff_timer = active_buffs[body]
		buff_timer.stop()
		buff_timer.queue_free()
		active_buffs.erase(body)

func _apply_heal(body: Node):
	if not is_instance_valid(body):
		return
	
	var heal_amount = heal_per_second * heal_interval
	
	match heal_type:
		"health":
			if body.has_method("heal"):
				body.heal(heal_amount)
		"shield":
			if body.has_method("add_shield"):
				body.add_shield(heal_amount)
		"both":
			if body.has_method("heal"):
				body.heal(heal_amount)
			if body.has_method("add_shield"):
				body.add_shield(heal_amount)
	
	_spawn_heal_effect(body.global_position, heal_amount)
	
	if body.has_method("_connect_effect_nodes") or body.has_method("heal"):
		var health_node = body.get_meta("health_node", null)
		if health_node:
			health_node.show()
			health_node.modulate = Color(1, 1, 1, 1)
			
			var tween = create_tween()
			tween.tween_property(health_node, "modulate", Color(1, 1, 1, 0), 0.5)
			tween.tween_callback(health_node.hide)

func _apply_buff(body: Node):
	if not body.has_method("apply_buff"):
		return
	
	body.apply_buff("speed_boost", buff_speed_multiplier, buff_duration)
	
	var timer = Timer.new()
	timer.wait_time = buff_duration
	timer.one_shot = true
	timer.timeout.connect(_on_buff_expired.bind(body))
	add_child(timer)
	timer.start()
	active_buffs[body] = timer

func _on_buff_expired(body: Node):
	if active_buffs.has(body):
		active_buffs.erase(body)

func _spawn_heal_effect(position: Vector3, amount: int):
	var label = Label3D.new()
	label.text = "+" + str(amount)
	label.font_size = 24
	label.modulate = heal_number_color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_modulate = Color.BLACK
	label.outline_size = 4
	
	get_tree().current_scene.add_child(label)
	label.global_position = position + Vector3(
		randf_range(-0.5, 0.5),
		1.0 + randf_range(0, 0.5),
		randf_range(-0.5, 0.5)
	)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + 1.5, 1.0)
	tween.tween_property(label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(label.queue_free)
	
	if visual_effect:
		var effect = visual_effect.instantiate()
		get_tree().current_scene.add_child(effect)
		effect.global_position = position
		
		if effect.has_method("set_emitting"):
			effect.emitting = true
		
		await get_tree().create_timer(1.0).timeout
		if is_instance_valid(effect):
			effect.queue_free()
	else:
		_spawn_simple_heal_effect(position)

func _spawn_simple_heal_effect(position: Vector3):
	var sphere = MeshInstance3D.new()
	sphere.mesh = SphereMesh.new()
	sphere.scale = Vector3(0.5, 0.5, 0.5)
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 1, 0.3, 0.8)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sphere.material_override = material
	
	get_tree().current_scene.add_child(sphere)
	sphere.global_position = position
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(sphere, "scale", Vector3(1.5, 1.5, 1.5), 0.5)
	tween.tween_property(material, "albedo_color", Color(0.3, 1, 0.3, 0), 0.5)
	tween.tween_callback(sphere.queue_free)

func _show_debug_area():
	var mesh_instance = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	
	if $CollisionShape3D and $CollisionShape3D.shape:
		if $CollisionShape3D.shape is SphereShape3D:
			sphere.radius = $CollisionShape3D.shape.radius
		else:
			sphere.radius = 1.0
	else:
		sphere.radius = 1.0
	
	sphere.height = sphere.radius * 2
	mesh_instance.mesh = sphere
	
	var material = StandardMaterial3D.new()
	material.albedo_color = effect_color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_instance.material_override = material
	
	add_child(mesh_instance)
	mesh_instance.position = Vector3.ZERO

func get_heal_color() -> Color:
	match heal_type:
		"health":
			return Color(0.3, 1, 0.3)
		"shield":
			return Color(0.3, 0.8, 1)
		"both":
			return Color(0.3, 1, 0.6)
		_:
			return heal_number_color

func set_heal_rate(amount_per_sec: int, interval: float = 0.5):
	heal_per_second = amount_per_sec
	heal_interval = interval

func set_one_time_heal(amount: int):
	heal_per_second = amount
	one_time = true

func set_area_color(color: Color):
	effect_color = color
	if has_node("MeshInstance3D"):
		$MeshInstance3D.material_override.albedo_color = color
