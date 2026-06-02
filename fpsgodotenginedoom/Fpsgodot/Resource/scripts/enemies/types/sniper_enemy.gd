extends BaseEnemy
class_name SniperEnemy

var preferred_distance: float = 20.0
var aim_time: float = 1.5

func _ready():
	enemy_type= "sniper"
	super._ready()
	
	if enemy_stats:
		preferred_distance = enemy_stats.get_stat("preferred_distance", 20.0)
		aim_time = enemy_stats.get_stat("aim_time", 1.5)

func setup_behaviors():
	super.setup_behaviors()
	
	# 🔥 Reemplazar chase behavior con versión específica del sniper
	var sniper_chase = SniperChaseBehavior.new()
	sniper_chase.initialize(self)
	sniper_chase.preferred_distance = preferred_distance
	sniper_chase.aim_time = aim_time
	behaviors["chase"] = sniper_chase

func spawn_muzzle_flash():
	var flash = OmniLight3D.new()
	flash.light_color = Color(1, 0.8, 0.3)
	flash.omni_range = 3.0
	flash.light_energy = 2.0
	flash.position = Vector3(0, 1, -1)
	
	add_child(flash)
	
	var tween = create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.1)
	tween.tween_callback(flash.queue_free)
