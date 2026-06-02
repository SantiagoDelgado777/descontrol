extends Node
class_name PlayerEffects
var player: Node
var camera: Camera3D
var camera_original_position: Vector3

@export var damage_shake_intensity: float = 0.3
@export var death_slowmo_factor: float = 0.2
@export var death_message_font_size: int = 96
@export var death_message_color: Color = Color(1, 0, 0, 1)

@export var damage_number_color: Color = Color.RED
@export var damage_number_size: int = 32
@export var heal_number_color: Color = Color.GREEN
@export var money_number_color: Color = Color(1, 0.8, 0, 1)
func _ready():
	# Al inicio de _ready() en PlayerEffects
	add_to_group("PlayerEffects")

func initialize(player_node: Node):
	player = player_node
	
	if player.has_node("Head/Camera3D"):
		camera = player.get_node("Head/Camera3D")
	elif player.has_node("Camera3D"):
		camera = player.get_node("Camera3D")
	
	if camera:
		camera_original_position = camera.position
	
	# 🔥 NUEVO: Guardar referencia a la UI
	var ui = get_tree().get_first_node_in_group("PlayerUI")
	if not ui:
		ui = player.get_node_or_null("PlayerUI")
	
	if ui:
		print("✅ PlayerEffects: PlayerUI encontrado en inicialización")
		set_meta("player_ui", ui)
	else:
		print("⚠️ PlayerEffects: PlayerUI no encontrado en inicialización")

func on_damage_taken(damage: int):
	print("   🎬 [PlayerEffects] on_damage_taken INICIADO con daño: ", damage)
	
	# Efectos visuales de cámara
	_damage_shake(damage)
	_show_damage_number(damage)
	_play_hurt_sound()
	
	# 🔥 USAR EL NODO BLOOD DEL JUGADOR
	if player:
		var blood_node = player.get_node_or_null("Head/Camera3D/Blood")
		if blood_node:
			blood_node.show()
			blood_node.modulate = Color(1, 1, 1, 1)
			
			var tween = create_tween()
			tween.tween_property(blood_node, "modulate", Color(1, 1, 1, 0), 0.5)
			tween.tween_callback(blood_node.hide)
			print("   🩸 Sangre activada desde PlayerEffects")
	
	# Notificar a la UI
	var player_ui = _get_player_ui()
	if player_ui and player_ui.has_method("show_damage_from_effects"):
		print("   📢 Notificando a PlayerUI sobre daño: ", damage)
		player_ui.show_damage_from_effects(damage)
	
	print("   ✅ [PlayerEffects] on_damage_taken COMPLETADO")

func _try_alternative_ui_notification(damage: int):
	"""Intenta notificar a la UI por otros medios"""
	# Buscar por nodo raíz
	var root = get_tree().root
	for child in root.get_children():
		if child is CanvasLayer and child.has_method("show_damage_feedback"):
			print("   ✅ Encontrado CanvasLayer con show_damage_feedback: ", child.name)
			child.show_damage_feedback(damage)
			return
		
		# Buscar en la escena actual
		var current_scene = get_tree().current_scene
		if current_scene:
			var ui_node = current_scene.get_node_or_null("PlayerUI")
			if ui_node and ui_node.has_method("show_damage_feedback"):
				print("   ✅ Encontrado PlayerUI en escena actual")
				ui_node.show_damage_feedback(damage)
				return

func _damage_shake(damage: int):
	if not camera:
		return
	
	var intensity = clamp(damage / 50.0, 0.2, 1.0) * damage_shake_intensity
	
	var shake_tween = create_tween()  # 🔥 CAMBIADO: shake_tween en lugar de tween
	shake_tween.set_parallel(true)
	
	for i in range(5):
		var offset = Vector3(
			randf_range(-intensity, intensity),
			randf_range(-intensity, intensity),
			0
		)
		shake_tween.tween_property(camera, "position", camera_original_position + offset, 0.05)
	
	shake_tween.tween_property(camera, "position", camera_original_position, 0.1)

func _show_damage_number(damage: int):
	_create_floating_number("-" + str(damage), damage_number_color, damage_number_size)

func start_invincibility_effect(duration: float):
	await get_tree().create_timer(duration).timeout

func show_invincibility_feedback():
	_create_floating_number("INVENCIBLE", Color(0.5, 0.8, 1, 1), 24, Vector2(0, -50))

func on_death():
	print("   💀 PlayerEffects.on_death() llamado")
	Engine.time_scale = death_slowmo_factor
	_create_death_overlay()
	show_death_message("YOU DIED")
	
	# Ocultar UI del jugador para más realismo
	var player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if player_ui:
		player_ui.hide()
		print("      ✅ PlayerUI ocultada")

func show_death_message(text: String):
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", death_message_font_size)
	label.add_theme_color_override("font_color", death_message_color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 4)
	label.add_theme_constant_override("shadow_offset_y", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.z_index = 100
	
	var viewport = get_viewport()
	if viewport:
		var viewport_size = viewport.get_visible_rect().size
		label.position = Vector2(viewport_size.x / 2 - 300, viewport_size.y / 2 - 100)
		label.size = Vector2(600, 100)
	
	get_tree().current_scene.add_child(label)
	
	var tween = create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 0.3)
	tween.tween_interval(2.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)

func _create_death_overlay():
	var overlay = ColorRect.new()
	overlay.color = Color(0.8, 0, 0, 0)
	overlay.size = get_viewport().get_visible_rect().size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 99
	
	get_tree().current_scene.add_child(overlay)
	
	var death_tween = create_tween()  # 🔥 CAMBIADO: death_tween en lugar de tween
	death_tween.set_parallel(true)
	death_tween.tween_property(overlay, "color", Color(0.8, 0, 0, 0.5), 0.1)
	death_tween.tween_property(overlay, "color", Color(0.8, 0, 0, 0), 0.3)
	death_tween.tween_property(overlay, "color", Color(0.8, 0, 0, 0.3), 0.1)
	death_tween.tween_property(overlay, "color", Color(0.8, 0, 0, 0), 0.5)
	death_tween.tween_callback(overlay.queue_free)

func on_heal(amount: int):
	print("💚 [PlayerEffects] on_heal INICIADO con cantidad: ", amount)
	
	# Número flotante verde
	_create_floating_number("+" + str(amount), heal_number_color, damage_number_size)
	
	# 🔥 NOTIFICAR A LA UI
	var player_ui = _get_player_ui()
	if player_ui and player_ui.has_method("show_healing_from_effects"):
		print("   📢 Notificando a PlayerUI sobre curación: ", amount)
		player_ui.show_healing_from_effects(amount)
	else:
		print("   ❌ PlayerUI no disponible")
	
func on_money_gained(amount: int):
	_create_floating_number("+$" + str(amount), money_number_color, damage_number_size, Vector2(0, -30))

func on_money_lost(amount: int):
	_create_floating_number("-$" + str(amount), money_number_color, damage_number_size, Vector2(0, -30))

func on_respawn():
	print("   🔄 PlayerEffects.on_respawn() llamado")
	Engine.time_scale = 1.0
	_create_respawn_flash()
	show_respawn_message()
	
	# Mostrar UI del jugador de nuevo (si estaba oculta)
	var player_ui = get_tree().get_first_node_in_group("PlayerUI")
	if player_ui:
		player_ui.show()
		print("      ✅ PlayerUI mostrada")

func _create_respawn_flash():
	var overlay = ColorRect.new()
	overlay.color = Color(1, 1, 1, 0)
	overlay.size = get_viewport().get_visible_rect().size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 98
	
	get_tree().current_scene.add_child(overlay)
	
	var respawn_tween = create_tween()  # 🔥 CAMBIADO: respawn_tween en lugar de tween
	respawn_tween.tween_property(overlay, "color", Color(1, 1, 1, 0.8), 0.1)
	respawn_tween.tween_property(overlay, "color", Color(1, 1, 1, 0), 0.3)
	respawn_tween.tween_callback(overlay.queue_free)

func show_respawn_message():
	_create_floating_number("RESPAWN", Color(0.3, 1, 0.3, 1), 48, Vector2(0, -100))

func on_experience_gained(amount: int):
	_create_floating_number("+" + str(amount) + " EXP", Color(0, 1, 1, 1), 24, Vector2(0, -60))

func on_level_up(new_level: int):
	_create_floating_number("¡NIVEL " + str(new_level) + "!", Color(1, 1, 0, 1), 48, Vector2(0, -80))

func _create_floating_number(
	text: String, 
	color: Color, 
	font_size: int, 
	offset: Vector2 = Vector2.ZERO
):
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	var viewport = get_viewport()
	if viewport:
		var viewport_size = viewport.get_visible_rect().size
		label.position = Vector2(
			viewport_size.x / 2 - 100 + offset.x,
			viewport_size.y / 2 + offset.y
		)
		label.size = Vector2(200, 50)
	
	get_tree().current_scene.add_child(label)
	
	var label_tween = create_tween()  # 🔥 CAMBIADO: label_tween en lugar de tween
	label_tween.set_parallel(true)
	label_tween.tween_property(label, "position", label.position + Vector2(0, -100), 1.5)
	label_tween.tween_property(label, "modulate:a", 0, 1.5)
	label_tween.tween_callback(label.queue_free)

func clear_all_effects():
	Engine.time_scale = 1.0

func _show_blood_effect():
	# Crear un overlay rojo que aparece y desaparece rápidamente
	var overlay = ColorRect.new()
	overlay.color = Color(0.8, 0, 0, 0)
	overlay.size = get_viewport().get_visible_rect().size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 95
	
	get_tree().current_scene.add_child(overlay)
	
	var blood_tween = create_tween()  # 🔥 CAMBIADO: blood_tween en lugar de tween
	blood_tween.set_parallel(true)
	blood_tween.tween_property(overlay, "color", Color(0.8, 0, 0, 0.4), 0.05)
	blood_tween.tween_property(overlay, "color", Color(0.8, 0, 0, 0), 0.3)
	blood_tween.tween_callback(overlay.queue_free)

func _play_hurt_sound():
	if AudioManager and AudioManager.has_method("play_sound"):
		AudioManager.play_sound("hurt")

func _get_player_ui():
	"""Obtiene la UI del jugador de manera robusta"""
	# Primero intentar por grupo
	var ui = get_tree().get_first_node_in_group("PlayerUI")
	if ui:
		return ui
	
	# Si no, intentar por clase_name
	ui = get_tree().get_first_node_in_group("player_ui")
	if ui:
		return ui
	
	# Si no, buscar por nombre en la escena
	ui = get_tree().root.find_child("PlayerUI", true, false)
	if ui:
		return ui
	
	# Último recurso: buscarlo como hijo del jugador
	if player:
		ui = player.get_node_or_null("PlayerUI")
		if ui:
			return ui
	
	print("   ❌ No se pudo encontrar PlayerUI en ninguna parte")
	return null
