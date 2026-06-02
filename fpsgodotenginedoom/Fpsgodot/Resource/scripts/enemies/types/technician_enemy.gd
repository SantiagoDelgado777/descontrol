extends BaseEnemy
class_name TechnicianEnemy

var turret_cooldown: float = 5.0  # Reducido
var last_turret_time: float = -10.0  # ⭐ Inicializado en negativo
var max_turrets: int = 3  # Aumentado a 3
var active_turrets: Array = []
var buff_cooldown: float = 10.0
var last_buff_time: float = 0.0

func _ready():
	enemy_type = "technician"
	super._ready()
	print("🔧 [TechnicianEnemy] _ready() - max_turrets=", max_turrets)

func setup_components():
	super.setup_components()
	
	# VALORES POR DEFECTO FUERTES
	turret_cooldown = 5.0   # Segundos entre torretas
	max_turrets = 3         # Máximo de torretas activas
	buff_cooldown = 10.0    # Cooldown del buff
	
	# Sobrescribir solo si enemy_stats tiene estos valores
	if enemy_stats:
		# Usar get_stat con valores por defecto explícitos
		var stat_turret_cooldown = enemy_stats.get_stat("turret_cooldown", -1)
		if stat_turret_cooldown > 0:
			turret_cooldown = stat_turret_cooldown
		
		var stat_max_turrets = enemy_stats.get_stat("max_turrets", -1)
		if stat_max_turrets > 0:
			max_turrets = stat_max_turrets
		
		var stat_buff_cooldown = enemy_stats.get_stat("buff_cooldown", -1)
		if stat_buff_cooldown > 0:
			buff_cooldown = stat_buff_cooldown
	
	print("📊 [TechnicianEnemy] CONFIGURACIÓN FINAL:")
	print("   turret_cooldown=", turret_cooldown)
	print("   max_turrets=", max_turrets)
	print("   buff_cooldown=", buff_cooldown)
	
func setup_behaviors():
	super.setup_behaviors()
	
	var technician_chase = TechnicianChaseBehavior.new()
	technician_chase.initialize(self)
	technician_chase.turret_cooldown = turret_cooldown
	technician_chase.max_turrets = max_turrets
	technician_chase.buff_cooldown = buff_cooldown
	behaviors["chase"] = technician_chase
	
	print("✅ [TechnicianEnemy] Behaviors configurados con max_turrets=", max_turrets)

func get_enemy_name() -> String:
	return "Técnico"

func get_enemy_type() -> String:
	return "technician"

func add_active_turret(turret):
	if not has_meta("active_turrets"):
		set_meta("active_turrets", [])
	var turrets = get_meta("active_turrets")
	turrets.append(turret)
	set_meta("active_turrets", turrets)
	# También actualizar en el behavior
	if behaviors.has("chase") and behaviors["chase"] is TechnicianChaseBehavior:
		behaviors["chase"].active_turrets = turrets
	print("📝 [Technician] Torreta añadida. Total: ", turrets.size())

func remove_active_turret(turret):
	if has_meta("active_turrets"):
		var turrets = get_meta("active_turrets")
		turrets.erase(turret)
		set_meta("active_turrets", turrets)
		if behaviors.has("chase") and behaviors["chase"] is TechnicianChaseBehavior:
			behaviors["chase"].active_turrets = turrets

# DEBUG: Forzar colocación con tecla
func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_T:
			print("🔧 [DEBUG] Forzando colocación de torreta con tecla T")
			change_behavior("placing_turret")
		elif event.keycode == KEY_Y:
			print("📊 [DEBUG] Estado actual:")
			print("   max_turrets=", max_turrets)
			print("   active_turrets=", active_turrets.size())
			if has_meta("active_turrets"):
				print("   meta_turrets=", get_meta("active_turrets").size())
