extends Node


const STEAM_GAME_ID = 480
const ENET_PORT = 39246
const MAX_PLAYERS = 8


var lobby_id: int = 0
var peer: MultiplayerPeer
var is_host: bool = false
var is_joining: bool = false

var steam_enabled: bool = false

var player_devices: Dictionary = {}

@export var player_scene: PackedScene

@onready var canvas: CanvasLayer = $"../Canvas"

@onready var _lobby_id_prompt: LineEdit = $"../Canvas/Steam/LobbyId"
@onready var _ip_address_prompt: LineEdit = $"../Canvas/Manual/IpAddress"


@rpc("any_peer", "call_local", "reliable")
func add_player(device: int):
	var id = multiplayer.get_remote_sender_id()
	
	if (player_devices.has(id)):
		player_devices[id].append(device)
	else:
		player_devices[id] = [device]
	
	if (!is_host):
		return
	
	_add_player(id, device)



func _ready():
	_initialize_steam()
	
	#multiplayer.peer_connected.connect(_add_player)
	multiplayer.peer_disconnected.connect(_remove_players)
	
	LocalDevices.local_player_joined.connect(_local_player_joined)

func _process(delta: float) -> void:
	if (!peer):
		return
	
	LocalDevices.scan_unjoined_devices()


func _local_player_joined(id: int, device: int):
	if (is_host):
		_add_player(1, device)
		
		return
	
	add_player.rpc_id(1, device)


func _initialize_steam():
	var init_result: Dictionary = Steam.steamInitEx(STEAM_GAME_ID, true)
	if (init_result.status != Steam.STEAM_API_INIT_RESULT_OK):
		print("Steam failed to initialize: %s" % init_result.verbal)
		
		return
	
	Steam.initRelayNetworkAccess()
	
	steam_enabled = true
	
	Steam.lobby_created.connect(_on_steam_lobby_created)
	Steam.lobby_joined.connect(_on_steam_lobby_joined)


func _host_enet_lobby():
	canvas.hide()
	
	peer = ENetMultiplayerPeer.new()
	peer.create_server(ENET_PORT, MAX_PLAYERS)
	
	multiplayer.multiplayer_peer = peer
	
	is_host = true
	
	#_add_player()
	
	print("Enet server hosted at port %s" % ENET_PORT)

func _join_enet_lobby(ip: String):
	canvas.hide()
	
	peer = ENetMultiplayerPeer.new()
	peer.create_client(ip, ENET_PORT)
	
	multiplayer.multiplayer_peer = peer
	
	print("Joined enet server hosted at %s:%s" % [ip, ENET_PORT])


func _host_steam_lobby():
	canvas.hide()
	
	Steam.createLobby(Steam.LobbyType.LOBBY_TYPE_FRIENDS_ONLY, MAX_PLAYERS)
	
	is_host = true

func _join_steam_lobby(id: int):
	canvas.hide()
	
	is_joining = true
	
	Steam.joinLobby(id)


func _on_steam_lobby_created(result: int, id: int):
	if (result != Steam.Result.RESULT_OK):
		return
	
	lobby_id = id
	
	peer = SteamMultiplayerPeer.new()
	peer.server_relay = true
	peer.create_host()
	
	multiplayer.multiplayer_peer = peer
	
	#_add_player()
	
	print("Lobby created with ID %s" % id)

func _on_steam_lobby_joined(id: int, perms: int, locked: bool, response: int):
	if (!is_joining):
		return
	
	lobby_id = id
	
	peer = SteamMultiplayerPeer.new()
	peer.server_relay = true
	peer.create_client(Steam.getLobbyOwner(id))
	
	multiplayer.multiplayer_peer = peer
	
	is_joining = false


func _add_player(id: int, device: int):
	if (!is_host):
		return
	
	var player = player_scene.instantiate()
	player.name = "%s_%s" % [id, device]
	
	call_deferred("add_child", player)

func _remove_players(id: int):
	if (!player_devices.has(id)):
		return
	
	for device in player_devices[id]:
		var remove_node = "%s_%s" % [id, device]
		
		if (!has_node(remove_node)):
			continue
		
		get_node(remove_node).queue_free()
	
	player_devices.erase(id)
	
	pass


func _on_steam_join_pressed() -> void:
	_join_steam_lobby(_lobby_id_prompt.text.to_int())

func _on_enet_join_pressed() -> void:
	var ip = _ip_address_prompt.text
	if (ip.is_empty()):
		ip = "127.0.0.1"
	
	_join_enet_lobby(ip)
