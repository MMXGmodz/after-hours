class_name Interactable
extends StaticBody3D
## Anything the player can use. Subclasses override prompt() and interact().

signal used(player: Node)

var prompt_key: String = "prompt.use"
var prompt_args: Dictionary = {}
var action_cb: Callable

func _init() -> void:
	collision_layer = 1 | 2

func setup_shape(size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)

func prompt() -> String:
	return Loc.t(prompt_key, prompt_args)

func interact(player: Node) -> void:
	if action_cb.is_valid():
		action_cb.call(player)
	used.emit(player)
