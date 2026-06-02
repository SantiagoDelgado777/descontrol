extends CanvasLayer

# Singleton
static var instance: DialogueSystem

# Señales
signal dialogue_started(dialogue_id: String)
signal dialogue_ended(dialogue_id: String)

# Configuración
@export var text_speed: float = 0.05
@export var auto_advance_delay: float = 2.0

# Nodos
@onready var dialogue_container = $DialogueContainer
@onready var character_name_label = $DialogueContainer/MarginContainer/VBoxContainer/CharacterName
@onready var dialogue_text = $DialogueContainer/MarginContainer/VBoxContainer/DialogueText
@onready var continue_indicator = $DialogueContainer/MarginContainer/VBoxContainer/ContinueIndicator

# Variables internas
var _dialogue_active: bool = false
var _current_dialogue: Array = []
var _current_line_index: int = 0
var _is_typing: bool = false
var _current_typing_tween: Tween
var _current_dialogue_id: String = ""
var _waiting_for_input: bool = false

# Base de datos de diálogos
var _dialogues: Dictionary = {
	"fps_intro": [
		{
			"character": "Comandante",
			"text": "Soldado, necesitamos que recolectes ingredientes para la cocina.",
			"auto_advance": false
		},
		{
			"character": "Jugador", 
			"text": "Entendido, comandante. ¿Dónde debo buscar los ingredientes?",
			"auto_advance": false
		},
		{
			"character": "Comandante",
			"text": "Revisa las zonas de combate. Los enemigos sueltan ingredientes cuando los derrotas.",
			"auto_advance": true
		}
	],
	"fps_mission_complete": [
		{
			"character": "Comandante", 
			"text": "¡Excelente trabajo! Has recolectado ingredientes. Dirígete a la cocina.",
			"auto_advance": true
		}
	],
	"cocina_intro": [
		{
			"character": "Chef",
			"text": "¡Bienvenido a la cocina! Prepara platillos con los ingredientes.",
			"auto_advance": true
		}
	]
}

func _ready():
	# Configurar singleton
	if instance:
		queue_free()
		return
	instance = self
	
	# Configurar para estar por encima de todo
	layer = 100
	
	# Configurar tema básico
	setup_basic_theme()
	
	_hide_dialogue_immediate()
	
	print("✅ Sistema de diálogos inicializado con UI")

func setup_basic_theme():
	"""Configurar tema básico para la UI"""
	if dialogue_container:
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0.8)
		style.border_color = Color.GOLD
		style.border_width_bottom = 2
		style.border_width_left = 2
		style.border_width_right = 2
		style.border_width_top = 2
		style.corner_radius_top_left = 10
		style.corner_radius_top_right = 10
		style.corner_radius_bottom_right = 10
		style.corner_radius_bottom_left = 10
		dialogue_container.add_theme_stylebox_override("panel", style)
	
	if character_name_label:
		character_name_label.add_theme_font_size_override("font_size", 24)
		character_name_label.add_theme_color_override("font_color", Color.GOLD)
	
	if dialogue_text:
		dialogue_text.add_theme_font_size_override("font_size", 20)
		dialogue_text.add_theme_color_override("font_color", Color.WHITE)

# ========== FUNCIONES PÚBLICAS ESTÁTICAS ==========

static func show_dialogue_by_id(dialogue_id: String) -> void:
	"""Mostrar diálogo por ID"""
	if instance:
		instance._show_dialogue_by_id(dialogue_id)
	else:
		print("❌ DialogueSystem no disponible")

static func hide_dialogue() -> void:
	"""Ocultar diálogo"""
	if instance:
		instance._hide_dialogue()

# Propiedad estática para verificar estado
static var is_dialogue_active: bool:
	get:
		return instance and instance._dialogue_active

# ========== IMPLEMENTACIÓN INTERNA ==========

func _show_dialogue_by_id(dialogue_id: String):
	"""Mostrar diálogo por ID"""
	if _dialogue_active:
		print("⚠️ Diálogo ya activo, ignorando: ", dialogue_id)
		return
	
	if dialogue_id in _dialogues:
		_current_dialogue_id = dialogue_id
		_show_dialogue(_dialogues[dialogue_id].duplicate())
		print("💬 Mostrando diálogo: ", dialogue_id)
	else:
		print("❌ Diálogo no encontrado: ", dialogue_id)

func _show_dialogue(dialogue_data: Array):
	"""Mostrar diálogo con datos"""
	print("🎬 INICIANDO DIÁLOGO - Líneas: ", dialogue_data.size())
	
	_current_dialogue = dialogue_data
	_current_line_index = 0
	_dialogue_active = true
	
	# Pausar el juego
	get_tree().paused = true
	
	_show_dialogue_ui()
	_display_current_line()
	
	dialogue_started.emit(_current_dialogue_id)

func _hide_dialogue():
	"""Ocultar diálogo"""
	if not _dialogue_active:
		return
	
	_dialogue_active = false
	_waiting_for_input = false
	
	if _current_typing_tween and _current_typing_tween.is_valid():
		_current_typing_tween.kill()
	
	_hide_dialogue_immediate()
	
	# Reanudar el juego
	get_tree().paused = false
	
	print("💬 Diálogo finalizado: ", _current_dialogue_id)
	dialogue_ended.emit(_current_dialogue_id)

func _hide_dialogue_immediate():
	"""Ocultar diálogo inmediatamente"""
	if dialogue_container:
		dialogue_container.visible = false
	_dialogue_active = false
	_waiting_for_input = false
	_current_dialogue.clear()
	_current_line_index = 0
	_current_dialogue_id = ""

func _show_dialogue_ui():
	"""Mostrar la UI del diálogo"""
	if dialogue_container:
		dialogue_container.visible = true
		print("📱 UI de diálogo mostrada")

func _display_current_line():
	"""Mostrar la línea actual del diálogo"""
	if _current_line_index >= _current_dialogue.size():
		_hide_dialogue()
		return
	
	var line_data = _current_dialogue[_current_line_index]
	
	# Configurar nombre del personaje
	if character_name_label:
		var character = line_data.get("character", "")
		character_name_label.visible = !character.is_empty()
		character_name_label.text = character
		print("👤 Personaje: ", character)
	
	# Mostrar texto con efecto de escritura
	var text = line_data.get("text", "")
	if dialogue_text:
		_start_typing_effect(text)
	
	# Configurar continuación
	var auto_advance = line_data.get("auto_advance", false)
	if continue_indicator:
		continue_indicator.visible = not auto_advance
	
	print("📝 Mostrando línea ", _current_line_index + 1, "/", _current_dialogue.size(), " - Auto: ", auto_advance)
	
	if auto_advance:
		await get_tree().create_timer(auto_advance_delay).timeout
		_advance_dialogue()
	else:
		_waiting_for_input = true
		while _waiting_for_input:
			await get_tree().process_frame
		_advance_dialogue()

func _start_typing_effect(text: String):
	"""Iniciar efecto de escritura para el texto"""
	_is_typing = true
	
	if dialogue_text:
		dialogue_text.text = ""
	
	if continue_indicator:
		continue_indicator.visible = false
	
	if _current_typing_tween and _current_typing_tween.is_valid():
		_current_typing_tween.kill()
	
	_current_typing_tween = create_tween()
	var typing_time = text.length() * text_speed
	_current_typing_tween.tween_method(_update_dialogue_text, 0, text.length(), typing_time)
	
	await _current_typing_tween.finished
	
	_is_typing = false
	
	var line_data = _current_dialogue[_current_line_index]
	if continue_indicator and not line_data.get("auto_advance", false):
		continue_indicator.visible = true

func _update_dialogue_text(characters_typed: int):
	"""Actualizar texto durante el efecto de escritura"""
	var current_text = _current_dialogue[_current_line_index].get("text", "")
	if dialogue_text:
		dialogue_text.text = current_text.substr(0, characters_typed)

func _advance_dialogue():
	"""Avanzar a la siguiente línea del diálogo"""
	if _is_typing:
		# Completar texto inmediatamente
		if _current_typing_tween and _current_typing_tween.is_valid():
			_current_typing_tween.kill()
		var current_text = _current_dialogue[_current_line_index].get("text", "")
		if dialogue_text:
			dialogue_text.text = current_text
		_is_typing = false
		if continue_indicator:
			continue_indicator.visible = true
		return
	
	_current_line_index += 1
	_display_current_line()

func _input(event):
	"""Manejar entrada global para el diálogo"""
	if not _dialogue_active or not _waiting_for_input:
		return
	
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ENTER, KEY_SPACE, KEY_E:
				print("🚀 Avanzando diálogo")
				_waiting_for_input = false
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				print("⏹️ Saltando diálogo")
				_hide_dialogue()
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		print("🖱️ Avanzando diálogo")
		_waiting_for_input = false
		get_viewport().set_input_as_handled()
