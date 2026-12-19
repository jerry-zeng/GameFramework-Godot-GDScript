class_name SoundAgentHelperBase
extends AudioStreamPlayer
## 声音代理辅助器基类。
## 播放控制与状态读写全部走方法，子类才能重写；直接声明同名属性会与引擎内置成员冲突。

## 播放结束时发出，声音代理据此复位。
signal reset_sound_agent


func get_playing() -> bool:
	return playing


func get_length() -> float:
	return 0.0


func get_time() -> float:
	return 0.0


func set_time(_value: float) -> void:
	pass


func get_mute() -> bool:
	return false


func set_mute(_value: bool) -> void:
	pass


func get_priority() -> int:
	return 0


func set_priority(_value: int) -> void:
	pass


func get_volume() -> float:
	return 1.0


func set_volume(_value: float) -> void:
	pass


func get_pitch() -> float:
	return 1.0


func set_pitch(_value: float) -> void:
	pass


func get_pan_stereo() -> float:
	return 0.0


func set_pan_stereo(_value: float) -> void:
	pass


func get_spatial_blend() -> float:
	return 0.0


func set_spatial_blend(_value: float) -> void:
	pass


func get_max_distance() -> float:
	return 100.0


func set_max_distance(_value: float) -> void:
	pass


func get_doppler_level() -> float:
	return 1.0


func set_doppler_level(_value: float) -> void:
	pass


func play_sound(_fade_in_seconds: float) -> void:
	push_error("Sound agent helper does not implement 'play_sound'.")


func stop_sound(_fade_out_seconds: float) -> void:
	push_error("Sound agent helper does not implement 'stop_sound'.")


func pause_sound(_fade_out_seconds: float) -> void:
	push_error("Sound agent helper does not implement 'pause_sound'.")


func resume_sound(_fade_in_seconds: float) -> void:
	push_error("Sound agent helper does not implement 'resume_sound'.")


func reset() -> void:
	pass


func set_sound_asset(_sound_asset: Variant) -> bool:
	push_error("Sound agent helper does not implement 'set_sound_asset'.")
	return false
