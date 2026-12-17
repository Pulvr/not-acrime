@tool
class_name HallwayCeilingLightController
extends Node3D

@export_range(0.0, 5.0, 0.05) var light_energy: float = 0.2:
	set(value):
		light_energy = value
		if is_node_ready():
			_apply_light_energy()


func _ready() -> void:
	_apply_light_energy()
	if not child_entered_tree.is_connected(_on_child_entered_tree):
		child_entered_tree.connect(_on_child_entered_tree)


func _on_child_entered_tree(_node: Node) -> void:
	_apply_light_energy.call_deferred()


func _apply_light_energy() -> void:
	var lights := find_children("*", "Light3D", true, false)
	for node in lights:
		var light := node as Light3D
		if light != null:
			light.light_energy = light_energy
