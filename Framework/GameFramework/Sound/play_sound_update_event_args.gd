class_name PlaySoundUpdateEventArgs
extends GameEventArgs
## 播放声音进度更新事件参数。

const ID := GameEventId.PLAY_SOUND_UPDATE

var serial_id: int
var sound_asset_name: String
var sound_group_name: String
var play_sound_params: PlaySoundParams
var progress: float
var user_data: Variant


func _init(
	p_serial_id: int,
	p_sound_asset_name: String,
	p_sound_group_name: String,
	p_play_sound_params: PlaySoundParams,
	p_progress: float,
	p_user_data: Variant
) -> void:
	serial_id = p_serial_id
	sound_asset_name = p_sound_asset_name
	sound_group_name = p_sound_group_name
	play_sound_params = p_play_sound_params
	progress = p_progress
	user_data = p_user_data


func get_id() -> int:
	return ID
