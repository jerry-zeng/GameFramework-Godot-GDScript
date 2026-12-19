class_name LoadSceneFailureEventArgs
extends GameEventArgs
## 加载场景失败事件参数。

const ID := GameEventId.LOAD_SCENE_FAILURE

var scene_asset_name: String
var error_message: String
var user_data: Variant


func _init(p_scene_asset_name: String, p_error_message: String, p_user_data: Variant) -> void:
	scene_asset_name = p_scene_asset_name
	error_message = p_error_message
	user_data = p_user_data


func get_id() -> int:
	return ID
