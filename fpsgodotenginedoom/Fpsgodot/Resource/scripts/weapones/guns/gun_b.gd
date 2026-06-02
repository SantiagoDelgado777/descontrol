extends RigidBody3D

# PROPiedad OBLIGATORIA para que funcione el sistema
@export var weapon_type: String = "gun_b"

func _ready() -> void:
	# Añadir automáticamente al grupo Weapon
	add_to_group("Weapon")
	
	# Configurar propiedades físicas
	freeze = true
	collision_layer = 2
	collision_mask = 1
	
	print("Arma creada - Tipo: ", weapon_type)

# Método opcional para obtener el tipo
func get_weapon_type() -> String:
	return weapon_type
