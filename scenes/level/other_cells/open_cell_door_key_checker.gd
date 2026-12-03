extends StaticBody3D

@export_category("Door Animation")

@export_group("Movement")
@export_range(0.0, 180.0, 1.0, "suffix:°") var open_angle_degrees: float = 50.0
@export_enum("Clockwise:-1", "Counter-Clockwise:1") var swing_direction: int = -1
@export_range(0.1, 10.0, 0.05, "suffix:s") var animation_duration: float = 1.55
@export_range(0.0, 10.0, 0.05, "suffix:s") var start_delay: float = 0.0

@export_group("Audio")
@export var open_sound: AudioStream
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var sound_volume_db: float = 0.0

@export_group("Node References")
@export var door_mesh_node: Node3D
@export var door_collider_body: Node3D

var is_open: bool = false
var is_animation_running: bool = false

var _door_tween: Tween
var _audio_player: AudioStreamPlayer3D
var _initial_mesh_rot_y: float = 0.0
var _initial_collider_basis: Basis = Basis.IDENTITY
var _initial_collider_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	if door_mesh_node == null:
		door_mesh_node = get_node_or_null("CellDoor") as Node3D
		
	if door_collider_body == null:
		door_collider_body = get_node_or_null("DummyBodyForDoorCollider") as Node3D
		
	if door_mesh_node != null:
		_initial_mesh_rot_y = door_mesh_node.rotation.y
		
	if door_collider_body != null:
		_initial_collider_basis = door_collider_body.basis
		_initial_collider_pos = door_collider_body.position
		
	if open_sound != null:
		_audio_player = AudioStreamPlayer3D.new()
		_audio_player.stream = open_sound
		_audio_player.volume_db = sound_volume_db
		add_child(_audio_player)


func interact() -> void:
	if is_open or is_animation_running:
		return
		
	if (
		Dialogic.VAR.get("item_strings").get("item_in_hand") == "Blue Key"
		and get_parent().name == "BlueCell"
	):
		Dialogic.VAR.characters.blue.door_opened = true
		disable_lock_collider()
		open_door()

	if (
		Dialogic.VAR.get("item_strings").get("item_in_hand") == "Orange Key"
		and get_parent().name == "OrangeCell"
	):
		Dialogic.VAR.characters.orange.door_opened = true
		disable_lock_collider()
		open_door()

	if (
		Dialogic.VAR.get("item_strings").get("item_in_hand") == "Gate Key"
		and get_parent().name == "Hallway"
	):
		disable_lock_collider()
		play_animation()


func open_door() -> void:
	if is_open or is_animation_running:
		return
	is_animation_running = true
	
	if _audio_player != null:
		_audio_player.play()
		
	if start_delay > 0.0:
		await get_tree().create_timer(start_delay).timeout
		if not is_inside_tree():
			return

	var angle_delta: float = deg_to_rad(open_angle_degrees) * float(swing_direction)
	_animate_door(angle_delta)


func disable_lock_collider() -> void:
	for child: Node in get_children():
		if child.is_in_group("door"):
			child.set_deferred("disabled", true)


func play_animation() -> void:
	is_animation_running = true
	for child: Node in get_children():
		#if child.is_in_group("door"):
			#child.set_deferred("disabled", true)
		if child is AnimationPlayer:
			for animation: StringName in child.get_animation_list():
				child.play(animation)
				await child.animation_finished
	is_animation_running = false
	is_open = true


func _animate_door(angle_delta: float) -> void:
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
		
	if door_mesh_node == null and door_collider_body == null:
		_on_door_tween_finished()
		return

	_door_tween = create_tween()
	_door_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_door_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_door_tween.tween_method(_apply_door_rotation, 0.0, angle_delta, animation_duration)
	_door_tween.finished.connect(_on_door_tween_finished, CONNECT_ONE_SHOT)


func _apply_door_rotation(angle_delta: float) -> void:
	if door_mesh_node != null:
		door_mesh_node.rotation.y = _initial_mesh_rot_y + angle_delta
		
	if door_collider_body != null:
		var pivot_pos: Vector3 = (
			door_mesh_node.position if door_mesh_node != null else _initial_collider_pos
		)
		var delta_basis: Basis = Basis(Vector3.UP, angle_delta)
		var offset: Vector3 = _initial_collider_pos - pivot_pos
		door_collider_body.transform = Transform3D(
			delta_basis * _initial_collider_basis,
			pivot_pos + delta_basis * offset,
		)


func _on_door_tween_finished() -> void:
	#_disable_door_collider()
	is_animation_running = false
	is_open = true


func _disable_door_collider() -> void:
	if door_collider_body == null:
		return
		
	if door_collider_body is CollisionShape3D:
		door_collider_body.set_deferred("disabled", true)
		return
	for child: Node in door_collider_body.get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", true)
