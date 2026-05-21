extends Node


const GAME_ID = 480


var lobby_id: int = 0
var peer: SteamMultiplayerPeer
var is_host: bool = false
var is_joining: bool = false

var steam_enabled: bool = false

@export var player_scene: PackedScene


@onready var _lobby_id_edit: LineEdit = $"../Canvas/Steam/LobbyId"



func _ready():
	_initialize_steam()


func _initialize_steam():
	var init_result: Dictionary = Steam.steamInitEx(GAME_ID, true)
	if (init_result.status != Steam.STEAM_API_INIT_RESULT_OK):
		print("Steam failed to initialize: %s" % init_result.verbal)
		
		return
	
	Steam.initRelayNetworkAccess()
	
	steam_enabled = true
	
	Steam.lobby_created.connect(_on_lobby_created)
	Steam.lobby_joined.connect(_on_lobby_joined)
	
	print("LOBBY JOINED CONNECTED")


func _host_lobby():
	Steam.createLobby(Steam.LobbyType.LOBBY_TYPE_FRIENDS_ONLY, 8)
	
	is_host = true

func _join_lobby(id: int):
	is_joining = true
	
	Steam.joinLobby(id)


func _on_lobby_created(result: int, id: int):
	if (result != Steam.Result.RESULT_OK):
		return
	
	lobby_id = id
	
	peer = SteamMultiplayerPeer.new()
	peer.server_relay = true
	peer.create_host()
	
	multiplayer.multiplayer_peer = peer
	
	multiplayer.peer_connected.connect(_add_player)
	multiplayer.peer_disconnected.connect(_remove_player)
	
	_add_player()
	
	print("Lobby created with ID %s" % id)

func _on_lobby_joined(id: int, perms: int, locked: bool, response: int):
	if (!is_joining):
		return
	
	lobby_id = id
	
	peer = SteamMultiplayerPeer.new()
	peer.server_relay = true
	peer.create_client(Steam.getLobbyOwner(id))
	
	multiplayer.multiplayer_peer = peer
	
	is_joining = false


func _add_player(id: int = 1):
	var player = player_scene.instantiate()
	player.name = str(id)
	
	call_deferred("add_child", player)

func _remove_player(id: int):
	if (!has_node(str(id))):
		return
	
	get_node(str(id)).queue_free()


func _on_join_pressed() -> void:
	var code = _lobby_id_edit.text.to_int()
	
	print(str(code))
	
	_join_lobby(code)
