class_name ResourceLoadHelperBase
extends Node
## 资源加载辅助器基类，抽象资源与二进制的加载操作，便于替换加载实现。


## 检查资源是否存在。
func asset_exists(_asset_name: String) -> bool:
	push_error("Resource load helper must override asset_exists.")
	return false


## 检查文件是否存在。
func file_exists(_asset_name: String) -> bool:
	push_error("Resource load helper must override file_exists.")
	return false


## 获取二进制文件长度，不存在时返回 -1。
func get_binary_length(_asset_name: String) -> int:
	push_error("Resource load helper must override get_binary_length.")
	return -1


## 发起异步资源加载。
func load_asset_async(_asset_name: String) -> void:
	push_error("Resource load helper must override load_asset_async.")


## 轮询资源加载状态，progress 是只含一个 0.0~1.0 浮点值的数组。
func get_load_status(_asset_name: String, _progress: Array) -> LoadResourceStatus.Status:
	push_error("Resource load helper must override get_load_status.")
	return LoadResourceStatus.Status.ASSET_ERROR


## 获取加载完成的资源对象。
func get_asset(_asset_name: String) -> Variant:
	push_error("Resource load helper must override get_asset.")
	return null


## 同步读取二进制文件，失败时返回 null。返回 Variant 而非 PackedByteArray，
## 这样才能区分“读取失败”和“文件内容为空”。
func load_binary(_asset_name: String) -> Variant:
	push_error("Resource load helper must override load_binary.")
	return null


## 异步读取二进制文件，完成后调用 on_success(bytes) 或 on_error(message)。
func load_binary_async(_asset_name: String, _on_success: Callable, _on_error: Callable) -> void:
	push_error("Resource load helper must override load_binary_async.")
