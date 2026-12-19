class_name SoundManager
extends GameFrameworkModule
## 声音管理器。

signal play_sound_success(e: PlaySoundSuccessEventArgs)
signal play_sound_failure(e: PlaySoundFailureEventArgs)
signal play_sound_update(e: PlaySoundUpdateEventArgs)

const DEFAULT_PRIORITY := 0
## 播放声音失败时返回的序列编号。
const INVALID_SERIAL_ID := -1

## 声音组名称 -> SoundGroup。
var _sound_groups: Dictionary = {}
var _sounds_being_loaded: Array[int] = []
## 加载完成后需要直接释放的序列编号集合。
var _sounds_to_release_on_load: Dictionary = {}
var _load_asset_callbacks: LoadAssetCallbacks
var _resource_manager: ResourceManager
var _sound_helper: SoundHelperBase
var _serial := 0


func _init() -> void:
	_load_asset_callbacks = LoadAssetCallbacks.new(_load_asset_success_callback, _load_asset_failure_callback, _load_asset_update_callback)


var sound_group_count: int:
	get:
		return _sound_groups.size()


func shutdown() -> void:
	stop_all_loaded_sounds()
	_sound_groups.clear()
	_sounds_being_loaded.clear()
	_sounds_to_release_on_load.clear()


func set_resource_manager(resource_manager: ResourceManager) -> void:
	if resource_manager == null:
		push_error("Resource manager is invalid.")
		return

	_resource_manager = resource_manager


func set_sound_helper(sound_helper: SoundHelperBase) -> void:
	if sound_helper == null:
		push_error("Sound helper is invalid.")
		return

	_sound_helper = sound_helper


func has_sound_group(sound_group_name: String) -> bool:
	if sound_group_name.is_empty():
		push_error("Sound group name is invalid.")
		return false

	return _sound_groups.has(sound_group_name)


func get_sound_group(sound_group_name: String) -> SoundGroup:
	if sound_group_name.is_empty():
		push_error("Sound group name is invalid.")
		return null

	return _sound_groups.get(sound_group_name) as SoundGroup


func get_all_sound_groups() -> Array:
	return _sound_groups.values()


func add_sound_group(
	sound_group_name: String,
	avoid_being_replaced_by_same_priority: bool,
	sound_group_mute: bool,
	sound_group_volume: float,
	sound_group_helper: SoundGroupHelperBase
) -> bool:
	if sound_group_name.is_empty():
		push_error("Sound group name is invalid.")
		return false

	if sound_group_helper == null:
		push_error("Sound group helper is invalid.")
		return false

	if has_sound_group(sound_group_name):
		return false

	var sound_group := SoundGroup.new(sound_group_name, sound_group_helper)
	sound_group.avoid_being_replaced_by_same_priority = avoid_being_replaced_by_same_priority
	sound_group.mute = sound_group_mute
	sound_group.volume = sound_group_volume
	_sound_groups[sound_group_name] = sound_group
	return true


func add_sound_agent_helper(sound_group_name: String, sound_agent_helper: SoundAgentHelperBase) -> void:
	if not is_instance_valid(_sound_helper):
		push_error("You must set sound helper first.")
		return

	var sound_group := get_sound_group(sound_group_name)
	if sound_group == null:
		push_error("Sound group '%s' is not exist." % sound_group_name)
		return

	sound_group.add_sound_agent_helper(_sound_helper, sound_agent_helper)


func get_all_loading_sound_serial_ids() -> Array[int]:
	return _sounds_being_loaded.duplicate()


func is_loading_sound(serial_id: int) -> bool:
	return _sounds_being_loaded.has(serial_id)


## 播放声音，返回序列编号，资源管理器或声音辅助器未就绪时返回 INVALID_SERIAL_ID。
func play_sound(
	sound_asset_name: String,
	sound_group_name: String,
	priority: int = DEFAULT_PRIORITY,
	play_sound_params: PlaySoundParams = null,
	user_data: Variant = null
) -> int:
	if _resource_manager == null:
		push_error("You must set resource manager first.")
		return INVALID_SERIAL_ID

	if not is_instance_valid(_sound_helper):
		push_error("You must set sound helper first.")
		return INVALID_SERIAL_ID

	if play_sound_params == null:
		play_sound_params = PlaySoundParams.create()

	_serial += 1
	var serial_id := _serial
	var sound_group := get_sound_group(sound_group_name)
	if sound_group == null:
		_play_sound_failure(
			serial_id,
			sound_asset_name,
			sound_group_name,
			play_sound_params,
			PlaySoundErrorCode.Code.SOUND_GROUP_NOT_EXIST,
			"Sound group '%s' is not exist." % sound_group_name,
			user_data
		)
		return serial_id

	if sound_group.sound_agent_count <= 0:
		_play_sound_failure(
			serial_id,
			sound_asset_name,
			sound_group_name,
			play_sound_params,
			PlaySoundErrorCode.Code.SOUND_GROUP_HAS_NO_AGENT,
			"Sound group '%s' is have no sound agent." % sound_group_name,
			user_data
		)
		return serial_id

	_sounds_being_loaded.append(serial_id)
	_resource_manager.load_asset(
		sound_asset_name,
		priority,
		_load_asset_callbacks,
		PlaySoundInfo.create(serial_id, sound_group, play_sound_params, user_data)
	)
	return serial_id


func stop_sound(serial_id: int, fade_out_seconds: float = PlaySoundParams.DEFAULT_FADE_OUT_SECONDS) -> bool:
	if is_loading_sound(serial_id):
		_sounds_to_release_on_load[serial_id] = true
		_sounds_being_loaded.erase(serial_id)
		return true

	for sound_group: SoundGroup in _sound_groups.values():
		if sound_group.stop_sound(serial_id, fade_out_seconds):
			return true

	return false


func stop_all_loaded_sounds(fade_out_seconds: float = PlaySoundParams.DEFAULT_FADE_OUT_SECONDS) -> void:
	for sound_group: SoundGroup in _sound_groups.values():
		sound_group.stop_all_loaded_sounds(fade_out_seconds)


func stop_all_loading_sounds() -> void:
	for serial_id in _sounds_being_loaded:
		_sounds_to_release_on_load[serial_id] = true

	_sounds_being_loaded.clear()


func pause_sound(serial_id: int, fade_out_seconds: float = PlaySoundParams.DEFAULT_FADE_OUT_SECONDS) -> void:
	for sound_group: SoundGroup in _sound_groups.values():
		if sound_group.pause_sound(serial_id, fade_out_seconds):
			return

	push_error("Can not find sound '%d'." % serial_id)


func resume_sound(serial_id: int, fade_in_seconds: float = PlaySoundParams.DEFAULT_FADE_IN_SECONDS) -> void:
	for sound_group: SoundGroup in _sound_groups.values():
		if sound_group.resume_sound(serial_id, fade_in_seconds):
			return

	push_error("Can not find sound '%d'." % serial_id)


func _play_sound_failure(
	serial_id: int,
	sound_asset_name: String,
	sound_group_name: String,
	play_sound_params: PlaySoundParams,
	error_code: PlaySoundErrorCode.Code,
	error_message: String,
	user_data: Variant
) -> void:
	if play_sound_failure.get_connections().is_empty():
		push_error(error_message)
		return

	play_sound_failure.emit(PlaySoundFailureEventArgs.new(
		serial_id,
		sound_asset_name,
		sound_group_name,
		play_sound_params,
		error_code,
		error_message,
		user_data
	))


func _load_asset_success_callback(sound_asset_name: String, sound_asset: Variant, duration: float, user_data: Variant) -> void:
	var play_sound_info := user_data as PlaySoundInfo
	if play_sound_info == null:
		push_error("Play sound info is invalid.")
		return

	_sounds_being_loaded.erase(play_sound_info.serial_id)
	if _sounds_to_release_on_load.has(play_sound_info.serial_id):
		_sounds_to_release_on_load.erase(play_sound_info.serial_id)
		if is_instance_valid(_sound_helper):
			_sound_helper.release_sound_asset(sound_asset)
		return

	var sound_agent := play_sound_info.sound_group.play_sound(
		play_sound_info.serial_id,
		sound_asset,
		play_sound_info.play_sound_params
	)
	if sound_agent != null:
		if not play_sound_success.get_connections().is_empty():
			play_sound_success.emit(PlaySoundSuccessEventArgs.new(
				play_sound_info.serial_id,
				sound_asset_name,
				sound_agent,
				duration,
				play_sound_info.user_data
			))
		return

	var error_code := play_sound_info.sound_group.last_error_code
	if is_instance_valid(_sound_helper):
		_sound_helper.release_sound_asset(sound_asset)

	_play_sound_failure(
		play_sound_info.serial_id,
		sound_asset_name,
		play_sound_info.sound_group.name,
		play_sound_info.play_sound_params,
		error_code,
		"Sound group '%s' play sound '%s' failure." % [play_sound_info.sound_group.name, sound_asset_name],
		play_sound_info.user_data
	)


func _load_asset_failure_callback(sound_asset_name: String, status: LoadResourceStatus.Status, error_message: String, user_data: Variant) -> void:
	var play_sound_info := user_data as PlaySoundInfo
	if play_sound_info == null:
		push_error("Play sound info is invalid.")
		return

	_sounds_being_loaded.erase(play_sound_info.serial_id)
	if _sounds_to_release_on_load.has(play_sound_info.serial_id):
		_sounds_to_release_on_load.erase(play_sound_info.serial_id)
		return

	_play_sound_failure(
		play_sound_info.serial_id,
		sound_asset_name,
		play_sound_info.sound_group.name,
		play_sound_info.play_sound_params,
		PlaySoundErrorCode.Code.LOAD_ASSET_FAILURE,
		"Load sound failure, asset name '%s', status '%s', error message '%s'." % [
			sound_asset_name,
			LoadResourceStatus.Status.keys()[status],
			error_message
		],
		play_sound_info.user_data
	)


func _load_asset_update_callback(sound_asset_name: String, progress: float, user_data: Variant) -> void:
	var play_sound_info := user_data as PlaySoundInfo
	if play_sound_info == null:
		push_error("Play sound info is invalid.")
		return

	if play_sound_update.get_connections().is_empty():
		return

	play_sound_update.emit(PlaySoundUpdateEventArgs.new(
		play_sound_info.serial_id,
		sound_asset_name,
		play_sound_info.sound_group.name,
		play_sound_info.play_sound_params,
		progress,
		play_sound_info.user_data
	))
