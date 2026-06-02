extends Node3D
@onready var MUZZ = $GPUParticles3D
func _ready() -> void:
	MUZZ.restart()
