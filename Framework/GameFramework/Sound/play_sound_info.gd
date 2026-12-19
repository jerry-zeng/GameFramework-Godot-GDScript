class_name PlaySoundInfo
extends RefCounted
## 播放声音请求信息，作为加载资源时的用户数据传递。

var serial_id: int
var sound_group: SoundGroup
var play_sound_params: PlaySoundParams
var user_data: Variant


static func create(
	p_serial_id: int,
	p_sound_group: SoundGroup,
	p_play_sound_params: PlaySoundParams,
	p_user_data: Variant
) -> PlaySoundInfo:
	var play_sound_info := PlaySoundInfo.new()
	play_sound_info.serial_id = p_serial_id
	play_sound_info.sound_group = p_sound_group
	play_sound_info.play_sound_params = p_play_sound_params
	play_sound_info.user_data = p_user_data
	return play_sound_info
