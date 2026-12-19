class_name DefaultSoundAgentHelper
extends SoundAgentHelperBase
## 默认声音代理辅助器，基于 AudioStreamPlayer 播放。

const MUTE_VOLUME_DB := -80.0

var _mute := false
var _volume := 1.0
var _priority := 0
var _pan_stereo := 0.0
var _spatial_blend := 0.0
var _max_distance := 100.0
var _doppler_level := 1.0
var _paused_position := 0.0
var _is_paused := false
var _is_fading_out := false
var _fade_tween: Tween


func _init() -> void:
	finished.connect(_on_finished)


func get_playing() -> bool:
	return playing


func get_length() -> float:
	if stream == null:
		return 0.0

	return stream.get_length()


func get_time() -> float:
	return get_playback_position()


func set_time(value: float) -> void:
	seek(value)


func get_mute() -> bool:
	return _mute


func set_mute(value: bool) -> void:
	_mute = value
	_apply_volume()


func get_priority() -> int:
	return _priority


func set_priority(value: int) -> void:
	_priority = value


func get_volume() -> float:
	return _volume


func set_volume(value: float) -> void:
	_volume = clampf(value, 0.0, 1.0)
	_apply_volume()


func get_pitch() -> float:
	return pitch_scale


func set_pitch(value: float) -> void:
	pitch_scale = clampf(value, 0.01, 4.0)


func get_pan_stereo() -> float:
	return _pan_stereo


func set_pan_stereo(value: float) -> void:
	_pan_stereo = value


func get_spatial_blend() -> float:
	return _spatial_blend


func set_spatial_blend(value: float) -> void:
	_spatial_blend = value


func get_max_distance() -> float:
	return _max_distance


func set_max_distance(value: float) -> void:
	_max_distance = value


func get_doppler_level() -> float:
	return _doppler_level


func set_doppler_level(value: float) -> void:
	_doppler_level = value


func play_sound(fade_in_seconds: float) -> void:
	_kill_fade_tween()
	_is_paused = false
	play()
	if fade_in_seconds > 0.0:
		_fade_in(fade_in_seconds)


func stop_sound(fade_out_seconds: float) -> void:
	if not playing and not _is_paused:
		return

	_kill_fade_tween()
	if fade_out_seconds > 0.0 and playing:
		_fade_out(fade_out_seconds, func() -> void:
			stop()
			_is_paused = false
		)
	else:
		stop()
		_is_paused = false


func pause_sound(fade_out_seconds: float) -> void:
	if not playing or _is_paused:
		return

	_paused_position = get_playback_position()
	_is_paused = true
	_kill_fade_tween()
	if fade_out_seconds > 0.0:
		_fade_out(fade_out_seconds, stop)
	else:
		stop()


func resume_sound(fade_in_seconds: float) -> void:
	if not _is_paused:
		return

	_kill_fade_tween()
	play(_paused_position)
	_is_paused = false
	if fade_in_seconds > 0.0:
		_fade_in(fade_in_seconds)


func reset() -> void:
	_kill_fade_tween()
	stop()
	stream = null
	_mute = false
	_volume = 1.0
	volume_db = 0.0
	pitch_scale = 1.0
	_priority = 0
	_pan_stereo = 0.0
	_spatial_blend = 0.0
	_max_distance = 100.0
	_doppler_level = 1.0
	_paused_position = 0.0
	_is_paused = false
	_is_fading_out = false


func set_sound_asset(sound_asset: Variant) -> bool:
	var audio_stream := sound_asset as AudioStream
	if audio_stream == null:
		return false

	stream = audio_stream
	return true


func _apply_volume() -> void:
	if _mute:
		volume_db = MUTE_VOLUME_DB
	else:
		volume_db = linear_to_db(_volume)


func _fade_in(duration: float) -> void:
	_kill_fade_tween()
	volume_db = MUTE_VOLUME_DB
	var tree := get_tree()
	if tree == null:
		_apply_volume()
		return

	var target_db := MUTE_VOLUME_DB if _mute else linear_to_db(_volume)
	_fade_tween = tree.create_tween()
	_fade_tween.tween_property(self, "volume_db", target_db, duration)
	_fade_tween.tween_callback(func() -> void: _fade_tween = null)


func _fade_out(duration: float, on_complete: Callable = Callable()) -> void:
	_kill_fade_tween()
	_is_fading_out = true
	var tree := get_tree()
	if tree == null:
		_is_fading_out = false
		if on_complete.is_valid():
			on_complete.call()
		return

	_fade_tween = tree.create_tween()
	_fade_tween.tween_property(self, "volume_db", MUTE_VOLUME_DB, duration)
	_fade_tween.tween_callback(func() -> void:
		_is_fading_out = false
		_fade_tween = null
		if on_complete.is_valid():
			on_complete.call()
	)


func _kill_fade_tween() -> void:
	if _fade_tween != null:
		_fade_tween.kill()
		_fade_tween = null

	_is_fading_out = false


func _stream_loops() -> bool:
	if stream is AudioStreamWAV:
		return (stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED
	if stream is AudioStreamOggVorbis:
		return (stream as AudioStreamOggVorbis).loop
	if stream is AudioStreamMP3:
		return (stream as AudioStreamMP3).loop

	return false


func _on_finished() -> void:
	if _is_fading_out or _is_paused:
		return

	# 循环声音播放结束后仍会继续播放，不需要复位代理。
	if _stream_loops():
		return

	reset_sound_agent.emit()
