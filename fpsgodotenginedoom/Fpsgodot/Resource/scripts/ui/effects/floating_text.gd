# floating_text.gd
extends Node2D
class_name FloatingText

# Configuración visual
@export var text_color: Color = Color.WHITE
@export var font_size: int = 32
@export var duration: float = 1.0
@export var float_height: float = 100.0
@export var start_scale: Vector2 = Vector2(0.5, 0.5)
@export var end_scale: Vector2 = Vector2(1.0, 1.0)

# Tipos de animación
enum AnimationType {
	FLOAT_UP,           # Sube directamente
	FLOAT_UP_BOUNCE,    # Sube con rebote
	FLOAT_UP_ROTATE,    # Sube rotando
	CRITICAL_BURST,     # Explosión crítica
	HEALING_PULSE,      # Pulso de curación
	EXPERIENCE_ORB,     # Estilo orb de experiencia
	MONEY_COIN          # Estilo moneda giratoria
}

# Efectos adicionales
enum TrailEffect {
	NONE,
	PARTICLE_TRAIL,
	GLOW_TRAIL,
	SHADOW_TRAIL
}

var animation_type: AnimationType = AnimationType.FLOAT_UP
var trail_effect: TrailEffect = TrailEffect.NONE
var text_label: Label
var tween: Tween
var start_position: Vector2
var particle_system: GPUParticles2D

func _ready():
	_setup_label()
	_setup_particles()
	_start_animation()

func _setup_label():
	# Crear label
	text_label = Label.new()
	text_label.text = _get_formatted_text()
	text_label.add_theme_color_override("font_color", text_color)
	text_label.add_theme_font_size_override("font_size", font_size)
	text_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	text_label.add_theme_constant_override("shadow_offset_x", 3)
	text_label.add_theme_constant_override("shadow_offset_y", 3)
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Posición inicial
	text_label.position = -text_label.size / 2
	add_child(text_label)
	
	start_position = position

func _setup_particles():
	if trail_effect != TrailEffect.NONE:
		particle_system = GPUParticles2D.new()
		particle_system.amount = 20
		particle_system.lifetime = duration * 0.5
		particle_system.one_shot = true
		particle_system.explosiveness = 1.0
		
		# Configurar según tipo
		match trail_effect:
			TrailEffect.PARTICLE_TRAIL:
				_setup_particle_trail()
			TrailEffect.GLOW_TRAIL:
				_setup_glow_trail()
			TrailEffect.SHADOW_TRAIL:
				_setup_shadow_trail()
		
		add_child(particle_system)

func _setup_particle_trail():
	var particle_material = ParticleProcessMaterial.new()
	particle_material.direction = Vector3(0, -1, 0)
	particle_material.spread = 45.0
	particle_material.gravity = Vector3(0, -200, 0)
	particle_material.initial_velocity_min = 50.0
	particle_material.initial_velocity_max = 100.0
	particle_material.scale_min = 0.5
	particle_material.scale_max = 1.0
	particle_material.color = text_color
	particle_system.process_material = particle_material
	particle_system.draw_order = GPUParticles2D.DRAW_ORDER_INDEX

func _setup_glow_trail():
	var particle_material = ParticleProcessMaterial.new()
	particle_material.direction = Vector3(0, -1, 0)
	particle_material.spread = 30.0
	particle_material.gravity = Vector3(0, -100, 0)
	particle_material.initial_velocity_min = 30.0
	particle_material.initial_velocity_max = 60.0
	particle_system.process_material = particle_material
	
	# Añadir brillo
	var canvas_item_material = ShaderMaterial.new()
	canvas_item_material.shader = _create_glow_shader()
	particle_system.material = canvas_item_material

func _setup_shadow_trail():
	var particle_material = ParticleProcessMaterial.new()
	particle_material.direction = Vector3(0, -1, 0)
	particle_material.spread = 20.0
	particle_material.gravity = Vector3(0, -50, 0)
	particle_material.initial_velocity_min = 20.0
	particle_material.initial_velocity_max = 40.0
	particle_system.process_material = particle_material

func _create_glow_shader() -> Shader:
	var shader_code = """
	shader_type canvas_item;
	
	uniform vec4 glow_color : source_color;
	
	void fragment() {
		COLOR = glow_color;
		float alpha = TEXTURE.a * 0.5;
		COLOR.a = alpha * (1.0 - UV.y);
	}
	"""
	
	var shader = Shader.new()
	shader.set_code(shader_code)
	return shader

func _start_animation():
	tween = create_tween()
	tween.set_parallel(true)
	
	match animation_type:
		AnimationType.FLOAT_UP:
			_animate_float_up()
		AnimationType.FLOAT_UP_BOUNCE:
			_animate_float_up_bounce()
		AnimationType.FLOAT_UP_ROTATE:
			_animate_float_up_rotate()
		AnimationType.CRITICAL_BURST:
			_animate_critical_burst()
		AnimationType.HEALING_PULSE:
			_animate_healing_pulse()
		AnimationType.EXPERIENCE_ORB:
			_animate_experience_orb()
		AnimationType.MONEY_COIN:
			_animate_money_coin()
	
	# Fade out al final
	tween.tween_property(text_label, "modulate:a", 0, duration * 0.3).set_delay(duration * 0.7)
	
	# Eliminar al terminar
	tween.tween_callback(queue_free)

# ========== ANIMACIONES ==========

func _animate_float_up():
	# Movimiento hacia arriba
	tween.tween_property(self, "position", start_position + Vector2(0, -float_height), duration)
	
	# Escala
	scale = start_scale
	tween.tween_property(self, "scale", end_scale, duration * 0.3)
	tween.tween_property(self, "scale", end_scale * 0.8, duration * 0.7)

func _animate_float_up_bounce():
	# Movimiento con rebote
	tween.tween_property(self, "position", start_position + Vector2(0, -float_height * 0.7), duration * 0.3)
	tween.tween_property(self, "position", start_position + Vector2(0, -float_height), duration * 0.7)
	
	# Escala con rebote
	scale = Vector2(0.3, 0.3)
	tween.tween_property(self, "scale", Vector2(1.3, 1.3), 0.1)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)
	tween.tween_property(self, "scale", Vector2(0.9, 0.9), duration * 0.8)

func _animate_float_up_rotate():
	# Movimiento con rotación
	var random_rotation = randf_range(-0.5, 0.5)
	tween.tween_property(self, "position", start_position + Vector2(0, -float_height), duration)
	tween.tween_property(self, "rotation", random_rotation, duration * 0.5)
	tween.tween_property(self, "rotation", random_rotation * 2, duration * 0.5)
	
	# Escala
	scale = start_scale
	tween.tween_property(self, "scale", end_scale, duration * 0.2)

func _animate_critical_burst():
	# Efecto más dramático para críticos
	var random_offset = Vector2(randf_range(-50, 50), 0)
	tween.tween_property(self, "position", start_position + random_offset + Vector2(0, -float_height), duration)
	
	# Escala explosiva
	scale = Vector2(0, 0)
	tween.tween_property(self, "scale", Vector2(1.8, 1.8), 0.1)
	tween.tween_property(self, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(self, "scale", Vector2(0.8, 0.8), duration * 0.8)
	
	# Rotación dramática
	rotation = 0
	tween.tween_property(self, "rotation", randf_range(-0.8, 0.8), duration * 0.3)
	tween.tween_property(self, "rotation", randf_range(-0.8, 0.8) * 2, duration * 0.7)

func _animate_healing_pulse():
	# Movimiento suave hacia arriba
	tween.tween_property(self, "position", start_position + Vector2(0, -float_height * 0.8), duration)
	
	# Pulso de curación
	scale = Vector2(0.5, 0.5)
	tween.tween_property(self, "scale", Vector2(1.2, 1.2), 0.15)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.15)
	tween.tween_property(self, "scale", Vector2(0.9, 0.9), duration * 0.7)
	
	# Cambio de color pulsante
	var original_color = text_color
	var pulse_color = Color(0.5, 1, 0.5)
	tween.tween_property(text_label, "modulate", pulse_color, 0.15)
	tween.tween_property(text_label, "modulate", original_color, 0.15)

func _animate_experience_orb():
	# Movimiento curvo (como orb de experiencia)
	var curve = Curve2D.new()
	curve.add_point(start_position)
	curve.add_point(start_position + Vector2(randf_range(-30, 30), -float_height * 0.5))
	curve.add_point(start_position + Vector2(randf_range(-20, 20), -float_height))
	
	var path_follow = PathFollow2D.new()
	path_follow.loop = false
	
	# Escala
	scale = Vector2(0.6, 0.6)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), duration * 0.2)
	
	# Rotación suave
	tween.tween_property(self, "rotation", PI * 2, duration)

func _animate_money_coin():
	# Movimiento hacia arriba con efecto de moneda
	tween.tween_property(self, "position", start_position + Vector2(0, -float_height), duration)
	
	# Rotación continua (efecto moneda girando)
	var rotations = 3
	tween.tween_property(self, "rotation", PI * 2 * rotations, duration)
	
	# Escala
	scale = Vector2(0.7, 0.7)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), duration * 0.2)
	tween.tween_property(self, "scale", Vector2(0.9, 0.9), duration * 0.8)

# ========== MÉTODOS DE FACTORÍA ==========

static func create_damage_text(damage: int, position: Vector2, is_critical: bool = false) -> FloatingText:
	var floating = FloatingText.new()
	floating.position = position
	floating.text_color = Color(1, 0.2, 0.2)
	floating.font_size = 48 if not is_critical else 72
	floating.duration = 1.0
	floating.float_height = 100.0
	
	if is_critical:
		floating.animation_type = AnimationType.CRITICAL_BURST
		floating.trail_effect = TrailEffect.PARTICLE_TRAIL
		floating.text_color = Color(1, 0.5, 0)
		floating.set_meta("text", str(damage))
	else:
		floating.animation_type = AnimationType.FLOAT_UP_BOUNCE
		floating.trail_effect = TrailEffect.SHADOW_TRAIL
	
	floating.set_meta("text", str(damage))
	return floating

static func create_healing_text(amount: int, position: Vector2) -> FloatingText:
	var floating = FloatingText.new()
	floating.position = position
	floating.text_color = Color(0.2, 1, 0.2)
	floating.font_size = 48
	floating.duration = 1.0
	floating.float_height = 80.0
	floating.animation_type = AnimationType.HEALING_PULSE
	floating.trail_effect = TrailEffect.GLOW_TRAIL
	floating.set_meta("text", "+" + str(amount))
	return floating

static func create_experience_text(exp: int, position: Vector2) -> FloatingText:
	var floating = FloatingText.new()
	floating.position = position
	floating.text_color = Color(0.3, 0.8, 1)
	floating.font_size = 36
	floating.duration = 1.2
	floating.float_height = 90.0
	floating.animation_type = AnimationType.EXPERIENCE_ORB
	floating.trail_effect = TrailEffect.PARTICLE_TRAIL
	floating.set_meta("text", "+" + str(exp) + " EXP")
	return floating

static func create_money_text(amount: int, position: Vector2, is_gain: bool = true) -> FloatingText:
	var floating = FloatingText.new()
	floating.position = position
	floating.text_color = Color(1, 0.8, 0) if is_gain else Color(1, 0.2, 0.2)
	floating.font_size = 40
	floating.duration = 1.0
	floating.float_height = 70.0
	floating.animation_type = AnimationType.MONEY_COIN
	floating.trail_effect = TrailEffect.GLOW_TRAIL
	
	var prefix = "+" if is_gain else "-"
	floating.set_meta("text", prefix + "$" + str(amount))
	return floating

static func create_custom_text(text: String, position: Vector2, color: Color, anim_type: int = 0) -> FloatingText:
	var floating = FloatingText.new()
	floating.position = position
	floating.text_color = color
	floating.font_size = 32
	floating.duration = 1.0
	floating.float_height = 80.0
	floating.animation_type = anim_type
	floating.set_meta("text", text)
	return floating

func _get_formatted_text() -> String:
	return get_meta("text", "?")
