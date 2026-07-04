extends Node


signal local_player_joined(id: int, device: int)
signal local_player_left(id)


const MAX_DEVICES = 8


var _player_devices: Dictionary = {}
var _device_player_ids: Dictionary = {}


func get_player_device(id: int):
	if (!_player_devices.has(id)):
		return
	
	return _player_devices[id]


func scan_devices():
	for device in _get_unjoined_devices():
		if (MultiplayerInput.is_action_just_pressed(device, "join")):
			_join_request(device)


func _join_request(device: int):
	var id = _get_next_player()
	
	if (id < 0):
		return
	
	_player_devices[id] = device
	_device_player_ids[device] = id
	
	local_player_joined.emit(id, device)

func _leave_request(id: int):
	if (!_player_devices.has(id)):
		return
	
	var device = _player_devices.get(id)
	
	_player_devices.erase(id)
	_device_player_ids.erase(device)
	
	local_player_left.emit(id)


func _has_device_joined(device: int) -> bool:
	if (_device_player_ids.has(device)):
		return true
	
	return false


func _get_next_player():
	for i in MAX_DEVICES:
		if (!_player_devices.has(i)):
			return i
	
	return -1

func _get_unjoined_devices():
	var devices = Input.get_connected_joypads()
	devices.append(-1)
	
	return devices.filter(
		func(device):
			return !_has_device_joined(device)
	)
