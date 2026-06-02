extends MultiMeshInstance3D
class_name OptimizedParticleSystem

signal finished()

@export var lifetime: float = 1.0
@export var particle_count: int = 30
@export var effect_type: String = "blood"  # blood, spark, smoke, explosion, blood_splat
@export var auto_play: bool = false

var _time_elapsed: float = 0.0
var _is_active: bool = false
var _shader_material: ShaderMaterial

func _ready():
	_setup_multimesh()
	_setup_shader_material()
	
	if auto_play:
		emit(Vector3.ZERO)

func _setup_multimesh():
	if not multimesh:
		multimesh = MultiMesh.new()
	
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.instance_count = particle_count
	
	for i in range(particle_count):
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		var seed = randf_range(1.0, 100.0)
		var custom_data = Color(0.0, seed, 0.0, 0.0)
		multimesh.set_instance_custom_data(i, custom_data)


func _setup_shader_material():
	_shader_material = ShaderMaterial.new()
	var shader = preload("res://Resource/shaders/particle_spatial.gdshader")
	_shader_material.shader = shader
	
	var texture_path = _get_texture_for_effect(effect_type)
	if ResourceLoader.exists(texture_path):
		var texture = load(texture_path)
		_shader_material.set_shader_parameter("albedo_texture", texture)
	
	var color_tint = _get_color_for_effect(effect_type)
	_shader_material.set_shader_parameter("color_tint", color_tint)
	
	_shader_material.set_shader_parameter("base_speed", _get_speed_for_effect(effect_type))
	_shader_material.set_shader_parameter("gravity", _get_gravity_for_effect(effect_type))
	_shader_material.set_shader_parameter("spread", _get_spread_for_effect(effect_type))
	
	material_override = _shader_material

func _get_texture_for_effect(type: String) -> String:
	match type:
		"blood":
			return "res://textures/particles/blood_sheet.png"
		"spark":
			return "res://textures/particles/spark_sheet.png"
		"smoke":
			return "res://textures/particles/smoke_sheet.png"
		"explosion":
			return "res://textures/particles/explosion_sheet.png"
		"blood_splat":  # 🔥 AÑADIDO
			return "res://textures/particles/blood_splat.png"
		_:
			return "res://textures/particles/blood_sheet.png"

func _get_color_for_effect(type: String) -> Color:
	match type:
		"blood":
			return Color(1.0, 0.2, 0.2, 1.0)
		"spark":
			return Color(1.0, 0.8, 0.2, 1.0)
		"smoke":
			return Color(0.5, 0.5, 0.5, 1.0)
		"explosion":
			return Color(1.0, 0.5, 0.1, 1.0)
		"blood_splat":  # 🔥 AÑADIDO (rojo semi-transparente)
			return Color(0.6, 0.1, 0.1, 0.8)
		_:
			return Color(1.0, 1.0, 1.0, 1.0)

func _get_speed_for_effect(type: String) -> float:
	match type:
		"blood": return 4.0
		"spark": return 6.0
		"smoke": return 1.5
		"explosion": return 8.0
		"blood_splat": return 0.0  # 🔥 AÑADIDO - No se mueve
		_: return 5.0

func _get_gravity_for_effect(type: String) -> float:
	match type:
		"blood": return 9.8
		"spark": return 5.0
		"smoke": return 1.0
		"explosion": return 3.0
		"blood_splat": return 0.0  # 🔥 AÑADIDO - No cae
		_: return 9.8

func _get_spread_for_effect(type: String) -> float:
	match type:
		"blood": return 0.4
		"spark": return 0.3
		"smoke": return 0.6
		"explosion": return 0.8
		"blood_splat": return 0.0  # 🔥 AÑADIDO - Sin dispersión
		_: return 0.5

func emit(position: Vector3, direction: Vector3 = Vector3.ZERO, custom_color: Color = Color.WHITE) -> void:
	global_position = position
	_time_elapsed = 0.0
	_is_active = true
	
	if custom_color != Color.WHITE:
		_shader_material.set_shader_parameter("color_tint", custom_color)
	else:
		_shader_material.set_shader_parameter("color_tint", _get_color_for_effect(effect_type))
	
	_shader_material.set_shader_parameter("global_life", 0.0)
	
	for i in range(particle_count):
		var local_offset = Vector3(
			randf_range(-0.3, 0.3),
			randf_range(-0.2, 0.5),
			randf_range(-0.3, 0.3)
		)
		var transform = Transform3D.IDENTITY
		transform.origin = local_offset
		multimesh.set_instance_transform(i, transform)
		
		var seed = randf_range(1.0, 100.0)
		var custom_data = Color(0.0, seed, 0.0, 0.0)
		multimesh.set_instance_custom_data(i, custom_data)
	
	set_process(true)
	show()

func _process(delta: float):
	if not _is_active:
		return
	
	_time_elapsed += delta
	var life_normalized = _time_elapsed / lifetime
	
	if life_normalized >= 1.0:
		_finish()
		return
	
	if _shader_material:
		_shader_material.set_shader_parameter("global_life", life_normalized)

func _finish():
	_is_active = false
	set_process(false)
	hide()
	finished.emit()

func stop():
	_finish()
