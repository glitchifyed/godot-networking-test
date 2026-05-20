extends Node


var is_enabled: bool = false

@onready var manager: GameManager = $"../GameManager"


func _set_steam_name():
	if (!is_enabled):
		return
	
	Lobby.peer_info.set("Name", Steam.getPersonaName())
	
	print("Set Steam display name")


func _intitialize_steam() -> bool:
	print("Initializing Steam")
	
	var response: Dictionary = Steam.steamInitEx(480, true)
	
	if (response.status != Steam.STEAM_API_INIT_RESULT_OK):
		print("Steam encountered an error: %s" % response.verbal)
		
		return false
	
	
	is_enabled = true
	
	print("Successfully initialized Steam")
	
	return true


func _ready():
	_intitialize_steam()
	
	#manager.show_correct_ui()
	
	if (!is_enabled):
		return
	
	
	_set_steam_name()
