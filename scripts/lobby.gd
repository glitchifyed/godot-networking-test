extends Node


const STEAM_GAME_ID = 480
const ENET_PORT = 39246
const MAX_PLAYERS = 8


var steam_lobby_id: int = -1
var peer: MultiplayerPeer
var is_host: bool = false
var is_joining: bool = false

var steam_enabled: bool = false
var is_steam_hosting: bool = false

var online_player_info: Dictionary = {}
var online_info_sample: Dictionary = {
	name = "",
	devices = [],
}

var player_data: Dictionary = {}
var player_data_sample: Dictionary = {
	client_id = -1,
	device_id = -1,
	
	
}

@export var player_scene: PackedScene

@onready var canvas: CanvasLayer = $"../Canvas"

@onready var _lobby_id_prompt: LineEdit = $"../Canvas/Steam/LobbyId"
@onready var _ip_address_prompt: LineEdit = $"../Canvas/Manual/IpAddress"
@onready var _username_prompt: LineEdit = $"../Canvas/Manual/Username"




@rpc("authority", "call_remote", "reliable")
func send_current_player_info(current_online_info: Dictionary, current_player_data: Dictionary):
	print("Received online player info & player data from the host: %s | %s" % [current_online_info, current_player_data])
	
	online_player_info = current_online_info
	player_data = current_player_data


@rpc("any_peer", "call_local", "reliable")
func set_player_info(username: String):
	var id = multiplayer.get_remote_sender_id()
	
	if (typeof(username) != TYPE_STRING):
		push_warning("Player_%s's provided username is not of type string; now aborting set_player_info" % id)
		
		return
	
	if (username.length() > 20):
		push_warning("Player_%s's provided username of '%s' is longer than 20 characters; now aborting set_player_info" % [id, username])
		
		return
	
	if (online_player_info.has(id)):
		push_warning("Player_%s's info somehow already exists; now aborting set_player_info" % id)
		
		return
	
	var info = online_info_sample.duplicate(true)
	info.name = username
	
	online_player_info[id] = info

@rpc("any_peer", "call_local", "reliable")
func add_device(device: int):
	var id = multiplayer.get_remote_sender_id()
	
	if (!online_player_info.has(id)):
		push_warning("Player_%s's info somehow doesn't exist, meaning Device_%s cannot be added" % [id, device])
		
		return
	
	_add_device(id, device)



func get_online_username():
	if (is_steam_hosting):
		return Steam.getPersonaName()
	
	var text = _username_prompt.text
	if (text.is_empty()):
		return _username_prompt.placeholder_text
	
	return _username_prompt.text


func _on_peer_connected(id: int):
	if (!is_host):
		return
	
	send_current_player_info.rpc_id(id, online_player_info, player_data)

func _on_peer_disconnected(id: int):
	if (!online_player_info.has(id)):
		push_warning("Player_%s somehow doesn't already exist; now aborting peer_disconnected" % id)
		
		return
	
	_remove_devices(id)
	
	online_player_info.erase(id)

func _on_connection_successful():
	var username = get_online_username()
	
	set_player_info.rpc(username)


func _local_player_joined(id: int, device: int):
	if (is_host):
		_add_device(1, device)
		
		return
	
	add_device.rpc_id(1, device)


func _initialize_steam():
	var init_result: Dictionary = Steam.steamInitEx(STEAM_GAME_ID, true)
	if (init_result.status != Steam.STEAM_API_INIT_RESULT_OK):
		push_warning("Steam failed to initialize: %s" % init_result.verbal)
		
		return
	
	Steam.initRelayNetworkAccess()
	
	steam_enabled = true
	
	Steam.lobby_created.connect(_on_steam_lobby_created)
	Steam.lobby_joined.connect(_on_steam_lobby_joined)


func _on_lobby_hosted():
	_on_connection_successful()


func _host_enet_lobby():
	canvas.hide()
	
	peer = ENetMultiplayerPeer.new()
	peer.create_server(ENET_PORT, MAX_PLAYERS)
	
	multiplayer.multiplayer_peer = peer
	
	is_host = true
	is_steam_hosting = false
	
	_on_lobby_hosted()
	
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
	is_steam_hosting = true
	
	_on_lobby_hosted()

func _join_steam_lobby(id: int):
	canvas.hide()
	
	is_joining = true
	
	Steam.joinLobby(id)


func _on_steam_lobby_created(result: int, id: int):
	if (result != Steam.Result.RESULT_OK):
		return
	
	steam_lobby_id = id
	
	peer = SteamMultiplayerPeer.new()
	peer.server_relay = true
	peer.create_host()
	
	multiplayer.multiplayer_peer = peer
	
	print("Lobby created with ID %s" % id)

func _on_steam_lobby_joined(id: int, perms: int, locked: bool, response: int):
	if (!is_joining):
		return
	
	steam_lobby_id = id
	
	peer = SteamMultiplayerPeer.new()
	peer.server_relay = true
	peer.create_client(Steam.getLobbyOwner(id))
	
	multiplayer.multiplayer_peer = peer
	
	is_joining = false


func _add_device(id: int, device: int):
	var info = online_player_info.get(id)
	if (!info):
		push_warning("Player_%s's info somehow doesn't exist, meaning Device_%s cannot be added" % [id, device])
		
		return
	
	info.devices.append(device)
	
	var data = player_data_sample.duplicate(true)
	data.client_id = id
	data.device_id = id
	
	var id_consolidated = "%s_%s" % [id, device]
	
	player_data[id_consolidated] = data
	
	if (!is_host):
		return
	
	var player = player_scene.instantiate()
	player.name = id_consolidated
	
	call_deferred("add_child", player)

func _remove_devices(id: int):
	var info = online_player_info.get(id)
	if (!info):
		return
	
	for device in info.devices:
		var id_consolidated = "%s_%s" % [id, device]
		
		player_data.erase(id_consolidated)
		
		if (!has_node(id_consolidated)):
			continue
		
		get_node(id_consolidated).queue_free()


func _on_steam_join_pressed() -> void:
	_join_steam_lobby(_lobby_id_prompt.text.to_int())

func _on_enet_join_pressed() -> void:
	var ip = _ip_address_prompt.text
	if (ip.is_empty()):
		ip = _ip_address_prompt.placeholder_text
	
	_join_enet_lobby(ip)



func _ready():
	_initialize_steam()
	
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	
	multiplayer.connected_to_server.connect(_on_connection_successful)
	
	LocalDevices.local_player_joined.connect(_local_player_joined)

func _process(delta: float) -> void:
	if (!peer):
		return
	
	LocalDevices.scan_devices()
