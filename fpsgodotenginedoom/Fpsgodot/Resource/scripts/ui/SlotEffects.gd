extends Node
class_name SlotEffects

# Referencias a los nodos que vamos a animar
var slot_node: Control
var background: ColorRect
var outline_rect: ReferenceRect
var icon_label: Label

# Tweens para animaciones
var hover_tween: Tween
var click_tween: Tween
var flash_tween: Tween

func setup(slot: Control, bg: ColorRect, outline: ReferenceRect, icon: Label):
	"""Configura las referencias necesarias para las animaciones"""
	slot_node = slot
	background = bg
	outline_rect = outline
	icon_label = icon

func play_hover_enter():
	"""Animación al entrar el mouse"""
	if hover_tween and hover_tween.is_running():
		hover_tween.kill()
	
	hover_tween = slot_node.create_tween()
	hover_tween.set_parallel(true)
	hover_tween.tween_property(slot_node, "scale", Vector2(1.1, 1.1), 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	
	if outline_rect:
		outline_rect.visible = true
		hover_tween.tween_property(outline_rect, "border_color", Color(1, 1, 1, 1), 0.1)
	
	slot_node.z_index = 1

func play_hover_exit():
	"""Animación al salir el mouse"""
	if hover_tween and hover_tween.is_running():
		hover_tween.kill()
	
	hover_tween = slot_node.create_tween()
	hover_tween.set_parallel(true)
	hover_tween.tween_property(slot_node, "scale", Vector2(1.0, 1.0), 0.1).set_ease(Tween.EASE_OUT)
	
	if outline_rect:
		hover_tween.tween_property(outline_rect, "border_color", Color(1, 1, 1, 0), 0.1)
	
	# Desactivar contorno después de la animación
	await slot_node.get_tree().create_timer(0.1).timeout
	if outline_rect and not slot_node.is_hovered():
		outline_rect.visible = false
		slot_node.z_index = 0

func play_click_down():
	"""Animación al presionar el botón"""
	if click_tween and click_tween.is_running():
		click_tween.kill()
	
	click_tween = slot_node.create_tween()
	click_tween.set_parallel(true)
	click_tween.tween_property(slot_node, "scale", Vector2(0.95, 0.95), 0.05)
	
	if background:
		click_tween.tween_property(background, "color", Color(1, 1, 1, 0.8), 0.05)
	
	# Efecto de flash blanco
	_create_white_flash()

func play_click_up():
	"""Animación al soltar el botón"""
	if click_tween and click_tween.is_running():
		click_tween.kill()
	
	click_tween = slot_node.create_tween()
	click_tween.set_parallel(true)
	click_tween.tween_property(slot_node, "scale", Vector2(1.1, 1.1) if slot_node.is_hovered() else Vector2(1.0, 1.0), 0.1)
	
	if background:
		click_tween.tween_property(background, "color", _get_normal_color(), 0.1)

func play_click_press():
	"""Animación adicional al hacer clic completo"""
	if click_tween and click_tween.is_running():
		click_tween.kill()
	
	click_tween = slot_node.create_tween()
	click_tween.set_parallel(true)
	click_tween.tween_property(slot_node, "position", Vector2(randf_range(-2, 2), randf_range(-2, 2)), 0.02)
	click_tween.tween_property(slot_node, "position", Vector2.ZERO, 0.05).set_delay(0.02)
	
	# Efecto de modulate
	slot_node.modulate = Color(1, 1, 1, 0.8)
	await slot_node.get_tree().create_timer(0.05).timeout
	slot_node.modulate = Color.WHITE

func play_use_animation():
	"""Animación cuando se usa un item"""
	var use_tween = slot_node.create_tween()
	use_tween.set_parallel(true)
	use_tween.tween_property(slot_node, "scale", Vector2(1.2, 1.2), 0.1)
	use_tween.tween_property(slot_node, "modulate", Color(1, 1, 0.5, 1), 0.1)
	use_tween.tween_property(slot_node, "scale", Vector2.ONE, 0.1).set_delay(0.1)
	use_tween.tween_property(slot_node, "modulate", Color.WHITE, 0.1).set_delay(0.1)

func play_equip_animation():
	"""Animación cuando se equipa un arma"""
	var equip_tween = slot_node.create_tween()
	equip_tween.set_parallel(true)
	equip_tween.tween_property(slot_node, "scale", Vector2(1.1, 1.1), 0.1)
	equip_tween.tween_property(slot_node, "modulate", Color(1, 1, 0.5, 1), 0.1)
	equip_tween.tween_property(slot_node, "scale", Vector2.ONE, 0.1).set_delay(0.1)
	equip_tween.tween_property(slot_node, "modulate", Color.WHITE, 0.1).set_delay(0.1)

func _create_white_flash():
	"""Crea un flash blanco temporal"""
	var white_flash = ColorRect.new()
	white_flash.color = Color(1, 1, 1, 0.5)
	white_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	white_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_node.add_child(white_flash)
	
	if flash_tween and flash_tween.is_running():
		flash_tween.kill()
	
	flash_tween = slot_node.create_tween()
	flash_tween.tween_property(white_flash, "modulate", Color(1, 1, 1, 0), 0.1)
	flash_tween.tween_callback(func(): 
		if is_instance_valid(white_flash):
			white_flash.queue_free()
	)

func _get_normal_color() -> Color:
	"""Obtiene el color normal del slot según su tipo"""
	if not slot_node or not slot_node.has_method("get_normal_color"):
		return Color(0.25, 0.25, 0.25, 1)
	
	if slot_node.has_method("_get_normal_color"):
		return slot_node._get_normal_color()
	
	return Color(0.25, 0.25, 0.25, 1)
