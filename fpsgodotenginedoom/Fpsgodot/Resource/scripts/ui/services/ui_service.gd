# ui_service.gd
extends RefCounted
class_name UIService
# Referencias
var ui_root: CanvasLayer
var floating_text_container: Control
var event_bus: UIEventBus

# Configuración
var floating_texts: Array = []
var max_floating_texts: int = 10

func initialize(root: CanvasLayer):
	ui_root = root
	_setup_floating_text_container()
	_setup_event_bus()

func _setup_floating_text_container():
	# Crear contenedor para textos flotantes
	floating_text_container = Control.new()
	floating_text_container.name = "FloatingTextContainer"
	floating_text_container.z_index = 200
	floating_text_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(floating_text_container)

func _setup_event_bus():
	# ✅ CORREGIDO: Usar Engine.get_main_loop() para acceder al árbol
	var tree = Engine.get_main_loop()
	if tree:
		# Buscar UIEventBus en autoloads (root)
		event_bus = tree.root.get_node_or_null("/root/UIEventBus")
		
		# Si no está como autoload, buscar en la escena actual
		if not event_bus:
			event_bus = tree.root.find_child("UIEventBus", true, false)
	
	# Si no existe, crear una instancia
	if not event_bus:
		# Intentar cargar el script
		var event_bus_script = load("res://Resource/scripts/ui/services/ui_event_bus.gd")
		if event_bus_script:
			event_bus = event_bus_script.new()
			event_bus.name = "UIEventBus"
			ui_root.add_child(event_bus)
			print("✅ UIService: UIEventBus creado localmente")
		else:
			print("⚠️ UIService: No se pudo encontrar UIEventBus")

# ========== TEXTOS FLOTANTES ==========

func show_damage_floating_text(damage: int, position: Vector2 = Vector2.ZERO):
	"""Muestra texto flotante de daño"""
	var text_data = {
		"text": "-%d" % damage,
		"color": Color(1, 0.2, 0.2),
		"font_size": 48,
		"duration": 1.0,
		"position": position if position != Vector2.ZERO else _get_default_damage_position(),
		"animation": "float_up"
	}
	_create_floating_text(text_data)

func show_healing_floating_text(amount: int, position: Vector2 = Vector2.ZERO):
	"""Muestra texto flotante de curación"""
	var text_data = {
		"text": "+%d" % amount,
		"color": Color(0.2, 1, 0.2),
		"font_size": 48,
		"duration": 1.0,
		"position": position if position != Vector2.ZERO else _get_default_healing_position(),
		"animation": "float_up"
	}
	_create_floating_text(text_data)

func show_experience_floating_text(exp: int, position: Vector2 = Vector2.ZERO):
	"""Muestra texto flotante de experiencia"""
	var text_data = {
		"text": "+%d EXP" % exp,
		"color": Color(0.3, 0.8, 1),
		"font_size": 36,
		"duration": 1.5,
		"position": position if position != Vector2.ZERO else _get_default_exp_position(),
		"animation": "float_up_rotate"
	}
	_create_floating_text(text_data)

func show_money_floating_text(amount: int, is_gain: bool = true):
	"""Muestra texto flotante de dinero"""
	var prefix = "+" if is_gain else "-"
	var color = Color(1, 0.8, 0) if is_gain else Color(1, 0.2, 0.2)
	
	var text_data = {
		"text": "%s$%d" % [prefix, amount],
		"color": color,
		"font_size": 40,
		"duration": 1.2,
		"position": _get_default_money_position(),
		"animation": "float_up_bounce"
	}
	_create_floating_text(text_data)

func show_critical_floating_text(damage: int, multiplier: float = 2.0):
	"""Muestra texto flotante de golpe crítico (más grande y llamativo)"""
	var text_data = {
		"text": "CRÍTICO! %d!" % damage,
		"color": Color(1, 0.5, 0),
		"font_size": 64,
		"duration": 1.2,
		"position": _get_default_damage_position(),
		"animation": "critical_burst",
		"bold": true
	}
	_create_floating_text(text_data)

func _create_floating_text(data: Dictionary):
	"""Crea y anima un texto flotante"""
	if not floating_text_container:
		return
	
	# Limitar cantidad de textos flotantes
	if floating_texts.size() >= max_floating_texts:
		var oldest = floating_texts.pop_front()
		if oldest and is_instance_valid(oldest):
			oldest.queue_free()
	
	# Crear label
	var label = Label.new()
	label.text = data["text"]
	label.add_theme_color_override("font_color", data["color"])
	label.add_theme_font_size_override("font_size", data["font_size"])
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Bold si es necesario
	if data.get("bold", false):
		var bold_font = ThemeDB.fallback_font
		bold_font.set_bold(true)
		label.add_theme_font_override("font", bold_font)
	
	# Posición
	label.position = data["position"]
	label.size = Vector2(200, 80)
	label.z_index = 200
	
	floating_text_container.add_child(label)
	floating_texts.append(label)
	
	# Animación según tipo
	match data["animation"]:
		"float_up":
			_animate_float_up(label, data["duration"])
		"float_up_rotate":
			_animate_float_up_rotate(label, data["duration"])
		"float_up_bounce":
			_animate_float_up_bounce(label, data["duration"])
		"critical_burst":
			_animate_critical_burst(label, data["duration"])
		_:
			_animate_float_up(label, data["duration"])

func _animate_float_up(label: Label, duration: float):
	var tween = create_tween_in_root()
	tween.set_parallel(true)
	tween.tween_property(label, "position", label.position + Vector2(0, -100), duration)
	tween.tween_property(label, "modulate:a", 0, duration)
	tween.tween_callback(label.queue_free)

func _animate_float_up_rotate(label: Label, duration: float):
	var tween = create_tween_in_root()
	tween.set_parallel(true)
	tween.tween_property(label, "position", label.position + Vector2(randf_range(-30, 30), -120), duration)
	tween.tween_property(label, "rotation", randf_range(-0.5, 0.5), duration)
	tween.tween_property(label, "modulate:a", 0, duration)
	tween.tween_callback(label.queue_free)

func _animate_float_up_bounce(label: Label, duration: float):
	var tween = create_tween_in_root()
	tween.set_parallel(true)
	
	# Efecto de rebote
	label.scale = Vector2(0.5, 0.5)
	tween.tween_property(label, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.1)
	tween.tween_property(label, "position", label.position + Vector2(0, -100), duration)
	tween.tween_property(label, "modulate:a", 0, duration)
	tween.tween_callback(label.queue_free)

func _animate_critical_burst(label: Label, duration: float):
	var tween = create_tween_in_root()
	tween.set_parallel(true)
	
	# Efecto más dramático
	label.scale = Vector2(0, 0)
	tween.tween_property(label, "scale", Vector2(1.5, 1.5), 0.1)
	tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.1)
	tween.tween_property(label, "position", label.position + Vector2(randf_range(-50, 50), -150), duration)
	tween.tween_property(label, "modulate:a", 0, duration)
	
	# Añadir efecto de rotación
	var start_rotation = randf_range(-0.3, 0.3)
	label.rotation = start_rotation
	tween.tween_property(label, "rotation", start_rotation * 2, duration)
	
	tween.tween_callback(label.queue_free)

# ========== POSICIONES POR DEFECTO ==========

func _get_default_damage_position() -> Vector2:
	"""Posición cerca de la barra de salud"""
	if ui_root and ui_root.has_node("HealthBarComponent"):
		var health_bar = ui_root.get_node("HealthBarComponent")
		var bar_position = health_bar.global_position
		return Vector2(bar_position.x + 100, bar_position.y - 30)
	return Vector2(100, 100)

func _get_default_healing_position() -> Vector2:
	"""Posición para curaciones (similar al daño pero desplazado)"""
	if ui_root and ui_root.has_node("HealthBarComponent"):
		var health_bar = ui_root.get_node("HealthBarComponent")
		var bar_position = health_bar.global_position
		return Vector2(bar_position.x + 150, bar_position.y - 30)
	return Vector2(150, 100)

func _get_default_exp_position() -> Vector2:
	"""Posición cerca de la barra de experiencia"""
	if ui_root and ui_root.has_node("ExperienceBar"):
		var exp_bar = ui_root.get_node("ExperienceBar")
		var bar_position = exp_bar.global_position
		return Vector2(bar_position.x + 200, bar_position.y - 20)
	return Vector2(400, 700)

func _get_default_money_position() -> Vector2:
	"""Posición cerca del label de dinero"""
	if ui_root and ui_root.has_node("MoneyLabel"):
		var money_label = ui_root.get_node("MoneyLabel")
		return money_label.global_position + Vector2(-50, -30)
	return Vector2(100, 50)

# ========== EFECTOS DE PANTALLA ==========

func flash_screen(color: Color, intensity: float = 0.5, duration: float = 0.3):
	"""Crea un flash de pantalla"""
	var flash_overlay = ColorRect.new()
	flash_overlay.color = color
	flash_overlay.color.a = 0
	flash_overlay.size = ui_root.get_viewport().get_visible_rect().size
	flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_overlay.z_index = 300
	ui_root.add_child(flash_overlay)
	
	var tween = create_tween_in_root()
	tween.set_parallel(true)
	tween.tween_property(flash_overlay, "color:a", intensity, 0.05)
	tween.tween_property(flash_overlay, "color:a", 0, duration)
	tween.tween_callback(flash_overlay.queue_free)

func flash_red(duration: float = 0.3):
	flash_screen(Color.RED, 0.3, duration)

func flash_green(duration: float = 0.3):
	flash_screen(Color.GREEN, 0.2, duration)

func flash_white(duration: float = 0.2):
	flash_screen(Color.WHITE, 0.5, duration)

# ========== EFECTOS DE SONIDO ==========

func play_ui_sound(sound_name: String):
	"""Reproduce sonidos de UI de manera centralizada"""
	var audio_player = _get_ui_audio_player()
	if audio_player and audio_player.has_method("play_ui_sound"):
		audio_player.play_ui_sound(sound_name)
	else:
		# Fallback: emitir señal para que otro sistema maneje el sonido
		if event_bus and event_bus.has_signal("ui_sound_requested"):
			event_bus.ui_sound_requested.emit(sound_name)

func _get_ui_audio_player():
	"""Obtiene el reproductor de audio de UI"""
	if ui_root and ui_root.has_node("UIAudioPlayer"):
		return ui_root.get_node("UIAudioPlayer")
	return null

func play_weapon_switch_sound():
	play_ui_sound("weapon_switch")

func play_item_pickup_sound():
	play_ui_sound("item_pickup")

func play_level_up_sound():
	play_ui_sound("level_up")

# ========== NOTIFICACIONES ==========

func show_notification(message: String, duration: float = 2.0, color: Color = Color.WHITE):
	"""Muestra una notificación temporal en pantalla"""
	var notification_label = Label.new()
	notification_label.text = message
	notification_label.add_theme_color_override("font_color", color)
	notification_label.add_theme_font_size_override("font_size", 32)
	notification_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	notification_label.add_theme_constant_override("shadow_offset_x", 2)
	notification_label.add_theme_constant_override("shadow_offset_y", 2)
	notification_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Centrar en pantalla
	var viewport_size = ui_root.get_viewport().get_visible_rect().size
	notification_label.position = Vector2(viewport_size.x / 2 - 200, viewport_size.y - 100)
	notification_label.size = Vector2(400, 60)
	notification_label.z_index = 250
	
	ui_root.add_child(notification_label)
	
	var tween = create_tween_in_root()
	tween.set_parallel(true)
	tween.tween_property(notification_label, "position", notification_label.position + Vector2(0, -50), duration)
	tween.tween_property(notification_label, "modulate:a", 0, duration)
	tween.tween_callback(notification_label.queue_free)

# ========== UTILIDADES ==========

func create_tween_in_root() -> Tween:
	"""Crea un Tween en el root para evitar problemas de lifetime"""
	var tween = ui_root.create_tween()
	tween.set_parallel(false)
	return tween

func get_event_bus() -> UIEventBus:
	return event_bus
