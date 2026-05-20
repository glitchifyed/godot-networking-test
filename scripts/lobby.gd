extends Node


signal player_connected(id, info)
signal player_disconnected(id)
signal server_disconnected


# Lobby vars
var players = {}
var peer_info = {"Name": "PlayerName"}

# Server/client vars
var _running: bool = false


# Game communicators
@rpc("any_peer", "call_local", "reliable")
func _send_print(to_print: String):
	print(to_print)


# Basic node stuff
func _ready():
	# Peer connections
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


# Lobby signals
func _on_peer_connected(id):
	_register_player.rpc_id(id, peer_info)

func _on_peer_disconnected(id):
	players.erase(id)
	
	player_disconnected.emit(id)

func _on_connected_to_server():
	var id = multiplayer.get_unique_id()
	
	_add_player(id, peer_info)

func _on_connection_failed():
	stop_current_peer()

func _on_server_disconnected():
	if (!stop_current_peer()):
		return
	
	
	server_disconnected.emit()


# General methods
func _add_player(id, info):
	players[id] = info
	
	player_connected.emit(id, info)


# Lobby communicators
@rpc("any_peer", "reliable")
func _register_player(info):
	var id = multiplayer.get_remote_sender_id()
	
	_add_player(id, info)


# Server
func start_server(port: int, player_max: int):
	if (_running):
		print("Cannot start a server when one is currently running")
		
		return false
	
	
	_running = true
	
	print("Starting server on port %s" % port)
	
	var peer = ENetMultiplayerPeer.new()
	var result = peer.create_server(port, player_max)
	
	if (result):
		print("Creating a server failed: %s" % result)
		
		_running = false
		
		return false
	
	
	multiplayer.multiplayer_peer = peer
	
	players[1] = peer_info
	
	print("Successfully started server on port %s" % port)
	
	return true

# Client
func connect_client(ip: String, port: int):
	if (_running):
		print("Cannot connect to a server while already connected to another")
		
		return false
	
	
	_running = true
	
	print("Connecting to server at %s on port %s" % [ip, port])
	
	var peer = ENetMultiplayerPeer.new()
	var result = peer.create_client(ip, port)
	
	if (result):
		print("Connecting to a server failed: %s" % result)
		
		_running = false
		
		return false
	
	
	multiplayer.multiplayer_peer = peer
	
	print("Successfully connected to server at %s on port %s" % [ip, port])
	
	return true

# Both server & client
func stop_current_peer():
	if (!_running):
		push_warning("Cannot stop a peer which has not yet been started")
		
		return false
	
	
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	
	players.clear()
	
	return true

func is_running():
	return _running
