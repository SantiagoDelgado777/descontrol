class_name WadManager
extends Resource

# Estructura para un mapa
class MapData:
	var name: String = ""
	var sectors: Array = []
	var linedefs: Array = []
	var vertices: Array = []
	var things: Array = []
	
	func serialize() -> Dictionary:
		return {
			"name": name,
			"sectors": sectors,
			"linedefs": linedefs,
			"vertices": vertices,
			"things": things
		}
	
	func deserialize(data: Dictionary) -> void:
		name = data.get("name", "")
		sectors = data.get("sectors", [])
		linedefs = data.get("linedefs", [])
		vertices = data.get("vertices", [])
		things = data.get("things", [])

# Clase principal WAD
class WadFile:
	var maps: Dictionary = {}  # Nombre -> MapData
	var textures: Array = []
	var flats: Array = []
	
	func save_to_file(path: String) -> bool:
		var data = {
			"maps": {},
			"textures": textures,
			"flats": flats
		}
		
		for map_name in maps:
			data["maps"][map_name] = maps[map_name].serialize()
		
		var file = FileAccess.open(path, FileAccess.WRITE)
		if file:
			file.store_var(data)
			return true
		return false
	
	func load_from_file(path: String) -> bool:
		if not FileAccess.file_exists(path):
			return false
		
		var file = FileAccess.open(path, FileAccess.READ)
		if file:
			var data = file.get_var()
			textures = data.get("textures", [])
			flats = data.get("flats", [])
			
			for map_name in data.get("maps", {}):
				var map_data = MapData.new()
				map_data.deserialize(data["maps"][map_name])
				maps[map_name] = map_data
			
			return true
		return false

var current_wad: WadFile = null

func create_new_wad() -> void:
	current_wad = WadFile.new()

func add_map(map_name: String, map_data: MapData) -> void:
	if current_wad:
		current_wad.maps[map_name] = map_data

func get_map(map_name: String) -> MapData:
	if current_wad:
		return current_wad.maps.get(map_name)
	return null
