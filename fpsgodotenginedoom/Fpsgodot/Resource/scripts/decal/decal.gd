extends Decal

# Señales
signal decal_expired

# Export variables para configurar en el inspector
@export var lifetime: float = 120.0
@export var decal_size: Vector3 = Vector3(0.08, 0.08, 0.02)
@export var size_variation: float = 0.02
@export var texture_albedo_path: String = "res://Resource/assets/Texure/bullet_decal_metal.png"
@export_range(1, 32) var cull_mask_value: int = 1

# Nodos
@onready var expiration_timer: Timer = $Timer

# Variables internas
var is_initialized: bool = false

func _ready():
	# Solo inicializar si no se ha hecho mediante setup()
	if not is_initialized:
		setup(Vector3.ZERO, Vector3.UP)

func setup(position: Vector3, normal: Vector3):
	# Configurar propiedades básicas
	configure_decal_properties()
	
	# Posicionar y orientar
	position_decal(position, normal)
	
	# Configurar timer de expiración
	setup_expiration_timer()
	
	is_initialized = true

func configure_decal_properties():
	# Cargar textura y asignarla directamente al decal
	var texture = load(texture_albedo_path)
	if texture:
		texture_albedo = texture
	
	# Configurar tamaño con variación aleatoria
	var final_size = decal_size
	if size_variation > 0:
		final_size.x += randf_range(-size_variation, size_variation)
		final_size.y += randf_range(-size_variation, size_variation)
	
	size = final_size
	
	# Configurar máscara de culling
	cull_mask = 1 << (cull_mask_value - 1)
	
	# Configurar material para transparencia
	#configure_material()

#func configure_material():
	# Asegurarse de que el material tenga transparencia
   # if material == null:
	   # material = StandardMaterial3D.new()
	
	#if material is StandardMaterial3D:
	 #   material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	  #  material.flags_transparent = true
	   # material.albedo_texture = load(texture_albedo_path)
		#material.metallic = 0.0
		#material.roughness = 1.0
		#material.emission_enabled = false

func position_decal(position: Vector3, normal: Vector3):
	# Posicionar con pequeño offset para evitar z-fighting
	global_position = position + normal * 0.01
	
	# Orientar hacia la normal
	look_at(position + normal, Vector3.UP)
	
	# Rotación aleatoria para variedad
	rotate(global_transform.basis.z, randf() * 2 * PI)

func setup_expiration_timer():
	if expiration_timer:
		expiration_timer.wait_time = lifetime
		expiration_timer.one_shot = true
		expiration_timer.timeout.connect(_on_expiration_timeout)
		expiration_timer.start()

func _on_expiration_timeout():
	fade_out()

func fade_out():
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 1.0)
	tween.tween_callback(cleanup)

func cleanup():
	emit_signal("decal_expired")
	queue_free()

func extend_lifetime(additional_time: float):
	if expiration_timer and expiration_timer.time_left > 0:
		expiration_timer.start(expiration_timer.time_left + additional_time)

func remove_immediately():
	if expiration_timer:
		expiration_timer.stop()
	cleanup()

func get_remaining_time() -> float:
	if expiration_timer:
		return expiration_timer.time_left
	return 0.0
