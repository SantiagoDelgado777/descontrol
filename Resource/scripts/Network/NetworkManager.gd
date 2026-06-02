extends Node

signal network_connected(success: bool, message: String)
signal player_joined(id: int, name: String)
signal player_left(id: int)
signal game_started()

enum NetworkMode {
	OFFLINE,
	SERVER,
	CLIENT
}

var mode: NetworkMode = NetworkMode.OFFLINE
var peer: ENetMultiplayerPeer = null
var player_name: String = ""
var players: Dictionary = {}

func _ready():
	_process_command_line_args()
	
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func _process_command_line_args():
	var args = OS.get_cmdline_args()
	print("📟 Argumentos: ", args)
	
	for i in range(args.size()):
		var arg = args[i]
		
		match arg:
			"--server", "-s":
				var port = 9999
				if i + 1 < args.size() and args[i + 1].is_valid_int():
					port = int(args[i + 1])
				start_server(port)
				return
			
			"--client", "-c":
				var ip = "127.0.0.1"
				var port = 9999
				if i + 1 < args.size() and not args[i + 1].begins_with("--"):
					ip = args[i + 1]
				if i + 2 < args.size() and args[i + 2].is_valid_int():
					port = int(args[i + 2])
				connect_to_server(ip, port)
				return
			
			"--name", "-n":
				if i + 1 < args.size():
					player_name = args[i + 1]
					print("🎮 Nombre: ", player_name)

func start_server(port: int = 9999) -> bool:
	mode = NetworkMode.SERVER
	peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(port, 4)
	
	if error != OK:
		push_error("Error al crear servidor: ", error)
		network_connected.emit(false, "Error al crear servidor")
		return false
	
	multiplayer.multiplayer_peer = peer
	
	var local_id = multiplayer.get_unique_id()
	players[local_id] = {
		"name": player_name if not player_name.is_empty() else "Host",
		"is_host": true,
		"health": 100,
		"max_health": 100
	}
	
	print("✅ Servidor iniciado en puerto ", port)
	network_connected.emit(true, "Servidor creado en puerto " + str(port))
	return true

func connect_to_server(ip: String = "127.0.0.1", port: int = 9999) -> bool:
	mode = NetworkMode.CLIENT
	peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(ip, port)
	
	if error != OK:
		push_error("Error al conectar: ", error)
		network_connected.emit(false, "Error al conectar")
		return false
	
	multiplayer.multiplayer_peer = peer
	print("🔌 Conectando a ", ip, ":", port)
	return true

func disconnect_network():
	if peer:
		peer.close()
		multiplayer.multiplayer_peer = null
		peer = null
	
	mode = NetworkMode.OFFLINE
	players.clear()
	print("🔌 Desconectado")

func _on_peer_connected(id: int):
	print("👥 Jugador conectado: ", id)
	players[id] = {
		"name": "Player_" + str(id),
		"is_host": false,
		"health": 100,
		"max_health": 100
	}
	player_joined.emit(id, players[id]["name"])

func _on_peer_disconnected(id: int):
	print("👋 Jugador desconectado: ", id)
	players.erase(id)
	player_left.emit(id)

func _on_connected_to_server():
	print("✅ Conectado al servidor")
	var local_id = multiplayer.get_unique_id()
	players[local_id] = {
		"name": player_name if not player_name.is_empty() else "Player_" + str(local_id),
		"is_host": false,
		"health": 100,
		"max_health": 100
	}
	network_connected.emit(true, "Conectado al servidor")
	game_started.emit()

func _on_connection_failed():
	print("❌ Fallo de conexión")
	network_connected.emit(false, "Fallo de conexión")
	disconnect_network()

func _on_server_disconnected():
	print("❌ Servidor desconectado")
	network_connected.emit(false, "Servidor desconectado")
	disconnect_network()
