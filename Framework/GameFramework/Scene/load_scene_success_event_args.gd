class_name LoadSceneSuccessEventArgs
extends GameEventArgs
## 加载场景成功事件参数。

const ID := GameEventId.LOAD_SCENE_SUCCESS

var scene_asset_name: String
var duration: float
var scene_instance: Variant
var user_data: Variant


func _init(p_scene_asset_name: String, p_duration: float, p_scene_instance: Variant, p_user_data: Variant) -> void:
	scene_asset_name = p_scene_asset_name
	duration = p_duration
	scene_instance = p_scene_instance
	user_data = p_user_data


func get_id() -> int:
	return ID
