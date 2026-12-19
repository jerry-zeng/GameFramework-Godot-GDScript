class_name DefaultResourceLoadHelper
extends ResourceLoadHelperBase
## 默认资源加载辅助器，基于 Godot ResourceLoader 与 FileAccess。


func asset_exists(asset_name: String) -> bool:
	return ResourceLoader.exists(asset_name)


func file_exists(asset_name: String) -> bool:
	return FileAccess.file_exists(asset_name)


func get_binary_length(asset_name: String) -> int:
	if not FileAccess.file_exists(asset_name):
		return -1

	var file := FileAccess.open(asset_name, FileAccess.READ)
	if file == null:
		return -1

	return file.get_length()


func load_asset_async(asset_name: String) -> void:
	ResourceLoader.load_threaded_request(asset_name)


func get_asset(asset_name: String) -> Variant:
	return ResourceLoader.load_threaded_get(asset_name)


func load_binary(asset_name: String) -> Variant:
	var file := FileAccess.open(asset_name, FileAccess.READ)
	if file == null:
		return null
	return file.get_buffer(file.get_length())


## 读取本身是同步的；让出一帧再读，保证调用方不会在发起请求的同一调用栈内被回调。
func load_binary_async(asset_name: String, on_success: Callable, on_error: Callable) -> void:
	await get_tree().process_frame

	if not is_inside_tree():
		return

	var bytes: Variant = load_binary(asset_name)
	if bytes == null:
		on_error.call("File '%s' does not exist." % asset_name)
	else:
		on_success.call(bytes)


func get_load_status(asset_name: String, progress: Array) -> LoadResourceStatus.Status:
	match ResourceLoader.load_threaded_get_status(asset_name, progress):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return LoadResourceStatus.Status.IN_PROGRESS

		ResourceLoader.THREAD_LOAD_LOADED:
			return LoadResourceStatus.Status.SUCCESS

	return LoadResourceStatus.Status.ASSET_ERROR
