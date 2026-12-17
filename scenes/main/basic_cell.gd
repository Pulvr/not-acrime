class_name BasicCell
extends Node3D

@export var light_flicker: LightFlicker
@export var flicker_enabled: bool = false
@export var flicker_profile: FlickerProfile


func _ready() -> void:
	if light_flicker == null:
		if flicker_enabled:
			push_warning("CellLightFacade on '%s' has a missing reference." % name)
		return

	light_flicker.configure_flicker(flicker_enabled, flicker_profile)
