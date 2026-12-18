class_name LightFlicker
extends Node3D

const MIN_WAIT_TIME: float = 0.05

@export var flicker_enabled: bool = false
@export var profile: FlickerProfile

@export_group("References")
@export var ambient_lamp_sound: AudioStreamPlayer3D
@export var ceiling_light_node: Node3D
@export var tube_mesh_node_name: StringName = &"celing_light_tubes"
@export var off_tube_material: Material

var flicker_timer: Timer
var flicker_sound_player: AudioStreamPlayer3D

var _active_profile: FlickerProfile
var _base_energies_by_light: Dictionary[OmniLight3D, float] = {}
var _tube_mesh: GeometryInstance3D
var _on_tube_material: Material
var _targets_initialized: bool = false
var _is_on: bool = true


func _ready() -> void:
	if flicker_enabled:
		_activate_flickering()


func configure_flicker(enabled: bool, override_profile: FlickerProfile = null) -> void:
	flicker_enabled = enabled
	if override_profile != null:
		profile = override_profile

	if not is_node_ready():
		return

	if flicker_enabled:
		_activate_flickering()
	else:
		_deactivate_flickering()


func _activate_flickering() -> void:
	_active_profile = profile if profile != null else FlickerProfile.new()

	if not _targets_initialized:
		_collect_targets()
		_targets_initialized = true

	if _base_energies_by_light.is_empty():
		push_warning("LightFlicker an '%s' hat keine OmniLight3D-Knoten gefunden." % name)
		return

	_setup_runtime_nodes()
	_start_flickering()


func _deactivate_flickering() -> void:
	if flicker_timer != null:
		flicker_timer.stop()

	if flicker_sound_player != null:
		flicker_sound_player.stop()

	if _targets_initialized:
		_apply_light_state(true)


func _collect_targets() -> void:
	_collect_omni_lights()
	_resolve_tube_mesh()


func _collect_omni_lights() -> void:
	var self_node: Node = self
	if self_node is OmniLight3D:
		var own_light := self_node as OmniLight3D
		_base_energies_by_light[own_light] = own_light.light_energy
		return

	for child in get_children():
		if child is OmniLight3D:
			var child_light := child as OmniLight3D
			_base_energies_by_light[child_light] = child_light.light_energy


func _resolve_tube_mesh() -> void:
	if ceiling_light_node == null:
		return

	var candidate := ceiling_light_node.get_node_or_null(NodePath(tube_mesh_node_name))
	if candidate == null:
		candidate = ceiling_light_node.find_child(String(tube_mesh_node_name), true, false)

	if candidate is GeometryInstance3D:
		_tube_mesh = candidate as GeometryInstance3D
		_on_tube_material = _tube_mesh.material_override
	else:
		push_warning(
			(
				"LightFlicker an '%s' hat kein GeometryInstance3D namens '%s' unter '%s' gefunden."
				% [name, tube_mesh_node_name, ceiling_light_node.name]
			)
		)


func _setup_runtime_nodes() -> void:
	if flicker_timer == null:
		flicker_timer = Timer.new()
		flicker_timer.name = "FlickerTimer"
		flicker_timer.one_shot = true
		flicker_timer.timeout.connect(_on_flicker_timer_timeout)
		add_child(flicker_timer)

	if _active_profile.flicker_sound != null:
		if flicker_sound_player == null:
			flicker_sound_player = AudioStreamPlayer3D.new()
			flicker_sound_player.name = "FlickerSoundPlayer"
			add_child(flicker_sound_player)

		flicker_sound_player.stream = _active_profile.flicker_sound
		flicker_sound_player.max_distance = _active_profile.sound_max_distance
		if AudioServer.get_bus_index(_active_profile.audio_bus) != -1:
			flicker_sound_player.bus = _active_profile.audio_bus
	elif flicker_sound_player != null:
		flicker_sound_player.stop()
		flicker_sound_player.stream = null


func _start_flickering() -> void:
	flicker_timer.stop()

	if is_zero_approx(_active_profile.on_off_ratio):
		_apply_light_state(false)
		return

	if is_equal_approx(_active_profile.on_off_ratio, 1.0):
		_apply_light_state(true)
		return

	_apply_light_state(true)
	_schedule_next_flicker()


func _on_flicker_timer_timeout() -> void:
	var should_turn_on := not _is_on
	_apply_light_state(should_turn_on)

	if not should_turn_on:
		_play_flicker_sound()

	_schedule_next_flicker()


func _schedule_next_flicker() -> void:
	var low := minf(_active_profile.min_flicker_time, _active_profile.max_flicker_time)
	var high := maxf(_active_profile.min_flicker_time, _active_profile.max_flicker_time)
	var base_interval := randf_range(low, high)

	var phase_weight := (
		_active_profile.on_off_ratio if _is_on else (1.0 - _active_profile.on_off_ratio)
	)
	var wait_time := maxf(base_interval * phase_weight, MIN_WAIT_TIME)
	flicker_timer.start(wait_time)


func _apply_light_state(turn_on: bool) -> void:
	_is_on = turn_on
	var off_multiplier := _active_profile.off_energy_multiplier if _active_profile != null else 0.0

	for light: OmniLight3D in _base_energies_by_light:
		if not is_instance_valid(light):
			continue

		var base_energy := _base_energies_by_light[light]
		if turn_on:
			light.visible = true
			light.light_energy = base_energy
		elif is_zero_approx(off_multiplier):
			light.visible = false
		else:
			light.visible = true
			light.light_energy = base_energy * off_multiplier

	_apply_tube_material_state(turn_on)

	if ambient_lamp_sound != null and is_instance_valid(ambient_lamp_sound):
		ambient_lamp_sound.stream_paused = not turn_on


func _apply_tube_material_state(turn_on: bool) -> void:
	if _tube_mesh == null or not is_instance_valid(_tube_mesh):
		return

	if turn_on:
		_tube_mesh.material_override = _on_tube_material
	elif off_tube_material != null:
		_tube_mesh.material_override = off_tube_material


func _play_flicker_sound() -> void:
	if flicker_sound_player == null or not is_instance_valid(flicker_sound_player):
		return

	if _active_profile.randomize_sound_pitch:
		flicker_sound_player.pitch_scale = randf_range(0.98, 1.02)

	flicker_sound_player.play()
