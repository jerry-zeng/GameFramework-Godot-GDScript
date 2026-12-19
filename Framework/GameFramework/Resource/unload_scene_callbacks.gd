class_name UnloadSceneCallbacks
extends RefCounted
## 卸载场景回调函数集。

## 签名：(scene_asset_name: String, user_data: Variant)
var on_success: Callable
## 签名：(scene_asset_name: String, user_data: Variant)
var on_failure: Callable


func _init(p_on_success: Callable, p_on_failure: Callable = Callable()) -> void:
	on_success = p_on_success
	on_failure = p_on_failure
