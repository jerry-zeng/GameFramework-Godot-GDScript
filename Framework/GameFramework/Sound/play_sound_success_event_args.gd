class_name PlaySoundSuccessEventArgs
extends GameEventArgs
## 播放声音成功事件参数。

const ID := GameEventId.PLAY_SOUND_SUCCESS

var serial_id: int
var sound_asset_name: String
var sound_agent: Variant
var duration: float
var user_data: Variant


func _init(
	p_serial_id: int,
	p_sound_asset_name: String,
	p_sound_agent: Variant,
	p_duration: float,
	p_user_data: Variant
) -> void:
	serial_id = p_serial_id
	sound_asset_name = p_sound_asset_name
	sound_agent = p_sound_agent
	duration = p_duration
	user_data = p_user_data


func get_id() -> int:
	return ID
