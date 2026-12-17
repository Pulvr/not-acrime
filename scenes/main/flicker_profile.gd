class_name FlickerProfile
extends Resource

@export_range(0.0, 30.0, 0.1, "suffix:s") var min_flicker_time: float = 1.0
@export_range(0.0, 30.0, 0.1, "suffix:s") var max_flicker_time: float = 8.0
@export_range(0.0, 1.0, 0.01) var on_off_ratio: float = 0.85
@export_range(0.0, 1.0, 0.05) var off_energy_multiplier: float = 0.0

@export_group("Audio")
@export var flicker_sound: AudioStream
@export var audio_bus: StringName = &"Prison Reverb"
@export_range(1.0, 100.0, 1.0, "suffix:m") var sound_max_distance: float = 15.0
@export var randomize_sound_pitch: bool = true
