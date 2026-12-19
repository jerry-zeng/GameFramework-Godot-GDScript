class_name PlaySoundFailureEventArgs
extends GameEventArgs
## 播放声音失败事件参数。

const ID := GameEventId.PLAY_SOUND_FAILURE

var serial_id: int
var sound_asset_name: String
var sound_group_name: String
var play_sound_params: PlaySoundParams
var error_code: PlaySoundErrorCode.Code
var error_message: String
var user_data: Variant


func _init(
	p_serial_id: int,
	p_sound_asset_name: String,
	p_sound_group_name: String,
	p_play_sound_params: PlaySoundParams,
	p_error_code: PlaySoundErrorCode.Code,
	p_error_message: String,
	p_user_data: Variant
) -> void:
	serial_id = p_serial_id
	sound_asset_name = p_sound_asset_name
	sound_group_name = p_sound_group_name
	play_sound_params = p_play_sound_params
	error_code = p_error_code
	error_message = p_error_message
	user_data = p_user_data


func get_id() -> int:
	return ID
