# screen_flash.gd
extends CanvasLayer
class_name ScreenFlash

# Configuración
@export var default_duration: float = 0.3
@export var default_intensity: float = 0.5
@export var flash_layer: int = 100

# Referencias
var flash_rect: ColorRect
var current_tween: Tween
var flash_queue: Array = []

# Tipos de flash predefinidos
enum FlashType {
	DAMAGE,
	HEALING,
	CRITICAL,
	LEVEL_UP,
	PICKUP,
	EXPLOSION,
	STEALTH,
	BOSS,
	VICTORY
}

func _ready():
	_setup_flash_rect()
	process_mode = PROCESS_MODE_ALWAYS
	hide()

func _setup_flash_rect():
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.size = get_viewport().get_visible_rect().size
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.z_index = flash_layer
	add_child(flash_rect)

# ========== MÉTODOS PÚBLICOS ==========

func flash(type: FlashType, custom_duration: float = -1, custom_intensity: float = -1):
	var color = _get_flash_color(type)
	var intensity = custom_intensity if custom_intensity > 0 else _get_flash_intensity(type)
	var duration = custom_duration if custom_duration > 0 else default_duration
	_do_flash(color, intensity, duration, type)

func flash_custom(color: Color, intensity: float = 0.5, duration: float = 0.3):
	_do_flash(color, intensity, duration, null)

func flash_sequence(flashes: Array):
	for flash_data in flashes:
		var color = flash_data.get("color", Color.WHITE)
		var intensity = flash_data.get("intensity", 0.5)
		var duration = flash_data.get("duration", 0.2)
		var delay = flash_data.get("delay", 0.0)
		
		if delay > 0:
			await get_tree().create_timer(delay).timeout
		
		_do_flash(color, intensity, duration, null)

func cancel_current_flash():
	if current_tween and current_tween.is_valid():
		current_tween.kill()
	flash_rect.color.a = 0
	hide()

func clear_queue():
	flash_queue.clear()

# ========== MÉTODOS PRIVADOS ==========

func _do_flash(color: Color, intensity: float, duration: float, flash_type):
	if flash_rect.color.a > 0:
		flash_queue.append({
			"color": color,
			"intensity": intensity,
			"duration": duration,
			"type": flash_type
		})
		return
	
	_show_flash(color, intensity, duration, flash_type)

func _show_flash(color: Color, intensity: float, duration: float, flash_type):
	show()
	
	flash_rect.color = color
	flash_rect.color.a = 0
	
	if current_tween and current_tween.is_valid():
		current_tween.kill()
	
	current_tween = create_tween()
	current_tween.set_parallel(true)
	
	current_tween.tween_property(flash_rect, "color:a", intensity, duration * 0.1)
	current_tween.tween_property(flash_rect, "color:a", 0, duration * 0.9).set_delay(duration * 0.1)
	
	# ✅ CORREGIDO: Verificar que flash_type no sea null
	if flash_type != null:
		match flash_type:
			FlashType.CRITICAL:
				_add_critical_effect(duration)
			FlashType.LEVEL_UP:
				_add_level_up_effect(duration)
			FlashType.BOSS:
				_add_boss_effect(duration)
			FlashType.VICTORY:
				_add_victory_effect(duration)
	
	current_tween.tween_callback(_on_flash_finished)

func _add_critical_effect(duration: float):
	if get_tree().root.has_method("shake_camera"):
		get_tree().root.shake_camera(5.0, 0.2)
	
	var distortion = _create_distortion_effect()
	if distortion:
		add_child(distortion)
		create_tween().tween_property(distortion, "modulate:a", 0, duration).set_delay(duration * 0.5)

func _add_level_up_effect(duration: float):
	for i in range(8):
		var ray = _create_light_ray()
		ray.rotation = (PI * 2 / 8) * i
		add_child(ray)
		create_tween().tween_property(ray, "modulate:a", 0, duration * 0.7).set_delay(duration * 0.3)

func _add_boss_effect(duration: float):
	var pulse_tween = create_tween()
	pulse_tween.set_loops(3)
	pulse_tween.tween_property(flash_rect, "color:a", 0.3, 0.2)
	pulse_tween.tween_property(flash_rect, "color:a", 0.1, 0.2)

func _add_victory_effect(duration: float):
	var particles = _create_victory_particles()
	add_child(particles)
	create_tween().tween_property(particles, "modulate:a", 0, duration).set_delay(duration * 0.5)

func _create_distortion_effect() -> ColorRect:
	var distortion = ColorRect.new()
	distortion.color = Color(1, 1, 1, 0.3)
	distortion.size = get_viewport().get_visible_rect().size
	distortion.material = _create_distortion_shader()
	distortion.z_index = flash_layer + 1
	return distortion

func _create_distortion_shader() -> ShaderMaterial:
	var shader_code = """
	shader_type canvas_item;
	
	uniform float time;
	
	void fragment() {
		vec2 distorted_uv = UV;
		distorted_uv.x += sin(UV.y * 50.0 + time * 20.0) * 0.03;
		distorted_uv.y += cos(UV.x * 50.0 + time * 20.0) * 0.03;
		COLOR = texture(TEXTURE, distorted_uv);
		COLOR.a = 0.5;
	}
	"""
	
	var shader = Shader.new()
	shader.set_code(shader_code)
	
	var material = ShaderMaterial.new()
	material.shader = shader
	return material

func _create_light_ray() -> ColorRect:
	var ray = ColorRect.new()
	ray.color = Color(1, 0.8, 0, 0.5)
	ray.size = Vector2(50, 500)
	ray.pivot_offset = Vector2(25, 0)
	ray.position = get_viewport().get_visible_rect().size / 2 - Vector2(25, 250)
	return ray

func _create_victory_particles() -> GPUParticles2D:
	var particles = GPUParticles2D.new()
	particles.amount = 100
	particles.lifetime = 1.0
	particles.one_shot = true
	particles.explosiveness = 1.0
	
	var material = ParticleProcessMaterial.new()
	material.direction = Vector3(0, -1, 0)
	material.spread = 360.0
	material.initial_velocity_min = 100.0
	material.initial_velocity_max = 300.0
	material.scale_min = 0.5
	material.scale_max = 1.5
	material.color = Color(1, 0.8, 0)
	
	particles.process_material = material
	particles.position = get_viewport().get_visible_rect().size / 2
	
	return particles

func _on_flash_finished():
	hide()
	flash_rect.color.a = 0
	
	if flash_queue.size() > 0:
		var next_flash = flash_queue.pop_front()
		_show_flash(next_flash.color, next_flash.intensity, next_flash.duration, next_flash.type)

func _get_flash_color(type: FlashType) -> Color:
	match type:
		FlashType.DAMAGE:
			return Color(1, 0, 0)
		FlashType.HEALING:
			return Color(0, 1, 0)
		FlashType.CRITICAL:
			return Color(1, 0.5, 0)
		FlashType.LEVEL_UP:
			return Color(1, 0.8, 0)
		FlashType.PICKUP:
			return Color(0.3, 0.6, 1)
		FlashType.EXPLOSION:
			return Color(1, 0.3, 0)
		FlashType.STEALTH:
			return Color(0.5, 0.5, 0.8)
		FlashType.BOSS:
			return Color(0.8, 0, 0)
		FlashType.VICTORY:
			return Color(1, 0.9, 0.2)
		_:
			return Color.WHITE

func _get_flash_intensity(type: FlashType) -> float:
	match type:
		FlashType.DAMAGE:
			return 0.5
		FlashType.HEALING:
			return 0.3
		FlashType.CRITICAL:
			return 0.7
		FlashType.LEVEL_UP:
			return 0.6
		FlashType.PICKUP:
			return 0.4
		FlashType.EXPLOSION:
			return 0.8
		FlashType.STEALTH:
			return 0.3
		FlashType.BOSS:
			return 0.9
		FlashType.VICTORY:
			return 0.5
		_:
			return default_intensity

# ========== MÉTODOS ESTÁTICOS ==========

static func flash_damage():
	var screen_flash = _get_screen_flash()
	if screen_flash:
		screen_flash.flash(FlashType.DAMAGE)

static func flash_healing():
	var screen_flash = _get_screen_flash()
	if screen_flash:
		screen_flash.flash(FlashType.HEALING)

static func flash_critical():
	var screen_flash = _get_screen_flash()
	if screen_flash:
		screen_flash.flash(FlashType.CRITICAL)

static func flash_level_up():
	var screen_flash = _get_screen_flash()
	if screen_flash:
		screen_flash.flash(FlashType.LEVEL_UP)

static func _get_screen_flash() -> ScreenFlash:
	var root = Engine.get_main_loop().root
	var screen_flash = root.get_node_or_null("/root/ScreenFlash")
	
	if not screen_flash:
		screen_flash = ScreenFlash.new()
		root.add_child(screen_flash)
		screen_flash.name = "ScreenFlash"
	
	return screen_flash
