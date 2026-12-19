class_name SoundGroup
extends RefCounted
## 声音组，管理组内的声音代理并挑选播放用的代理。

var name: String
var avoid_being_replaced_by_same_priority := false
var _mute := false
var _volume := 1.0
var _helper: SoundGroupHelperBase
var _sound_agents: Array[SoundAgent] = []
## play_sound 失败时的错误码，供管理器读取。
var last_error_code: PlaySoundErrorCode.Code = PlaySoundErrorCode.Code.UNKNOWN


func _init(p_name: String, p_helper: SoundGroupHelperBase) -> void:
	if p_name.is_empty():
		push_error("Sound group name is invalid.")
		return

	if p_helper == null:
		push_error("Sound group helper is invalid.")
		return

	name = p_name
	_helper = p_helper


var sound_agent_count: int:
	get:
		return _sound_agents.size()


var mute: bool:
	get:
		return _mute
	set(value):
		_mute = value
		for sound_agent in _sound_agents:
			sound_agent.refresh_mute()


var volume: float:
	get:
		return _volume
	set(value):
		_volume = value
		for sound_agent in _sound_agents:
			sound_agent.refresh_volume()


var helper: SoundGroupHelperBase:
	get:
		return _helper


func add_sound_agent_helper(sound_helper: SoundHelperBase, sound_agent_helper: SoundAgentHelperBase) -> void:
	_sound_agents.append(SoundAgent.new(self, sound_helper, sound_agent_helper))


## 播放声音，成功时返回声音代理，失败时返回 null 并把错误码写入 last_error_code。
func play_sound(serial_id: int, sound_asset: Variant, play_sound_params: PlaySoundParams) -> SoundAgent:
	var candidate_agent: SoundAgent = null
	for sound_agent in _sound_agents:
		if not sound_agent.is_playing:
			candidate_agent = sound_agent
			break

		if sound_agent.priority < play_sound_params.priority:
			if candidate_agent == null or sound_agent.priority < candidate_agent.priority:
				candidate_agent = sound_agent
		elif not avoid_being_replaced_by_same_priority and sound_agent.priority == play_sound_params.priority:
			if candidate_agent == null or sound_agent.set_sound_asset_time < candidate_agent.set_sound_asset_time:
				candidate_agent = sound_agent

	if candidate_agent == null:
		last_error_code = PlaySoundErrorCode.Code.IGNORED_DUE_TO_LOW_PRIORITY
		return null

	if not candidate_agent.set_sound_asset(sound_asset):
		last_error_code = PlaySoundErrorCode.Code.SET_SOUND_ASSET_FAILURE
		return null

	candidate_agent.serial_id = serial_id
	candidate_agent.time = play_sound_params.time
	candidate_agent.mute_in_sound_group = play_sound_params.mute_in_sound_group
	candidate_agent.priority = play_sound_params.priority
	candidate_agent.volume_in_sound_group = play_sound_params.volume_in_sound_group
	candidate_agent.pitch = play_sound_params.pitch
	candidate_agent.pan_stereo = play_sound_params.pan_stereo
	candidate_agent.spatial_blend = play_sound_params.spatial_blend
	candidate_agent.max_distance = play_sound_params.max_distance
	candidate_agent.doppler_level = play_sound_params.doppler_level
	candidate_agent.play(play_sound_params.fade_in_seconds)
	return candidate_agent


func stop_sound(serial_id: int, fade_out_seconds: float) -> bool:
	for sound_agent in _sound_agents:
		if sound_agent.serial_id != serial_id:
			continue

		sound_agent.stop(fade_out_seconds)
		return true

	return false


func pause_sound(serial_id: int, fade_out_seconds: float) -> bool:
	for sound_agent in _sound_agents:
		if sound_agent.serial_id != serial_id:
			continue

		sound_agent.pause(fade_out_seconds)
		return true

	return false


func resume_sound(serial_id: int, fade_in_seconds: float) -> bool:
	for sound_agent in _sound_agents:
		if sound_agent.serial_id != serial_id:
			continue

		sound_agent.resume(fade_in_seconds)
		return true

	return false


func stop_all_loaded_sounds(fade_out_seconds: float = PlaySoundParams.DEFAULT_FADE_OUT_SECONDS) -> void:
	for sound_agent in _sound_agents:
		if sound_agent.is_playing:
			sound_agent.stop(fade_out_seconds)
