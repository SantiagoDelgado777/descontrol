extends MeshInstance3D

@export var segment_count: int = 30
@export var segment_spacing: float = 0.1

func _ready():
	mesh = ImmediateMesh.new()
	# Crear un material simple (brillante/unshaded)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0.3, 0.1) # Naranja fuego
	set_material_override(mat)

func update_trajectory(start_pos: Vector3, velocity: Vector3, gravity: float):
	var im_mesh = mesh as ImmediateMesh
	im_mesh.clear_surfaces()
	im_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	
	var current_pos = Vector3.ZERO # Local al GrenadeSpawn
	var current_vel = velocity
	
	# Dibujar la parábola
	for i in range(segment_count):
		im_mesh.surface_add_vertex(current_pos)
		
		# Ecuación de movimiento: P = P0 + V*t + 0.5*g*t^2
		# En este bucle lo hacemos paso a paso (Euler)
		current_pos += current_vel * segment_spacing
		current_vel.y -= gravity * segment_spacing
		
	im_mesh.surface_end()
