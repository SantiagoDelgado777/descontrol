# res://addons/player_inspector/player_sync.gd
@tool
extends Node

# Sistema de sincronización entre editor y juego
var is_editor = false
var last_sync_time = 0.0
var sync_interval = 0.5  # Sincronizar cada 0.5 segundos

# Propiedades que queremos sincronizar
var sync_properties = [
	"max_health", "health", "max_shield", "shield",
	"max_stamina", "stamina", "base_speed", "jump_velocity",
	"gravity", "base_damage", "critical_chance", "critical_multiplier"
]

# Cache de valores
var property_cache = {}

func _ready():
	if Engine.is_editor_hint():
		is_editor = true
		print("🔧 PlayerSync inicializado en editor")
	else:
		print("🎮 PlayerSync inicializado en juego")
	
	# Inicializar cache
	for prop in sync_properties:
		if get_parent().has(prop):
			property_cache[prop] = get_parent().get(prop)

func _process(delta):
	if is_editor:
		return  # No hacemos nada en el editor
	
	# Sincronizar periódicamente
	last_sync_time += delta
	if last_sync_time >= sync_interval:
		_sync_with_editor()
		last_sync_time = 0.0

func _sync_with_editor():
	# Verificar si hay cambios en las propiedades
	for prop in sync_properties:
		if get_parent().has(prop):
			var current_value = get_parent().get(prop)
			var cached_value = property_cache.get(prop)
			
			if cached_value != current_value:
				print("🔄 Sincronizando " + prop + ": " + str(cached_value) + " → " + str(current_value))
				property_cache[prop] = current_value
				
				# Actualizar efectos inmediatos
				_apply_immediate_effect(prop, current_value)

func _apply_immediate_effect(property: String, value):
	var parent = get_parent()
	
	match property:
		"max_health":
			if parent.has_method("set_max_health"):
				parent.set_max_health(value)
			elif parent.has_method("update_health"):
				parent.update_health()
		
		"max_shield":
			if parent.has_method("set_max_shield"):
				parent.set_max_shield(value)
		
		"max_stamina":
			if parent.has_method("set_max_stamina"):
				parent.set_max_stamina(value)
		
		"base_speed":
			if parent.has_method("update_speed"):
				parent.update_speed()
		
		"health":
			if parent.has_method("set_health"):
				parent.set_health(value)
		
		"shield":
			if parent.has_method("set_shield"):
				parent.set_shield(value)
		
		"stamina":
			if parent.has_method("set_stamina"):
				parent.set_stamina(value)

# Método para forzar sincronización desde el editor
func force_sync_from_editor(property: String, value):
	if not is_editor:
		return
	
	print("📡 Forzando sincronización: " + property + " = " + str(value))
	
	# Buscar todas las instancias del jugador en la escena
	var scene_root = get_tree().root
	var players = _find_all_players(scene_root)
	
	for player in players:
		if player.has(property):
			player.set(property, value)
			
			# Aplicar efectos inmediatos
			_apply_immediate_effect_on_player(player, property, value)

func _find_all_players(node: Node) -> Array:
	var players = []
	
	# Verificar si este nodo es un jugador
	if node.get_script() and node.get_script().resource_path == "res://Resource/scenes/play.gd":
		players.append(node)
	
	# Buscar recursivamente en los hijos
	for child in node.get_children():
		players.append_array(_find_all_players(child))
	
	return players

func _apply_immediate_effect_on_player(player: Node, property: String, value):
	match property:
		"max_health":
			if player.has_method("set_max_health"):
				player.set_max_health(value)
		
		"max_shield":
			if player.has_method("set_max_shield"):
				player.set_max_shield(value)
		
		"max_stamina":
			if player.has_method("set_max_stamina"):
				player.set_max_stamina(value)
		
		"health":
			if player.has_method("set_health"):
				player.set_health(value)
		
		"shield":
			if player.has_method("set_shield"):
				player.set_shield(value)
		
		"stamina":
			if player.has_method("set_stamina"):
				player.set_stamina(value)
