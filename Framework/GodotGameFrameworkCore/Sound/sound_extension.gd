class_name SoundExtension
extends RefCounted
## 声音组件的常用播放封装。GDScript 没有扩展方法，这里统一用静态方法并显式传入组件。


static func play_bgm(component: SoundComponent, sound_asset_name: String, user_data: Variant = null) -> int:
	var group := component.get_sound_group(SoundComponent.DEFAULT_MUSIC_GROUP)
	if group != null:
		group.stop_all_loaded_sounds()

	return component.play_sound(sound_asset_name, SoundComponent.DEFAULT_MUSIC_GROUP, 0, null, user_data)


static func play_sfx(component: SoundComponent, sound_asset_name: String, user_data: Variant = null) -> int:
	return component.play_sound(sound_asset_name, SoundComponent.DEFAULT_SFX_GROUP, 0, null, user_data)


static func play_ui_sound(component: SoundComponent, sound_asset_name: String, user_data: Variant = null) -> int:
	return component.play_sound(sound_asset_name, SoundComponent.DEFAULT_UI_GROUP, 0, null, user_data)


static func stop_bgm(component: SoundComponent, fade_out_seconds: float = PlaySoundParams.DEFAULT_FADE_OUT_SECONDS) -> void:
	var group := component.get_sound_group(SoundComponent.DEFAULT_MUSIC_GROUP)
	if group != null:
		group.stop_all_loaded_sounds(fade_out_seconds)


static func stop_sfx(component: SoundComponent, fade_out_seconds: float = PlaySoundParams.DEFAULT_FADE_OUT_SECONDS) -> void:
	var group := component.get_sound_group(SoundComponent.DEFAULT_SFX_GROUP)
	if group != null:
		group.stop_all_loaded_sounds(fade_out_seconds)


## 设置声音组音量并写入设置存档。
static func set_volume(component: SoundComponent, bus: String, volume: float) -> void:
	var group := component.get_sound_group(bus)
	if group == null:
		GFLog.error("SoundComponent: SetVolume(%s, %s) failed, group is null." % [bus, volume])
		return

	group.volume = volume
	GF.setting().set_float(bus, volume)
	GF.setting().save_settings()
