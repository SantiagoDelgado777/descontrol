extends Node3D
class_name EnemySpawnPoint

@export var spawn_weight: float = 1.0  # Peso para spawn (mayor = más probable)
@export var enabled: bool = true
@export var debug_color: Color = Color.RED

func _ready():
	add_to_group("EnemySpawnPoint")
	
	# Opcional: Mostrar gizmo en el editor
	if Engine.is_editor_hint():
		set_process(true)

func _process(delta):
	if Engine.is_editor_hint():
		update_gizmo()

func update_gizmo():
	# Dibujar un gizmo en el editor para visualizar el punto
	var mesh_instance = get_node_or_null("DebugMesh")
	if not mesh_instance:
		mesh_instance = MeshInstance3D.new()
		mesh_instance.name = "DebugMesh"
		var sphere_mesh = SphereMesh.new()
		sphere_mesh.radius = 0.3
		sphere_mesh.height = 0.6
		mesh_instance.mesh = sphere_mesh
		add_child(mesh_instance)
	
	mesh_instance.material_override = StandardMaterial3D.new()
	mesh_instance.material_override.albedo_color = debug_color
	mesh_instance.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_instance.material_override.albedo_color.a = 0.5

func get_spawn_position() -> Vector3:
	return global_position
