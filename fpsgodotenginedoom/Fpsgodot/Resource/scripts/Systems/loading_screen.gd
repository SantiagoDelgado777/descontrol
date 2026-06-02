# loading_screen.gd - TU VERSIÓN (MEJOR)
extends CanvasLayer

@onready var progress_bar = $MarginContainer/VBoxContainer/ProgressBar
@onready var status_label = $MarginContainer/VBoxContainer/StatusLabel
@onready var loading_animation = $MarginContainer/VBoxContainer/LoadingAnimation

var current_progress: float = 0.0
var current_status: String = ""
var is_loading_complete: bool = false

func _ready():
	progress_bar.value = 0
	status_label.text = "Inicializando..."
	visible = true

func update_progress(progress: float, status: String = ""):
	current_progress = clamp(progress, 0.0, 1.0)
	progress_bar.value = current_progress * 100
	
	if not status.is_empty():
		current_status = status
		status_label.text = status
	
	print("📊 Loading: ", int(current_progress * 100), "% - ", status)

func complete_loading():
	is_loading_complete = true
	update_progress(1.0, "¡Completado!")
	
	await get_tree().create_timer(0.3).timeout
	hide()
	queue_free()
