extends Node3D

@export var level_number = 1

func _ready():
	# Asegurar que el nivel tenga un nombre identificable
	name = "level_%d" % level_number
	print("Escena nivel ", level_number, " cargada")
	
	# Opcional: iniciar el nivel manualmente si el GameManager no lo hace
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if not gm.timer_running:
			gm.start_level(level_number)
