# item_prompt_data.gd
extends RefCounted
class_name ItemPromptData

# Referencia a la base de datos
var item_db: Node = null
var item_db_path: String = "res://Resource/scripts/Systems/ItemDatabase.gd"

# ========== INICIALIZACIÓN ==========

func _init(database: Node = null):
	if database:
		item_db = database

# ========== MÉTODOS PRINCIPALES ==========

func get_item_data(item_id: int) -> Dictionary:
	var db = _get_item_database()
	if not db:
		print("⚠️ ItemPromptData: ItemDatabase no disponible")
		return {}
	
	# Método 1: get_item_data()
	if db.has_method("get_item_data"):
		return db.get_item_data(item_id)
	
	# Método 2: ITEM_DATA constante
	if "ITEM_DATA" in db:
		var data = db.ITEM_DATA.get(item_id)
		if data:
			return data.duplicate()
	
	# Método 3: Buscar por ID en el diccionario
	if db.has_method("get_item_data_by_id"):
		return db.get_item_data_by_id(item_id)
	
	return {}

func get_item_texture(item_id: int) -> Texture2D:
	var data = get_item_data(item_id)
	var texture_path = data.get("texture", "")
	
	if texture_path and ResourceLoader.exists(texture_path):
		return load(texture_path)
	
	return null

func get_item_value(item_id: int) -> int:
	var data = get_item_data(item_id)
	return data.get("value", 0)

func get_item_name(item_id: int) -> String:
	var data = get_item_data(item_id)
	return data.get("name", "Item Desconocido")

func get_item_description(item_id: int) -> String:
	var data = get_item_data(item_id)
	return data.get("description", "")

func get_item_type(item_id: int) -> String:
	var data = get_item_data(item_id)
	return data.get("type", "unknown")

# ========== MÉTODOS AUXILIARES ==========

func _get_item_database() -> Node:
	"""Obtiene la referencia a ItemDatabase (lazy loading)"""
	if item_db and is_instance_valid(item_db):
		return item_db
	
	# Intentar obtener del árbol de escenas
	var tree = Engine.get_main_loop().get_tree() if Engine.get_main_loop() else null
	if tree:
		# Buscar por ruta absoluta
		item_db = tree.root.get_node_or_null("/root/ItemDatabase")
		
		# Buscar por grupo
		if not item_db:
			item_db = tree.get_first_node_in_group("ItemDatabase")
		
		# Buscar por nombre en toda la escena
		if not item_db:
			item_db = tree.root.find_child("ItemDatabase", true, false)
		
		# Buscar como autoload
		if not item_db and tree.root.has_node("ItemDatabase"):
			item_db = tree.root.get_node("ItemDatabase")
	
	# Si no se encuentra, intentar cargar el script
	if not item_db:
		if ResourceLoader.exists(item_db_path):
			var script = load(item_db_path)
			if script:
				var temp = script.new()
				if temp and temp.has_method("get_item_data"):
					item_db = temp
	
	return item_db

func set_item_database(database: Node):
	"""Permite inyectar la dependencia externamente"""
	item_db = database

func is_valid_item(item_id: int) -> bool:
	var data = get_item_data(item_id)
	return not data.is_empty()
