# DialogueDatabase.gd
extends Node
#class_name DialogueDatabase

# Singleton
static var instance: DialogueDatabase

# Diccionario de diálogos organizados por bucle y situación
var dialogues: Dictionary = {
	# Diálogos para el bucle FPS
	"fps_intro": [
		{
			"character": "Comandante",
			"emotion": "serious",
			"text": "Soldado, necesitamos que recolectes ingredientes para la cocina. El enemigo ha estado robando nuestros suministros.",
			"auto_advance": false
		},
		{
			"character": "Jugador",
			"emotion": "determined", 
			"text": "Entendido, comandante. ¿Dónde debo buscar los ingredientes?",
			"auto_advance": false
		},
		{
			"character": "Comandante",
			"emotion": "neutral",
			"text": "Revisa las zonas de combate. Los enemigos sueltan ingredientes cuando los derrotas. ¡Ten cuidado ahí fuera!",
			"auto_advance": true
		}
	],
	
	"fps_mid_mission": [
		{
			"character": "Radio",
			"emotion": "static",
			"text": "...código 7... ingredientes localizados en sector 4... procedan con precaución...",
			"auto_advance": true
		}
	],
	
	"fps_mission_complete": [
		{
			"character": "Comandante", 
			"emotion": "happy",
			"text": "¡Excelente trabajo! Has recolectado suficientes ingredientes. Dirígete a la cocina para preparar la comida.",
			"auto_advance": true
		}
	],
	
	# Diálogos para el bucle COCINA
	"cocina_intro": [
		{
			"character": "Chef",
			"emotion": "excited",
			"text": "¡Ah, por fin los ingredientes! Ahora déjame mostrarte cómo convertimos esto en un banquete.",
			"auto_advance": false
		},
		{
			"character": "Jugador",
			"emotion": "curious",
			"text": "¿Qué vamos a preparar hoy, chef?",
			"auto_advance": false
		},
		{
			"character": "Chef",
			"emotion": "happy",
			"text": "Con estos ingredientes podemos hacer el famoso estofado de la abuela. ¡Empecemos!",
			"auto_advance": true
		}
	],
	
	"cocina_mid_preparation": [
		{
			"character": "Chef",
			"emotion": "neutral",
			"text": "Recuerda: la paciencia es clave en la cocina. No te apresures o arruinarás el platillo.",
			"auto_advance": true
		}
	],
	
	"cocina_dish_complete": [
		{
			"character": "Chef",
			"emotion": "proud",
			"text": "¡Magnífico! Este platillo está listo para ser entregado. Los clientes quedarán encantados.",
			"auto_advance": true
		}
	 ],
	
	# Diálogos para el bucle ENTREGA
	"entrega_intro": [
		{
			"character": "Cliente",
			"emotion": "hungry",
			"text": "¡Por fin! Tenía mucha hambre. Espero que la comida esté tan buena como huele.",
			"auto_advance": false
		},
		{
			"character": "Jugador",
			"emotion": "polite",
			"text": "El chef personalmente supervisó la preparación. Estoy seguro de que le encantará.",
			"auto_advance": false
		},
		{
			"character": "Cliente",
			"emotion": "happy",
			"text": "¡Excelente! No puedo esperar para probarlo.",
			"auto_advance": true
		}
	],
	
	"entrega_success": [
		{
			"character": "Cliente",
			"emotion": "delighted",
			"text": "¡Increíble! Esta es la mejor comida que he probado en mi vida. ¡Toma una buena propina!",
			"auto_advance": true
		}
	],
	
	"entrega_failure": [
		{
			"character": "Cliente",
			"emotion": "angry",
			"text": "Esto está... decepcionante. Esperaba mucho más por el precio que pagué.",
			"auto_advance": true
		}
	]
}

# Texturas de personajes (debes agregar estas texturas a tu proyecto)
var character_portraits: Dictionary = {
	"Comandante": {
		"neutral": preload("res://Resource/assets/portraits/comandante_neutral.png"),
		"serious": preload("res://Resource/assets/portraits/comandante_serious.png"),
		"happy": preload("res://Resource/assets/portraits/comandante_happy.png")
	},
	"Jugador": {
		"determined": preload("res://Resource/assets/portraits/jugador_determined.png"),
		"curious": preload("res://Resource/assets/portraits/jugador_curious.png"),
		"polite": preload("res://Resource/assets/portraits/jugador_polite.png")
	},
	"Chef": {
		"excited": preload("res://Resource/assets/portraits/chef_excited.png"),
		"happy": preload("res://Resource/assets/portraits/chef_happy.png"),
		"neutral": preload("res://Resource/assets/portraits/chef_neutral.png"),
		"proud": preload("res://Resource/assets/portraits/chef_proud.png")
	},
	"Cliente": {
		"hungry": preload("res://Resource/assets/portraits/cliente_hungry.png"),
		"happy": preload("res://Resource/assets/portraits/cliente_happy.png"),
		"delighted": preload("res://Resource/assets/portraits/cliente_delighted.png"),
		"angry": preload("res://Resource/assets/portraits/cliente_angry.png")
	},
	"Radio": {
		"static": preload("res://Resource/assets/portraits/radio_static.png")
	}
}

func _ready():
	instance = self
	print("✅ Base de datos de diálogos inicializada")

# ========== FUNCIONES PÚBLICAS ==========

static func get_dialogue(dialogue_id: String) -> Array:
	"""Obtener diálogo por ID"""
	if instance and dialogue_id in instance.dialogues:
		return instance.dialogues[dialogue_id].duplicate()
	
	print("❌ Diálogo no encontrado: ", dialogue_id)
	return []

static func get_character_portrait(character: String, emotion: String) -> Texture2D:
	"""Obtener textura de retrato del personaje"""
	if not instance:
		return null
	
	if character in instance.character_portraits:
		var emotions = instance.character_portraits[character]
		if emotion in emotions:
			return emotions[emotion]
		elif "neutral" in emotions:
			return emotions["neutral"]
	
	return null

static func add_dialogue(dialogue_id: String, dialogue_data: Array) -> void:
	"""Agregar nuevo diálogo a la base de datos"""
	if instance:
		instance.dialogues[dialogue_id] = dialogue_data
		print("➕ Diálogo agregado: ", dialogue_id)

static func remove_dialogue(dialogue_id: String) -> bool:
	"""Eliminar diálogo de la base de datos"""
	if instance and dialogue_id in instance.dialogues:
		instance.dialogues.erase(dialogue_id)
		print("🗑️ Diálogo eliminado: ", dialogue_id)
		return true
	return false

static func get_dialogue_ids() -> Array:
	"""Obtener todos los IDs de diálogos disponibles"""
	if instance:
		return instance.dialogues.keys()
	return []

# ========== FUNCIONES ESPECÍFICAS POR BUCLE ==========

static func get_fps_dialogues() -> Array:
	"""Obtener todos los diálogos del bucle FPS"""
	if instance:
		var fps_dialogues = []
		for key in instance.dialogues:
			if key.begins_with("fps_"):
				fps_dialogues.append(key)
		return fps_dialogues
	return []

static func get_cocina_dialogues() -> Array:
	"""Obtener todos los diálogos del bucle COCINA"""
	if instance:
		var cocina_dialogues = []
		for key in instance.dialogues:
			if key.begins_with("cocina_"):
				cocina_dialogues.append(key)
		return cocina_dialogues
	return []

static func get_entrega_dialogues() -> Array:
	"""Obtener todos los diálogos del bucle ENTREGA"""
	if instance:
		var entrega_dialogues = []
		for key in instance.dialogues:
			if key.begins_with("entrega_"):
				entrega_dialogues.append(key)
		return entrega_dialogues
	return []
