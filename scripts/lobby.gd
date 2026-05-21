extends Node


const STEAM_GAME_ID = 480
const ENET_PORT = 39246
const MAX_PLAYERS = 8


var lobby_id: int = 0
var peer: MultiplayerPeer
var is_host: bool = false
var is_joining: bool = false

var steam_enabled: bool = false

@export var player_scene: PackedScene


@onready var _lobby_id_prompt: LineEdit = $"../Canvas/Steam/LobbyId"
@onready var _ip_address_prompt: LineEdit = $"../Canvas/Manual/IpAddress"



func _ready():
	_initialize_steam()
	
	multiplayer.peer_connected.connect(_add_player)
	multiplayer.peer_disconnected.connect(_remove_player)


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
	peer = ENetMultiplayerPeer.new()
	peer.create_server(ENET_PORT, MAX_PLAYERS)
	
	multiplayer.multiplayer_peer = peer
	
	is_host = true
	
	_add_player()
	
	print("Enet server hosted at port %s" % ENET_PORT)

func _join_enet_lobby(ip: String):
	peer = ENetMultiplayerPeer.new()
	peer.create_client(ip, ENET_PORT)
	
	multiplayer.multiplayer_peer = peer
	
	print("Joined enet server hosted at %s:%s" % [ip, ENET_PORT])


func _host_steam_lobby():
	Steam.createLobby(Steam.LobbyType.LOBBY_TYPE_FRIENDS_ONLY, MAX_PLAYERS)
	
	is_host = true

func _join_steam_lobby(id: int):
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
	
	_add_player()
	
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


func _add_player(id: int = 1):
	if (!is_host):
		return
	
	var player = player_scene.instantiate()
	player.name = str(id)
	
	call_deferred("add_child", player)

func _remove_player(id: int):
	if (!has_node(str(id))):
		return
	
	get_node(str(id)).queue_free()


func _on_steam_join_pressed() -> void:
	_join_steam_lobby(_lobby_id_prompt.text.to_int())

func _on_enet_join_pressed() -> void:
	var ip = _ip_address_prompt.text
	if (ip.is_empty()):
		ip = "127.0.0.1"
	
	_join_enet_lobby(ip)
