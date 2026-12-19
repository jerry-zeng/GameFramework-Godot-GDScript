class_name SceneManager
extends GameFrameworkModule
## 场景管理器。

signal load_scene_success(e: LoadSceneSuccessEventArgs)
signal load_scene_failure(e: LoadSceneFailureEventArgs)
signal load_scene_update(e: LoadSceneUpdateEventArgs)
signal unload_scene_success(e: UnloadSceneSuccessEventArgs)
## 卸载链是同步完成的，因此该信号目前不会被触发，保留以对齐 C# 版的事件接口。
signal unload_scene_failure(e: UnloadSceneFailureEventArgs)

const DEFAULT_PRIORITY := 0

var _loaded_scene_asset_names: Array[String] = []
var _loading_scene_asset_names: Array[String] = []
var _unloading_scene_asset_names: Array[String] = []
var _loaded_scene_instances: Dictionary = {}
var _load_asset_callbacks: LoadAssetCallbacks
var _resource_manager: ResourceManager
var _scene_helper: SceneHelperBase


func _init() -> void:
	priority = 2
	_load_asset_callbacks = LoadAssetCallbacks.new(_load_asset_success_callback, _load_asset_failure_callback, _load_asset_update_callback)


func set_resource_manager(resource_manager: ResourceManager) -> void:
	if resource_manager == null:
		push_error("Resource manager is invalid.")
		return

	_resource_manager = resource_manager


func set_scene_helper(scene_helper: SceneHelperBase) -> void:
	if scene_helper == null:
		push_error("Scene helper is invalid.")
		return

	_scene_helper = scene_helper


func get_scene_instance(scene_asset_name: String) -> Variant:
	if scene_asset_name.is_empty():
		push_error("Scene asset name is invalid.")
		return null

	return _loaded_scene_instances.get(scene_asset_name)


func scene_is_loaded(scene_asset_name: String) -> bool:
	if scene_asset_name.is_empty():
		push_error("Scene asset name is invalid.")
		return false

	return _loaded_scene_asset_names.has(scene_asset_name)


func scene_is_loading(scene_asset_name: String) -> bool:
	if scene_asset_name.is_empty():
		push_error("Scene asset name is invalid.")
		return false

	return _loading_scene_asset_names.has(scene_asset_name)


func scene_is_unloading(scene_asset_name: String) -> bool:
	if scene_asset_name.is_empty():
		push_error("Scene asset name is invalid.")
		return false

	return _unloading_scene_asset_names.has(scene_asset_name)


func get_loaded_scene_asset_names() -> Array[String]:
	return _loaded_scene_asset_names.duplicate()


func get_loading_scene_asset_names() -> Array[String]:
	return _loading_scene_asset_names.duplicate()


func get_unloading_scene_asset_names() -> Array[String]:
	return _unloading_scene_asset_names.duplicate()


func has_scene(scene_asset_name: String) -> bool:
	if _resource_manager == null:
		return false

	return _resource_manager.has_asset(scene_asset_name) != HasAssetResult.Result.NOT_EXIST


## 加载场景，参数非法或场景状态冲突时返回 false。
func load_scene(scene_asset_name: String, priority: int = DEFAULT_PRIORITY, user_data: Variant = null) -> bool:
	if scene_asset_name.is_empty():
		push_error("Scene asset name is invalid.")
		return false

	if _resource_manager == null:
		push_error("You must set resource manager first.")
		return false

	if _scene_helper == null:
		push_error("You must set scene helper first.")
		return false

	if scene_is_unloading(scene_asset_name):
		push_error("Scene asset '%s' is being unloaded." % scene_asset_name)
		return false

	if scene_is_loading(scene_asset_name):
		push_error("Scene asset '%s' is being loaded." % scene_asset_name)
		return false

	if scene_is_loaded(scene_asset_name):
		push_error("Scene asset '%s' is already loaded." % scene_asset_name)
		return false

	_loading_scene_asset_names.append(scene_asset_name)
	_resource_manager.load_asset(scene_asset_name, priority, _load_asset_callbacks, user_data)
	return true


## 卸载场景，参数非法或场景状态冲突时返回 false。
func unload_scene(scene_asset_name: String, user_data: Variant = null) -> bool:
	if scene_asset_name.is_empty():
		push_error("Scene asset name is invalid.")
		return false

	if _resource_manager == null:
		push_error("You must set resource manager first.")
		return false

	if scene_is_unloading(scene_asset_name):
		push_error("Scene asset '%s' is being unloaded." % scene_asset_name)
		return false

	if scene_is_loading(scene_asset_name):
		push_error("Scene asset '%s' is being loaded." % scene_asset_name)
		return false

	if not scene_is_loaded(scene_asset_name):
		push_error("Scene asset '%s' is not loaded yet." % scene_asset_name)
		return false

	_unloading_scene_asset_names.append(scene_asset_name)
	# 原版 Unity GF 此处由资源管理器的 UnloadScene 驱动回调；
	# GGF 的资源管理器精简后未保留该成员，改为同步完成卸载链。
	_unload_scene_success_callback(scene_asset_name, user_data)
	return true


func shutdown() -> void:
	for scene_asset_name in _loaded_scene_asset_names.duplicate():
		if scene_is_unloading(scene_asset_name):
			continue

		unload_scene(scene_asset_name)

	_loaded_scene_asset_names.clear()
	_loading_scene_asset_names.clear()
	_unloading_scene_asset_names.clear()
	_loaded_scene_instances.clear()


func _load_asset_success_callback(scene_asset_name: String, scene_asset: Variant, duration: float, user_data: Variant) -> void:
	_loading_scene_asset_names.erase(scene_asset_name)
	_loaded_scene_asset_names.append(scene_asset_name)

	var scene_instance: Variant = null
	if is_instance_valid(_scene_helper):
		scene_instance = _scene_helper.instantiate_scene(scene_asset)
		if scene_instance != null:
			_loaded_scene_instances[scene_asset_name] = scene_instance

	if not load_scene_success.get_connections().is_empty():
		load_scene_success.emit(LoadSceneSuccessEventArgs.new(scene_asset_name, duration, scene_instance, user_data))


func _load_asset_failure_callback(scene_asset_name: String, status: LoadResourceStatus.Status, error_message: String, user_data: Variant) -> void:
	_loading_scene_asset_names.erase(scene_asset_name)
	var append_error_message := "Load scene failure, scene asset name '%s', status '%s', error message '%s'." % [
		scene_asset_name,
		LoadResourceStatus.Status.keys()[status],
		error_message
	]

	if load_scene_failure.get_connections().is_empty():
		push_error(append_error_message)
		return

	load_scene_failure.emit(LoadSceneFailureEventArgs.new(scene_asset_name, append_error_message, user_data))


func _load_asset_update_callback(scene_asset_name: String, progress: float, user_data: Variant) -> void:
	if load_scene_update.get_connections().is_empty():
		return

	load_scene_update.emit(LoadSceneUpdateEventArgs.new(scene_asset_name, progress, user_data))


func _unload_scene_success_callback(scene_asset_name: String, user_data: Variant) -> void:
	_unloading_scene_asset_names.erase(scene_asset_name)
	_loaded_scene_asset_names.erase(scene_asset_name)

	if _loaded_scene_instances.has(scene_asset_name):
		var scene_instance: Variant = _loaded_scene_instances[scene_asset_name]
		# 组件退树后辅助器与场景实例都可能已被释放，此时无需再走释放流程。
		if is_instance_valid(_scene_helper) and is_instance_valid(scene_instance):
			_scene_helper.release_scene(null, scene_instance)
		_loaded_scene_instances.erase(scene_asset_name)

	if not unload_scene_success.get_connections().is_empty():
		unload_scene_success.emit(UnloadSceneSuccessEventArgs.new(scene_asset_name, user_data))
