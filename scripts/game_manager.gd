extends Node

class_name GameManager


const PORT = 39246
const MAX_PLAYERS = 8


@onready var ip_edit = $"Canvas/Manual/IP"

@onready var manual_ui = $"Canvas/Manual"
@onready var steam_ui = $"Canvas/Steam"


func show_correct_ui():
	if (Steamworks.is_enabled):
		manual_ui.hide()
		steam_ui.show()
		
		return
	
	manual_ui.show()
	steam_ui.hide()


func _ready() -> void:
	pass


func send_print():
	var rand = str(randi_range(1, 999))
	
	print("Sending %s" % rand)
	
	Lobby._send_print.rpc(rand)


func on_start_server():
	Lobby.start_server(PORT, MAX_PLAYERS)

func on_start_client():
	var ip: String = ip_edit.text
	if (ip.is_empty()):
		ip = "127.0.0.1"
	
	Lobby.connect_client(ip, PORT)
