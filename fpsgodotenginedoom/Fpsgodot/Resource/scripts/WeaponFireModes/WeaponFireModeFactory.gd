# WeaponFireModeFactory.gd
class_name WeaponFireModeFactory
extends RefCounted

static func create_fire_mode(weapon_data: Dictionary, manager: Node) -> WeaponFireMode:
	var weapon_type = weapon_data.get("weapon_type", -1)
	var weapon_name = weapon_data.get("name", "Desconocida")
	
	print("🏭 WeaponFireModeFactory: Creando modo para ", weapon_name, " (tipo: ", weapon_type, ")")
	
	# 🔥 PRIMERO: Verificar si es lanza torretas
	if weapon_data.get("is_turret_launcher", false) or weapon_type == 12:
		print("   📋 Creando TurretLauncherFireMode")
		var mode = TurretLauncherFireMode.new()
		mode.initialize(manager, weapon_data)
		return mode
	
	# 🔥 Segundo: Escopeta (weapon_type = 4)
	if weapon_type == 4:
		print("   📋 Creando ShotgunFireMode")
		var mode = ShotgunFireMode.new()
		mode.initialize(manager, weapon_data)
		return mode
	
	# 🔥 Para TODO lo demás, usar StandardFireMode
	print("   📋 Creando StandardFireMode")
	var mode = StandardFireMode.new()
	mode.initialize(manager, weapon_data)
	return mode
