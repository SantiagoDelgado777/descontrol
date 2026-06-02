extends MultiMeshInstance3D
class_name OptimizedGoreSystem

signal finished()

@export var lifetime: float = 2.0
@export var particle_count: int = 15
@export var gib_type: String = "chunk"
@export var auto_play: bool = false

var _time_elapsed: float = 0.0
var _is_active: bool = false
var _shader_material: ShaderMaterial
var _base_mesh: QuadMesh

func _ready():
	_setup_base_mesh()
	_setup_multimesh()
	_setup_shader_material()
	
	if auto_play:
		emit(Vector3.ZERO)

func _setup_base_mesh():
	_base_mesh = QuadMesh.new()
	_base_mesh.size = Vector2(0.15, 0.15)

func _setup_multimesh():
	if not multimesh:
		multimesh = MultiMesh.new()
	
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.instance_count = particle_count
	multimesh.mesh = _base_mesh
	
	for i in range(particle_count):
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		var seed = randf_range(1.0, 100.0)
		var custom_data = Color(0.0, seed, 0.0, 0.0)
		multimesh.set_instance_custom_data(i, custom_data)

func _setup_shader_material():
	_shader_material = ShaderMaterial.new()
	var shader = preload("res://Resource/shaders/gibs_shader.gdshader")
	_shader_material.shader = shader
	
	var texture_path = _get_texture_for_gib_type(gib_type)
	if ResourceLoader.exists(texture_path):
		var texture = load(texture_path)
		_shader_material.set_shader_parameter("albedo_texture", texture)
	
	var color_tint = _get_color_for_gib_type(gib_type)
	_shader_material.set_shader_parameter("color_tint", color_tint)
	_shader_material.set_shader_parameter("base_speed", _get_speed_for_gib_type(gib_type))
	_shader_material.set_shader_parameter("gravity", _get_gravity_for_gib_type(gib_type))
	_shader_material.set_shader_parameter("spread", _get_spread_for_gib_type(gib_type))
	
	material_override = _shader_material

func _get_texture_for_gib_type(type: String) -> String:
	match type:
		"chunk":
			return "res://textures/gore/chunk_sheet.png"
		"organ":
			return "res://textures/gore/organ_sheet.png"
		"bone":
			return "res://textures/gore/bone_sheet.png"
		"head":
			return "res://textures/gore/head_sheet.png"
		_:
			return "res://textures/gore/chunk_sheet.png"

func _get_color_for_gib_type(type: String) -> Color:
	match type:
		"chunk":
			return Color(0.8, 0.3, 0.3, 1.0)
		"organ":
			return Color(0.9, 0.2, 0.4, 1.0)
		"bone":
			return Color(0.9, 0.8, 0.7, 1.0)
		"head":
			return Color(0.9, 0.7, 0.6, 1.0)
		_:
			return Color(0.8, 0.3, 0.3, 1.0)

func _get_speed_for_gib_type(type: String) -> float:
	match type:
		"chunk": return 12.0
		"organ": return 8.0
		"bone": return 15.0
		"head": return 10.0
		_: return 10.0

func _get_gravity_for_gib_type(type: String) -> float:
	match type:
		"chunk": return 15.0
		"organ": return 10.0
		"bone": return 18.0
		"head": return 20.0
		_: return 15.0

func _get_spread_for_gib_type(type: String) -> float:
	match type:
		"chunk": return 1.2
		"organ": return 0.8
		"bone": return 1.5
		"head": return 1.0
		_: return 1.0

func emit(position: Vector3, direction: Vector3 = Vector3.ZERO, custom_color: Color = Color.WHITE) -> void:
	global_position = position
	_time_elapsed = 0.0
	_is_active = true
	
	if custom_color != Color.WHITE:
		_shader_material.set_shader_parameter("color_tint", custom_color)
	else:
		_shader_material.set_shader_parameter("color_tint", _get_color_for_gib_type(gib_type))
	
	_shader_material.set_shader_parameter("global_life", 0.0)
	
	for i in range(particle_count):
		var local_offset = Vector3(
			randf_range(-0.2, 0.2),
			randf_range(0, 0.3),
			randf_range(-0.2, 0.2)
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
