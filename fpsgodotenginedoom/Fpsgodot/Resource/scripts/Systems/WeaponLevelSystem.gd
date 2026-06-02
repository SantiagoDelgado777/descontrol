extends Node
class_name WeaponLevelSystem

# Señales optimizadas
signal weapon_level_up(weapon_id: int, new_level: int)
signal weapon_experience_gained(weapon_id: int, exp_gained: int)

# Configuración balanceada
const BASE_EXP_REQUIRED: int = 100
const EXP_GROWTH_RATE: float = 1.3  # Más suave
const MAX_LEVEL: int = 50

# Datos de niveles por arma
var weapon_data: Dictionary = {}  # weapon_id -> WeaponData
var _initialized: bool = false

class WeaponData:
	var level: int = 1
	var experience: int = 0
	var required_exp: int = BASE_EXP_REQUIRED
	var total_experience: int = 0
	var damage_bonus: int = 0
	var unlock_date: int
	
	func _init():
		unlock_date = Time.get_unix_time_from_system()
		update_required_exp()
	
	func update_required_exp():
		required_exp = int(BASE_EXP_REQUIRED * pow(level, EXP_GROWTH_RATE))
	
	func add_experience(exp_amount: int) -> bool:
		experience += exp_amount
		total_experience += exp_amount
		
		if experience >= required_exp and level < MAX_LEVEL:
			level_up()
			return true
		return false
	
	func level_up():
		var old_level = level
		level += 1
		damage_bonus = calculate_damage_bonus()
		experience = 0
		update_required_exp()
		print("🎉 Nivel UP! ", old_level, " -> ", level)
	
	func calculate_damage_bonus() -> int:
		# Escalado no lineal: más bonus en niveles bajos
		return int(level * 1.5 + pow(level, 1.2))
	
	func get_progress() -> float:
		return float(experience) / required_exp
	
	func get_stats() -> Dictionary:
		return {
			"level": level,
			"experience": experience,
			"required_exp": required_exp,
			"damage_bonus": damage_bonus,
			"total_experience": total_experience,
			"progress": get_progress(),
			"unlock_date": unlock_date
		}

func _ready():
	print("✅ WeaponLevelSystem inicializado - Máximo nivel: ", MAX_LEVEL)
	
	if not is_in_group("WeaponLevelSystem"):
		add_to_group("WeaponLevelSystem")
		print("✅ WeaponLevelSystem añadido al grupo en _ready()")
	
	# Marcar como inicializado pero NO crear armas aquí
	_initialized = true
	
	call_deferred("verify_system_consistency")

# Inicialización robusta
func initialize_default_weapons():
	# No inicializar si ya hay armas con nivel > 1
	for weapon_id in weapon_data:
		if weapon_data[weapon_id].level > 1:
			print("⚠️ [WeaponLevelSystem] YA HAY ARMAS CON NIVEL > 1 - Omitiendo inicialización por defecto")
			return
	
	print("🎯 [WeaponLevelSystem] Inicializando armas predeterminadas...")
	
	var default_weapons = [3, 4, 5]
	var armas_inicializadas = 0
	
	for weapon_id in default_weapons:
		if not weapon_data.has(weapon_id):
			weapon_data[weapon_id] = WeaponData.new()
			armas_inicializadas += 1
			print("   ✅ Arma predeterminada añadida: ", weapon_id)
		else:
			print("   ⚠️ Arma ", weapon_id, " ya existe, omitiendo...")
	
	print("✅ Armadas predeterminadas inicializadas: ", armas_inicializadas, " de ", default_weapons.size())
	
	if weapon_data.is_empty():
		print("❌ CRÍTICO: No se pudo inicializar ninguna arma predeterminada")
		weapon_data[3] = WeaponData.new()
		print("   🔧 Arma de emergencia añadida: 3")

# Gestión de armas
func add_weapon(weapon_id: int) -> bool:
	if not weapon_data.has(weapon_id):
		weapon_data[weapon_id] = WeaponData.new()
		print("➕ Arma añadida: ", weapon_id)
		return true
	return false

func remove_weapon(weapon_id: int) -> bool:
	if weapon_data.has(weapon_id):
		weapon_data.erase(weapon_id)
		print("➖ Arma removida: ", weapon_id)
		return true
	return false

# Sistema de experiencia principal
func gain_weapon_experience(weapon_id: int, exp_amount: int) -> bool:
	if not weapon_data.has(weapon_id):
		print("❌ Arma no registrada: ", weapon_id)
		return false
	
	if exp_amount <= 0:
		print("⚠️ Experiencia no válida: ", exp_amount)
		return false
	
	var old_level = weapon_data[weapon_id].level
	
	# Aplicar experiencia
	var leveled_up = weapon_data[weapon_id].add_experience(exp_amount)
	
	# Emitir señal de experiencia ganada (siempre)
	weapon_experience_gained.emit(weapon_id, exp_amount)
	
	if leveled_up:
		var new_level = weapon_data[weapon_id].level
		weapon_level_up.emit(weapon_id, new_level)
		print("🎉 ¡Nivel UP! Arma ", weapon_id, " ahora es nivel ", new_level)
	
	return leveled_up

func add_experience(weapon_id: int, exp_amount: int) -> bool:
	print("🎯 [WeaponLevelSystem] add_experience INICIADO - Arma: ", weapon_id, " +EXP: ", exp_amount)
	
	if exp_amount <= 0:
		print("❌ [WeaponLevelSystem] Experiencia inválida: ", exp_amount)
		return false
	
	if not weapon_data.has(weapon_id):
		print("📝 [WeaponLevelSystem] Arma no registrada, creando: ", weapon_id)
		add_weapon(weapon_id)
	
	if not weapon_data.has(weapon_id) or weapon_data[weapon_id] == null:
		print("❌ [WeaponLevelSystem] ERROR: No se pudo crear/obtener arma ", weapon_id)
		return false
	
	var weapon = weapon_data[weapon_id]
	var old_level = weapon.level
	
	print("🔍 [WeaponLevelSystem] ANTES - Nivel: ", old_level, " EXP: ", weapon.experience, "/", weapon.required_exp)
	
	weapon.experience += exp_amount
	weapon.total_experience += exp_amount
	
	var leveled_up = false
	
	while weapon.experience >= weapon.required_exp and weapon.level < MAX_LEVEL:
		weapon.level += 1
		weapon.experience -= weapon.required_exp
		weapon.update_required_exp()
		weapon.damage_bonus = weapon.calculate_damage_bonus()
		leveled_up = true
		print("🎉 [WeaponLevelSystem] ¡NIVEL SUBIDO! Arma ", weapon_id, " ahora nivel ", weapon.level)
		weapon_level_up.emit(weapon_id, weapon.level)
	
	weapon_experience_gained.emit(weapon_id, exp_amount)
	print("📢 [WeaponLevelSystem] EMITIÓ weapon_experience_gained para arma ", weapon_id)
	print("📊 [WeaponLevelSystem] RESULTADO FINAL - Nivel: ", weapon.level, " EXP: ", weapon.experience, "/", weapon.required_exp)
	
	return leveled_up

func get_weapon_damage(weapon_id: int, base_damage: int) -> int:
	if weapon_data.has(weapon_id):
		return base_damage + weapon_data[weapon_id].damage_bonus
	return base_damage

func get_weapon_level(weapon_id: int) -> int:
	if weapon_data.has(weapon_id):
		return weapon_data[weapon_id].level
	return 1

func get_weapon_experience(weapon_id: int) -> Dictionary:
	if weapon_data.has(weapon_id):
		return weapon_data[weapon_id].get_stats()
	
	return {
		"level": 1,
		"experience": 0,
		"required_exp": BASE_EXP_REQUIRED,
		"damage_bonus": 0,
		"total_experience": 0,
		"progress": 0.0,
		"unlock_date": Time.get_unix_time_from_system()
	}

# 🔥 FUNCIONES MEJORADAS PARA SISTEMA DE GUARDADO
func get_all_weapon_data() -> Dictionary:
	var save_dict = {}
	
	for weapon_id in weapon_data:
		if weapon_data[weapon_id] != null:
			var stats = weapon_data[weapon_id].get_stats()
			save_dict[str(weapon_id)] = stats
	
	return save_dict

func set_all_weapon_data(data: Dictionary):
	"""Carga todos los datos de armas desde un diccionario guardado - VERSIÓN MEJORADA"""
	print("💾 [WeaponLevelSystem] Iniciando carga de datos de armas...")
	
	# 🔥 PASO 1: Verificar si es una partida NUEVA o una CARGA
	var is_loading_game = false
	
	# Verificar si hay datos pendientes de carga (desde menú)
	if GLOBAL and GLOBAL.has_method("get_pending_load_data"):
		var pending = GLOBAL.get_pending_load_data()
		is_loading_game = not pending.is_empty()
	
	# Verificar si hay autosave
	if SaveSystem and SaveSystem.autosave_exists() and not is_loading_game:
		is_loading_game = true
	
	# 🔥 PASO 2: Si ya hay armas con progreso y es partida NUEVA, NO SOBRESCRIBIR
	var has_progress = false
	for weapon_id in weapon_data:
		if weapon_data[weapon_id] != null:
			if weapon_data[weapon_id].level > 1 or weapon_data[weapon_id].total_experience > 0:
				has_progress = true
				print("   🔍 Detectado progreso en arma ", weapon_id, ": Nvl ", 
					  weapon_data[weapon_id].level, " EXP Total ", weapon_data[weapon_id].total_experience)
				break
	
	# Si es partida NUEVA y ya hay progreso, PRESERVAR
	if not is_loading_game and has_progress and data.is_empty():
		print("⚠️ [WeaponLevelSystem] PARTIDA NUEVA con progreso - Preservando estado actual")
		print("   📊 Armadas actuales: ", weapon_data.keys())
		return
	
	# 🔥 PASO 3: Si los datos están vacíos, inicializar por defecto SOLO si no hay armas
	if data.is_empty():
		print("⚠️ [WeaponLevelSystem] Datos de armas vacíos")
		
		if weapon_data.is_empty():
			print("   📦 No hay armas en memoria - Inicializando por defecto")
			initialize_default_weapons()
		else:
			print("   ✅ Ya hay ", weapon_data.size(), " armas en memoria - Preservando")
			# Mostrar qué armas tenemos
			for weapon_id in weapon_data:
				var stats = weapon_data[weapon_id].get_stats()
				print("      🔫 Arma ", weapon_id, ": Nvl ", stats.level, 
					  " EXP ", stats.experience, "/", stats.required_exp)
		return
	
	print("📂 [WeaponLevelSystem] Datos recibidos para ", data.size(), " armas")
	
	# 🔥 DEBUG: Mostrar qué armas se están cargando
	for weapon_id_str in data:
		var stats = data[weapon_id_str]
		print("   - Arma ", weapon_id_str, ": Nvl ", stats.get("level", 1), 
			  " EXP ", stats.get("experience", 0), "/", stats.get("required_exp", 100))
	
	# 🔥 PASO 4: Preservar armas existentes que NO están en los datos guardados
	# (estas fueron recogidas en la sesión actual antes de la carga)
	var merged_data = data.duplicate()
	var armas_preservadas = 0
	
	for weapon_id in weapon_data:
		var weapon_id_str = str(weapon_id)
		if not merged_data.has(weapon_id_str):
			# Esta arma existe en el sistema actual pero no en los datos guardados
			print("   🔄 Preservando arma local ", weapon_id, " (no estaba en datos guardados)")
			var stats = weapon_data[weapon_id].get_stats()
			merged_data[weapon_id_str] = stats
			armas_preservadas += 1
	
	if armas_preservadas > 0:
		print("   ✅ Preservadas ", armas_preservadas, " armas locales")
	
	# 🔥 PASO 5: Cargar TODAS las armas del diccionario combinado
	var armas_a_cargar = []
	for weapon_id_str in merged_data:
		var weapon_id = int(weapon_id_str)
		armas_a_cargar.append(weapon_id)
	
	print("🎯 Armadas a cargar: ", armas_a_cargar)
	
	# Guardar una copia del sistema original por si algo falla
	var sistema_original = weapon_data.duplicate()
	
	# 🔥 PASO 6: NO limpiar weapon_data, sino actualizar/agregar
	# Comentamos esta línea para NO borrar lo existente
	# weapon_data.clear()
	
	var armas_cargadas_exitosamente = 0
	var armas_con_errores = 0
	var armas_actualizadas = 0
	var armas_nuevas = 0
	
	for weapon_id in armas_a_cargar:
		var weapon_id_str = str(weapon_id)
		var saved_data = merged_data[weapon_id_str]
		
		print("🔍 Procesando arma ID: ", weapon_id)
		
		if not is_valid_weapon_data(saved_data):
			print("   ❌ [WeaponLevelSystem] Datos inválidos para arma ", weapon_id, ", omitiendo...")
			armas_con_errores += 1
			continue
		
		# Verificar si el arma YA EXISTE en memoria
		var es_arma_existente = weapon_data.has(weapon_id) and weapon_data[weapon_id] != null
		var arma_existente = null
		var nivel_anterior = 0
		var exp_anterior = 0
		
		if es_arma_existente:
			arma_existente = weapon_data[weapon_id]
			nivel_anterior = arma_existente.level
			exp_anterior = arma_existente.total_experience
			print("   🔄 Arma existente encontrada - Nvl actual: ", nivel_anterior, 
				  " EXP Total: ", exp_anterior)
		else:
			print("   🆕 Arma nueva - Creando instancia")
			weapon_data[weapon_id] = WeaponData.new()
			armas_nuevas += 1
		
		var weapon_instance = weapon_data[weapon_id]
		
		# 🔥 PASO 7: Decidir si usar datos guardados o preservar progreso local
		var usar_datos_guardados = true
		var nivel_guardado = saved_data.get("level", 1)
		var exp_total_guardada = saved_data.get("total_experience", 0)
		
		if es_arma_existente and exp_total_guardada < exp_anterior:
			# El progreso LOCAL es mayor que el guardado - PRESERVAR LOCAL
			print("   ⚠️ Progreso local (", exp_anterior, ") > guardado (", exp_total_guardada, ")")
			print("   ✅ Preservando progreso local")
			usar_datos_guardados = false
			armas_preservadas += 1
		
		if usar_datos_guardados:
			# Cargar desde datos guardados
			weapon_instance.level = clamp(saved_data.get("level", 1), 1, MAX_LEVEL)
			weapon_instance.experience = max(saved_data.get("experience", 0), 0)
			weapon_instance.total_experience = max(saved_data.get("total_experience", 0), 0)
			weapon_instance.damage_bonus = saved_data.get("damage_bonus", 0)
			weapon_instance.unlock_date = saved_data.get("unlock_date", Time.get_unix_time_from_system())
			
			weapon_instance.update_required_exp()
			
			if es_arma_existente:
				armas_actualizadas += 1
				print("   📥 Actualizada desde guardado - Nvl ", weapon_instance.level, 
					  " EXP ", weapon_instance.experience, "/", weapon_instance.required_exp)
			else:
				print("   📥 Cargada nueva arma - Nvl ", weapon_instance.level)
		
		# Verificar integridad
		if verify_weapon_integrity(weapon_id, weapon_instance):
			armas_cargadas_exitosamente += 1
			if not es_arma_existente and usar_datos_guardados:
				print("✅ Arma ", weapon_id, " cargada - Nvl ", weapon_instance.level, 
					  " EXP ", weapon_instance.experience, "/", weapon_instance.required_exp)
		else:
			armas_con_errores += 1
			print("❌ [WeaponLevelSystem] Integridad fallida para arma ", weapon_id)
	
	# 🔥 PASO 8: Si todo falló, restaurar sistema original
	if weapon_data.is_empty() and not sistema_original.is_empty():
		print("🔄 [WeaponLevelSystem] ERROR CRÍTICO - Restaurando sistema original...")
		weapon_data = sistema_original
	
	# 🔥 PASO 9: Mostrar resumen detallado
	print("\n📊 [WeaponLevelSystem] RESUMEN DE CARGA:")
	print("   ✅ Armadas cargadas exitosamente: ", armas_cargadas_exitosamente)
	print("   🔄 Armadas actualizadas: ", armas_actualizadas)
	print("   🆕 Armadas nuevas: ", armas_nuevas)
	print("   💾 Armadas preservadas (progreso local): ", armas_preservadas)
	print("   ❌ Armadas con errores: ", armas_con_errores)
	print("   📦 Total en sistema: ", weapon_data.size())
	
	if weapon_data.is_empty():
		print("⚠️ [WeaponLevelSystem] No se cargaron armas válidas, inicializando por defecto...")
		initialize_default_weapons()
	
	print("\n🎯 [WeaponLevelSystem] ESTADO FINAL DEL SISTEMA:")
	for weapon_id in weapon_data:
		var stats = get_weapon_stats(weapon_id)
		var origen = "NUEVA" if weapon_id not in armas_a_cargar else "CARGADA"
		print("   🔫 Arma ", weapon_id, ": Nvl ", stats.level, 
			  " | EXP ", stats.experience, "/", stats.required_exp,
			  " | Daño +", stats.damage_bonus,
			  " | ", origen)
	
	print("✅ [WeaponLevelSystem] Carga de datos completada - ", weapon_data.size(), " armas listas\n")

# Consultas del sistema
func get_weapon_stats(weapon_id: int) -> Dictionary:
	print("🔍 [WeaponLevelSystem] get_weapon_stats llamado para arma: ", weapon_id)
	
	if weapon_data.has(weapon_id) and weapon_data[weapon_id] != null:
		var data = weapon_data[weapon_id]
		var stats = data.get_stats()
		print("✅ [WeaponLevelSystem] Stats REALES para arma ", weapon_id, ": ", stats)
		return stats
	else:
		print("❌ [WeaponLevelSystem] Arma no encontrada o instancia nula: ", weapon_id)
		print("   📊 Armadas actuales en sistema: ", weapon_data.keys())
		
		# 🔥 CAMBIADO: Ahora cualquier arma puede existir
		print("   🔧 Creando arma automáticamente: ", weapon_id)
		add_weapon(weapon_id)
		if weapon_data.has(weapon_id) and weapon_data[weapon_id] != null:
			var new_stats = weapon_data[weapon_id].get_stats()
			print("   ✅ Arma creada exitosamente: ", new_stats)
			return new_stats
	
	return {
		"level": 1,
		"experience": 0,
		"required_exp": BASE_EXP_REQUIRED,
		"damage_bonus": 0,
		"total_experience": 0,
		"progress": 0.0,
		"unlock_date": Time.get_unix_time_from_system()
	}

# 🔥 FUNCIONES DE EXISTENCIA DE ARMAS - AHORA TODAS PUEDEN EXISTIR
func _should_weapon_exist(weapon_id: int) -> bool:
	# 🔥 CAMBIADO: Ahora TODAS las armas pueden existir
	return true

func should_weapon_exist(weapon_id: int) -> bool:
	"""Determina si un arma debería existir - AHORA SIEMPRE TRUE"""
	# 🔥 CAMBIADO: Cualquier arma puede existir
	return true

func get_all_weapon_stats() -> Dictionary:
	var all_stats = {}
	for weapon_id in weapon_data:
		all_stats[weapon_id] = get_weapon_stats(weapon_id)
	return all_stats

func get_total_weapons() -> int:
	return weapon_data.size()

func get_highest_level_weapon() -> Dictionary:
	var highest_level = 0
	var best_weapon = -1
	
	for weapon_id in weapon_data:
		var level = weapon_data[weapon_id].level
		if level > highest_level:
			highest_level = level
			best_weapon = weapon_id
	
	return {"weapon_id": best_weapon, "level": highest_level}

# Utilidades de progreso
func get_total_experience() -> int:
	var total = 0
	for weapon_id in weapon_data:
		total += weapon_data[weapon_id].total_experience
	return total

func get_average_level() -> float:
	if weapon_data.is_empty():
		return 0.0
	
	var total_level = 0
	for weapon_id in weapon_data:
		total_level += weapon_data[weapon_id].level
	
	return float(total_level) / weapon_data.size()

# 🔥 MANTENER COMPATIBILIDAD CON TU CÓDIGO EXISTENTE
func save_data() -> Dictionary:
	"""Alias para compatibilidad - usa get_all_weapon_data en su lugar"""
	return get_all_weapon_data()

func load_data(data: Dictionary):
	"""Alias para compatibilidad - usa set_all_weapon_data en su lugar"""
	set_all_weapon_data(data)

# Debug y estadísticas
func print_detailed_stats():
	print("=== ESTADÍSTICAS DETALLADAS DE ARMAS ===")
	print("Total de armas: ", get_total_weapons())
	print("Experiencia total: ", get_total_experience())
	print("Nivel promedio: ", get_average_level())
	
	var highest = get_highest_level_weapon()
	print("Arma de mayor nivel: ", highest.weapon_id, " (Nivel ", highest.level, ")")
	
	for weapon_id in weapon_data:
		var stats = get_weapon_stats(weapon_id)
		print("  Arma ", weapon_id, ": Nvl ", stats.level, " | EXP ", stats.experience, "/", stats.required_exp, " | Daño +", stats.damage_bonus)
	
	print("========================================")

# Validación de datos
func validate_weapon_data() -> bool:
	"""Valida todos los datos del sistema - VERSIÓN ÚNICA MEJORADA"""
	print("🔍 [WeaponLevelSystem] Validando todos los datos del sistema...")
	
	if weapon_data.is_empty():
		print("❌ Sistema vacío - no hay armas")
		return false
	
	var armas_validas = 0
	var armas_invalidas = 0
	
	for weapon_id in weapon_data:
		var data = weapon_data[weapon_id]
		
		if data == null:
			print("   ❌ Arma ", weapon_id, " - Instancia nula")
			armas_invalidas += 1
			continue
		
		# Verificar nivel válido
		if data.level < 1 or data.level > MAX_LEVEL:
			print("   ❌ Arma ", weapon_id, " - Nivel inválido: ", data.level)
			armas_invalidas += 1
			continue
		
		# Verificar experiencia no negativa
		if data.experience < 0 or data.total_experience < 0:
			print("   ❌ Arma ", weapon_id, " - Experiencia negativa")
			armas_invalidas += 1
			continue
		
		# Verificar que la experiencia no exceda lo requerido
		if data.experience > data.required_exp and data.required_exp > 0:
			print("   ⚠️ Arma ", weapon_id, " - Experiencia excede requerida, ajustando...")
			data.experience = data.required_exp
		
		armas_validas += 1
	
	print("📊 Validación: ", armas_validas, " válidas, ", armas_invalidas, " inválidas")
	
	return armas_invalidas == 0

# 🔥 NUEVA FUNCIÓN: Verificación rápida del sistema
func quick_debug():
	"""Debug rápido del estado del sistema"""
	print("🔫 WeaponLevelSystem - Armas: ", get_total_weapons())
	for weapon_id in weapon_data:
		var stats = get_weapon_stats(weapon_id)
		print("   - Arma ", weapon_id, ": Nvl ", stats.level, " EXP ", stats.experience, "/", stats.required_exp)

func calculate_required_exp(level: int) -> int:
	"""Calcula la experiencia requerida para subir al siguiente nivel"""
	# Fórmula más balanceada para niveles 1-10
	var level_requirements = {
		1: 100,   # Nivel 1 → 2
		2: 250,   # Nivel 2 → 3  
		3: 450,   # Nivel 3 → 4
		4: 700,   # Nivel 4 → 5
		5: 1000,  # Nivel 5 → 6
		6: 1400,  # Nivel 6 → 7
		7: 1900,  # Nivel 7 → 8
		8: 2500,  # Nivel 8 → 9
		9: 3200,  # Nivel 9 → 10
		10: 4000  # Nivel 10 (máximo)
	}
	
	# Si el nivel está en la tabla, usar ese valor, sino calcular
	if level_requirements.has(level):
		return level_requirements[level]
	else:
		# Fórmula de respaldo para niveles superiores
		return 100 * level * level

func is_valid_weapon_data(data: Dictionary) -> bool:
	"""Valida que los datos del arma sean correctos - VERSIÓN MEJORADA"""
	print("   🔍 Validando datos del arma...")
	
	# Verificar campos obligatorios
	if not data.has("level") or not data.has("experience"):
		print("      ❌ Campos obligatorios faltantes")
		return false
	
	var level = data.get("level", 0)
	var experience = data.get("experience", -1)
	var required_exp = data.get("required_exp", 0)
	var total_experience = data.get("total_experience", -1)
	
	# Validar nivel
	if level < 1 or level > MAX_LEVEL:
		print("      ❌ Nivel inválido: ", level, " (máximo: ", MAX_LEVEL, ")")
		return false
	
	# Validar experiencia
	if experience < 0:
		print("      ❌ Experiencia negativa: ", experience)
		return false
	
	# Validar experiencia total
	if total_experience < 0:
		print("      ❌ Experiencia total negativa: ", total_experience)
		return false
	
	# Validar que la experiencia no exceda lo requerido (a menos que sea exactamente igual)
	if experience > required_exp and required_exp > 0:
		print("      ⚠️ Experiencia (", experience, ") excede requerida (", required_exp, "), ajustando...")
		# No retornar false, solo ajustar después
	
	# Validar fecha de desbloqueo
	var unlock_date = data.get("unlock_date", 0)
	if unlock_date < 0:
		print("      ❌ Fecha de desbloqueo inválida: ", unlock_date)
		return false
	
	print("      ✅ Datos válidos - Nvl: ", level, " EXP: ", experience)
	return true

func verify_weapon_integrity(weapon_id: int, weapon_instance: WeaponData) -> bool:
	"""Verifica la integridad de un arma después de cargarla"""
	print("   🔍 Verificando integridad del arma ", weapon_id, "...")
	
	# Verificar que la instancia sea válida
	if weapon_instance == null:
		print("      ❌ Instancia de arma nula")
		return false
	
	# Verificar nivel dentro de rangos válidos
	if weapon_instance.level < 1 or weapon_instance.level > MAX_LEVEL:
		print("      ❌ Nivel fuera de rango: ", weapon_instance.level)
		return false
	
	# Verificar experiencia no negativa
	if weapon_instance.experience < 0:
		print("      ❌ Experiencia negativa: ", weapon_instance.experience)
		return false
	
	# Verificar que la experiencia no exceda lo requerido (ajustar si es necesario)
	if weapon_instance.experience > weapon_instance.required_exp and weapon_instance.required_exp > 0:
		print("      ⚠️ Ajustando experiencia (", weapon_instance.experience, 
			  ") a requerida (", weapon_instance.required_exp, ")")
		weapon_instance.experience = weapon_instance.required_exp
	
	# Verificar experiencia total no negativa
	if weapon_instance.total_experience < 0:
		print("      ❌ Experiencia total negativa: ", weapon_instance.total_experience)
		return false
	
	# Verificar bono de daño razonable
	var max_reasonable_damage = 1000  # Límite arbitrario alto
	if weapon_instance.damage_bonus > max_reasonable_damage:
		print("      ⚠️ Bono de daño muy alto: ", weapon_instance.damage_bonus, ", ajustando...")
		weapon_instance.damage_bonus = min(weapon_instance.damage_bonus, max_reasonable_damage)
	
	# Verificar fecha de desbloqueo razonable (no en el futuro)
	var current_time = Time.get_unix_time_from_system()
	if weapon_instance.unlock_date > current_time + 3600:  # +1 hora de tolerancia
		print("      ⚠️ Fecha de desbloqueo en el futuro, ajustando...")
		weapon_instance.unlock_date = current_time
	
	print("      ✅ Integridad verificada - Arma ", weapon_id, " válida")
	return true

func reconnect_signals():
	"""Reconecta todas las señales del sistema - VERSIÓN MEJORADA"""
	print("🔗 [WeaponLevelSystem] Reconectando señales...")
	
	# Verificar que las señales existan
	if not has_signal("weapon_level_up"):
		print("❌ Señal weapon_level_up no encontrada")
		return
	
	if not has_signal("weapon_experience_gained"):
		print("❌ Señal weapon_experience_gained no encontrada")
		return
	
	# Contar conexiones existentes
	var existing_connections = get_signal_connection_list("weapon_level_up").size() + \
							 get_signal_connection_list("weapon_experience_gained").size()
	
	print("   📊 Conexiones existentes: ", existing_connections)
	
	# No es necesario reconectar si ya hay conexiones
	# Las señales se mantienen automáticamente en Godot
	
	print("✅ Señales del sistema listas")

func has_weapon(weapon_id: int) -> bool:
	return weapon_data.has(weapon_id)

func verify_system_consistency():
	"""Verifica y repara inconsistencias en el sistema"""
	print("🔧 [WeaponLevelSystem] Verificando consistencia del sistema...")
	
	var problemas_encontrados = 0
	var problemas_resueltos = 0
	
	# Verificar que todas las armas predeterminadas existan
	var default_weapons = [3, 4, 5]
	for weapon_id in default_weapons:
		if not weapon_data.has(weapon_id) or weapon_data[weapon_id] == null:
			print("   ⚠️ Arma predeterminada faltante: ", weapon_id)
			add_weapon(weapon_id)
			problemas_encontrados += 1
			problemas_resueltos += 1
	
	# Verificar instancias nulas
	for weapon_id in weapon_data.keys():
		if weapon_data[weapon_id] == null:
			print("   ⚠️ Instancia nula encontrada: ", weapon_id)
			weapon_data[weapon_id] = WeaponData.new()
			problemas_resueltos += 1
	
	print("📊 Consistencia: ", problemas_encontrados, " problemas, ", problemas_resueltos, " resueltos")
	
	return problemas_resueltos > 0
