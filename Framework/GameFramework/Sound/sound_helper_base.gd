class_name SoundHelperBase
extends Node
## 声音辅助器基类，负责声音资源的释放。


func release_sound_asset(_sound_asset: Variant) -> void:
	push_error("Sound helper does not implement 'release_sound_asset'.")
