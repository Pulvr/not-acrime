class_name Drone
extends StaticBody3D

signal player_detected

enum DroneState { DETECTING, STOPPED }

@export var delete_drone_wait_time: int

var current_state: DroneState = DroneState.DETECTING
var timer: Timer

@onready var shape_cast: ShapeCast3D = $PlayerDetectorShape
@onready var detect_player: AudioStreamPlayer3D = $DetectedPlayer


func _ready() -> void:
	Dialogic.signal_event.connect(_on_dialogic_signal)
	#define Timer on ready, so it can later delete the drone
	timer = Timer.new()
	add_child(timer)
	timer.wait_time = delete_drone_wait_time
	timer.timeout.connect(_on_timeout)


func _physics_process(_delta: float) -> void:
	if shape_cast.is_colliding() and current_state == DroneState.DETECTING:
		var collider: Object = shape_cast.get_collider(0)

		if collider and collider.is_in_group("player"):
			player_detected.emit()


func set_state(new_mode: DroneState) -> void:
	current_state = new_mode


func get_state() -> DroneState:
	return current_state


func _on_player_detected() -> void:
	current_state = DroneState.STOPPED
	detect_player.play()
	await detect_player.finished
	current_state = DroneState.DETECTING


func _on_dialogic_signal(argument: String) -> void:
	if argument == "delete_drone":
		var drone_crashed: Node = get_parent().get_parent().get_parent().get_node("DroneCrashed")
		drone_crashed.visible = true
		drone_crashed.get_child(0).set_deferred("disabled", false)
		timer.start()


func _on_timeout() -> void:
	get_parent().get_parent().queue_free()  #delete the roaming drone after timer stops