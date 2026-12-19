class_name UnloadSceneFailureEventArgs
extends GameEventArgs
## 卸载场景失败事件参数。

const ID := GameEventId.UNLOAD_SCENE_FAILURE

var scene_asset_name: String
var user_data: Variant


func _init(p_scene_asset_name: String, p_user_data: Variant) -> void:
	scene_asset_name = p_scene_asset_name
	user_data = p_user_data


func get_id() -> int:
	return ID
