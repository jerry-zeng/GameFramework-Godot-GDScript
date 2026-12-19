class_name LoadSceneUpdateEventArgs
extends GameEventArgs
## 加载场景更新事件参数。

const ID := GameEventId.LOAD_SCENE_UPDATE

var scene_asset_name: String
var progress: float
var user_data: Variant


func _init(p_scene_asset_name: String, p_progress: float, p_user_data: Variant) -> void:
	scene_asset_name = p_scene_asset_name
	progress = p_progress
	user_data = p_user_data


func get_id() -> int:
	return ID
