extends BaseEnemy
class_name CommanderEnemy

var command_cooldown: float = 12.0
var last_command_time: float = 0.0
var buff_range: float = 20.0

func _ready():
	enemy_type = "commander"
	super._ready()

func setup_components() -> void:
	super.setup_components()
	if enemy_stats:
		command_cooldown = enemy_stats.get_stat("command_cooldown", 12.0)
		buff_range = enemy_stats.get_stat("buff_range", 20.0)

func setup_behaviors() -> void:
	super.setup_behaviors()

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	
	var current_time = Time.get_ticks_msec() / 1000.0
	
	if current_time - last_command_time >= command_cooldown:
		change_behavior("command")
		last_command_time = current_time
		return
	
	super._physics_process(delta)

func get_enemy_type() -> String:
	return "commander"
