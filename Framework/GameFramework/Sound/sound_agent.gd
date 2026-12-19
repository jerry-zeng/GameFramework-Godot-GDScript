class_name SoundAgent
extends RefCounted
## 声音代理，包装一个声音代理辅助器并叠加声音组的静音与音量。

var sound_group: SoundGroup
var serial_id := 0
var sound_asset: Variant
## 设置声音资源的时刻，用于同优先级替换时挑选最早设置的代理。
var set_sound_asset_time := 0
var _sound_helper: SoundHelperBase
var _helper: SoundAgentHelperBase
var _mute_in_sound_group := false
var _volume_in_sound_group := 1.0


func _init(p_sound_group: SoundGroup, p_sound_helper: SoundHelperBase, p_sound_agent_helper: SoundAgentHelperBase) -> void:
	if p_sound_group == null:
		push_error("Sound group is invalid.")
		return

	if p_sound_helper == null:
		push_error("Sound helper is invalid.")
		return

	if p_sound_agent_helper == null:
		push_error("Sound agent helper is invalid.")
		return

	sound_group = p_sound_group
	_sound_helper = p_sound_helper
	_helper = p_sound_agent_helper
	_helper.reset_sound_agent.connect(reset)
	reset()


var helper: SoundAgentHelperBase:
	get:
		return _helper


var is_playing: bool:
	get:
		return _helper.get_playing()


var length: float:
	get:
		return _helper.get_length()


var time: float:
	get:
		return _helper.get_time()
	set(value):
		_helper.set_time(value)


var mute: bool:
	get:
		return _helper.get_mute()


var mute_in_sound_group: bool:
	get:
		return _mute_in_sound_group
	set(value):
		_mute_in_sound_group = value
		refresh_mute()


var priority: int:
	get:
		return _helper.get_priority()
	set(value):
		_helper.set_priority(value)


var volume: float:
	get:
		return _helper.get_volume()


var volume_in_sound_group: float:
	get:
		return _volume_in_sound_group
	set(value):
		_volume_in_sound_group = value
		refresh_volume()


var pitch: float:
	get:
		return _helper.get_pitch()
	set(value):
		_helper.set_pitch(value)


var pan_stereo: float:
	get:
		return _helper.get_pan_stereo()
	set(value):
		_helper.set_pan_stereo(value)


var spatial_blend: float:
	get:
		return _helper.get_spatial_blend()
	set(value):
		_helper.set_spatial_blend(value)


var max_distance: float:
	get:
		return _helper.get_max_distance()
	set(value):
		_helper.set_max_distance(value)


var doppler_level: float:
	get:
		return _helper.get_doppler_level()
	set(value):
		_helper.set_doppler_level(value)


func play(fade_in_seconds: float = PlaySoundParams.DEFAULT_FADE_IN_SECONDS) -> void:
	_helper.play_sound(fade_in_seconds)


func stop(fade_out_seconds: float = PlaySoundParams.DEFAULT_FADE_OUT_SECONDS) -> void:
	_helper.stop_sound(fade_out_seconds)


func pause(fade_out_seconds: float = PlaySoundParams.DEFAULT_FADE_OUT_SECONDS) -> void:
	_helper.pause_sound(fade_out_seconds)


func resume(fade_in_seconds: float = PlaySoundParams.DEFAULT_FADE_IN_SECONDS) -> void:
	_helper.resume_sound(fade_in_seconds)


func reset() -> void:
	if sound_asset != null:
		if is_instance_valid(_sound_helper):
			_sound_helper.release_sound_asset(sound_asset)
		sound_asset = null

	set_sound_asset_time = 0
	# 组件退树后辅助器可能已被释放，此时无需再复位。
	if not is_instance_valid(_helper):
		return

	_helper.set_time(PlaySoundParams.DEFAULT_TIME)
	mute_in_sound_group = PlaySoundParams.DEFAULT_MUTE
	priority = PlaySoundParams.DEFAULT_PRIORITY
	volume_in_sound_group = PlaySoundParams.DEFAULT_VOLUME
	pitch = PlaySoundParams.DEFAULT_PITCH
	pan_stereo = PlaySoundParams.DEFAULT_PAN_STEREO
	spatial_blend = PlaySoundParams.DEFAULT_SPATIAL_BLEND
	max_distance = PlaySoundParams.DEFAULT_MAX_DISTANCE
	doppler_level = PlaySoundParams.DEFAULT_DOPPLER_LEVEL
	_helper.reset()


func set_sound_asset(p_sound_asset: Variant) -> bool:
	reset()
	if not is_instance_valid(_helper):
		return false

	sound_asset = p_sound_asset
	set_sound_asset_time = Time.get_ticks_usec()
	return _helper.set_sound_asset(p_sound_asset)


func refresh_mute() -> void:
	if not is_instance_valid(_helper) or sound_group == null:
		return

	_helper.set_mute(sound_group.mute or _mute_in_sound_group)


func refresh_volume() -> void:
	if not is_instance_valid(_helper) or sound_group == null:
		return

	_helper.set_volume(sound_group.volume * _volume_in_sound_group)
