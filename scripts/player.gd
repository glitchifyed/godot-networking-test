extends RigidBody2D


# Physics syncing solution sourced from https://www.reddit.com/r/godot/comments/180ywzs/multiplayersynchronizer_and_rigidbody/
# Posted by u/Vertigas
@export var replicated_position : Vector2
@export var replicated_rotation : float
@export var replicated_linear_velocity : Vector2
@export var replicated_angular_velocity : float


var device_input: DeviceInput


func _enter_tree() -> void:
	var regex = RegEx.new()
	regex.compile("(.+)_(.+)")
	
	var result = regex.search(name)
	
	set_multiplayer_authority(result.get_string(1).to_int())
	
	device_input = DeviceInput.new(result.get_string(2).to_int())


func _integrate_forces(_state : PhysicsDirectBodyState2D) -> void:
	if is_multiplayer_authority():
		replicated_position = position
		replicated_rotation = rotation
		replicated_linear_velocity = linear_velocity
		replicated_angular_velocity = angular_velocity
	else:
		position = replicated_position
		rotation = replicated_rotation
		linear_velocity = replicated_linear_velocity
		angular_velocity = replicated_angular_velocity

func _physics_process(delta: float) -> void:
	if (!is_multiplayer_authority() or !device_input):
		return
	
	var dir = device_input.get_axis("move_left", "move_right")
	
	if (dir != 0):
		apply_central_impulse(Vector2(dir * 50, 0))
