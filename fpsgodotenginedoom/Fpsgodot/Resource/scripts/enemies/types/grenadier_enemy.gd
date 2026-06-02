extends BaseEnemy
class_name GrenadierEnemy

var grenade_cooldown: float = 4.0
var last_grenade_time: float = 0.0

func _ready():
	super._ready()
	enemy_type = "grenadier"
	super._ready()
	if enemy_stats:
		grenade_cooldown = enemy_stats.get_stat("grenade_cooldown", 4.0)

func setup_behaviors():
	super.setup_behaviors()
	
	var grenadier_chase = GrenadierChaseBehavior.new()
	grenadier_chase.initialize(self)
	grenadier_chase.grenade_cooldown = grenade_cooldown
	behaviors["chase"] = grenadier_chase

func get_enemy_type() -> String:
	return "grenadier"
