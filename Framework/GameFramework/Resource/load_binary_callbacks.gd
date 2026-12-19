class_name LoadBinaryCallbacks
extends RefCounted
## 加载二进制资源回调函数集。

## 签名：(binary_asset_name: String, bytes: PackedByteArray, duration: float, user_data: Variant)
var on_success: Callable
## 签名：(binary_asset_name: String, status: LoadResourceStatus.Status, error_message: String, user_data: Variant)
var on_failure: Callable


func _init(p_on_success: Callable, p_on_failure: Callable = Callable()) -> void:
	on_success = p_on_success
	on_failure = p_on_failure
