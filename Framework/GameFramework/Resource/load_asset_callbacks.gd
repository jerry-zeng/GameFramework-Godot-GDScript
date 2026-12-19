class_name LoadAssetCallbacks
extends RefCounted
## 加载资源回调函数集。
## Godot 资源系统自动处理依赖，因此没有 Unity 式的依赖资源回调。

## 签名：(asset_name: String, asset: Variant, duration: float, user_data: Variant)
var on_success: Callable
## 签名：(asset_name: String, status: LoadResourceStatus.Status, error_message: String, user_data: Variant)
var on_failure: Callable
## 签名：(asset_name: String, progress: float, user_data: Variant)
var on_update: Callable


func _init(p_on_success: Callable, p_on_failure: Callable = Callable(), p_on_update: Callable = Callable()) -> void:
	on_success = p_on_success
	on_failure = p_on_failure
	on_update = p_on_update
