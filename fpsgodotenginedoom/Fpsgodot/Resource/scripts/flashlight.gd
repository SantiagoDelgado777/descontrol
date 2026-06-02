extends SpotLight3D

var maxEnergy : float = 3.0
var encendida = true

@onready var flashlight = $"."
@onready var audio_3d_flashlight: AudioStreamPlayer3D = $Audio3D_Flashlight

#const FLASHLIGHT_CLICK_SOUND = preload("res://Resource/assets/sounds/luz.wav")

func _ready():
	flashlight.light_energy = 3
	


func _process(delta: float) -> void:
	
	if Input.is_action_just_pressed("linterna"):
		if encendida:
			flashlight.light_energy = 0
			encendida = false
			#audio_3d_flashlight.stream= FLASHLIGHT_CLICK_SOUND
			audio_3d_flashlight.play()
		else:
			flashlight.light_energy = maxEnergy
			encendida = true
			#audio_3d_flashlight.stream = FLASHLIGHT_CLICK_SOUND
			audio_3d_flashlight.play()
