extends CanvasLayer
#class_name ConfirmationDialog

# Señales
signal confirmed
signal cancelled

# Referencias
@onready var panel = $Panel
@onready var animation_player = $AnimationPlayer
@onready var message_label = $Panel/MarginContainer/VBoxContainer/MessageLabel
@onready var confirm_button = $Panel/MarginContainer/VBoxContainer/HBoxContainer/ConfirmButton
@onready var cancel_button = $Panel/MarginContainer/VBoxContainer/HBoxContainer/CancelButton

# Estado
var is_active: bool = false

func _ready():
	# Conectar botones
	confirm_button.pressed.connect(_on_confirm_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)
	
	# Configurar focus
	confirm_button.focus_mode = Control.FOCUS_ALL
	cancel_button.focus_mode = Control.FOCUS_ALL
	
	# Ocultar inicialmente
	hide()

# ========== FUNCIONES PÚBLICAS ==========

func show_dialog(message: String = "¿Estás seguro?", confirm_text: String = "Confirmar", cancel_text: String = "Cancelar"):
	"""Muestra el diálogo de confirmación"""
	message_label.text = message
	confirm_button.text = confirm_text
	cancel_button.text = cancel_text
	
	show()
	
	# Animación de entrada (si existe)
	if animation_player and animation_player.has_animation("appear"):
		animation_player.play("appear")
	else:
		# Fallback: efecto de fade manual
		panel.modulate = Color(1, 1, 1, 0)
		var tween = create_tween()
		tween.tween_property(panel, "modulate", Color(1, 1, 1, 1), 0.3)
	
	# Pausar el juego (opcional)
	get_tree().paused = true
	
	# Configurar focus
	cancel_button.grab_focus()
	
	is_active = true

func hide_dialog():
	"""Oculta el diálogo"""
	# Animación de salida (si existe)
	if animation_player and animation_player.has_animation("disappear"):
		animation_player.play("disappear")
		await animation_player.animation_finished
	else:
		# Fallback: efecto de fade manual
		var tween = create_tween()
		tween.tween_property(panel, "modulate", Color(1, 1, 1, 0), 0.2)
		await tween.finished
	
	hide()
	
	# Reanudar el juego
	get_tree().paused = false
	
	is_active = false

func set_text(message: String, confirm_text: String = "", cancel_text: String = ""):
	"""Cambia los textos del diálogo"""
	message_label.text = message
	if confirm_text != "":
		confirm_button.text = confirm_text
	if cancel_text != "":
		cancel_button.text = cancel_text

func set_danger_style():
	"""Aplica estilo de peligro (rojo para confirmar)"""
	confirm_button.add_theme_color_override("font_color", Color.RED)
	confirm_button.add_theme_color_override("font_hover_color", Color(1, 0.5, 0.5))

func set_warning_style():
	"""Aplica estilo de advertencia (amarillo)"""
	confirm_button.add_theme_color_override("font_color", Color.YELLOW)
	confirm_button.add_theme_color_override("font_hover_color", Color(1, 1, 0.5))

func set_normal_style():
	"""Restablece el estilo normal"""
	confirm_button.remove_theme_color_override("font_color")
	confirm_button.remove_theme_color_override("font_hover_color")

# ========== MANEJADORES DE SEÑALES ==========

func _on_confirm_pressed():
	confirmed.emit()
	hide_dialog()

func _on_cancel_pressed():
	cancelled.emit()
	hide_dialog()

func _input(event):
	if not is_active:
		return
	
	# Cerrar con ESC
	if event.is_action_pressed("ui_cancel"):
		_on_cancel_pressed()
	
	# Confirmar con Enter (si el confirm button tiene focus)
	if event.is_action_pressed("ui_accept") and confirm_button.has_focus():
		_on_confirm_pressed()

# ========== USOS ESPECÍFICOS PREDEFINIDOS ==========

func show_delete_confirmation():
	"""Diálogo específico para eliminar partidas"""
	set_text(
		"¿Eliminar esta partida guardada?\nEsta acción no se puede deshacer.",
		"Eliminar", 
		"Cancelar"
	)
	set_danger_style()
	show_dialog()

func show_exit_confirmation():
	"""Diálogo específico para salir del juego"""
	set_text(
		"¿Salir del juego?\nEl progreso no guardado se perderá.",
		"Salir",
		"Continuar"
	)
	set_warning_style()
	show_dialog()

func show_overwrite_confirmation():
	"""Diálogo para sobrescribir partida"""
	set_text(
		"Ya existe una partida en este slot.\n¿Sobrescribir?",
		"Sobrescribir",
		"Cancelar"
	)
	set_warning_style()
	show_dialog()
