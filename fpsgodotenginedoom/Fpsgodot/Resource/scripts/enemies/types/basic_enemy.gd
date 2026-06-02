extends BaseEnemy
class_name BasicEnemy

func _ready():
	add_to_group("Enemy")
	add_to_group("Enemigo")
	enemy_type = "basic"
	super._ready()

func setup_components() -> void:
	super.setup_components()
	
	if movement_component:
		movement_component.speed = enemy_stats.speed * 1

# Método para obtener nombre (puede ser sobrescrito)
func get_enemy_name() -> String:
	return "Enemigo Básico"
