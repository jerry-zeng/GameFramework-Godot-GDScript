class_name SceneComponent
extends GameFrameworkComponent
## 场景组件。

const DEFAULT_PRIORITY := 0

## 每个加载请求的等待器，按场景资源名登记，结果写在字段上供 await 之后读取。
class SceneAwaiter:
	extends RefCounted

	signal completed

	var instance: Variant = null
	var error_message: String = ""
	## 回调可能在发起加载的同一调用栈内完成，await 之前就已结束，此时不能再等待信号。
	var finished := false


@export var scene_helper: Script = DefaultSceneHelper
@export var enable_load_scene_success_event := true
@export var enable_load_scene_update := true
@export var enable_load_scene_failure_event := true
@export var enable_unload_scene_success_event := true

var _scene_manager: SceneManager
var _event_component: EventComponent
var _loading_tasks: Dictionary = {}


func on_init() -> void:
	super.on_init()
	_scene_manager = GameFrameworkEntry.get_module(SceneManager) as SceneManager
	if _scene_manager == null:
		GFLog.fatal("Scene manager is invalid.")
		return

	_event_component = GameEntry.get_component(EventComponent) as EventComponent
	if _event_component == null:
		GFLog.fatal("Event component is invalid.")
		return

	_scene_manager.load_scene_success.connect(_on_load_scene_success)
	_scene_manager.load_scene_failure.connect(_on_load_scene_failure)
	_scene_manager.load_scene_update.connect(_on_load_scene_update)
	_scene_manager.unload_scene_success.connect(_on_unload_scene_success)


func on_enter() -> void:
	super.on_enter()
	if _scene_manager == null:
		return

	_scene_manager.set_resource_manager(GameFrameworkEntry.get_module(ResourceManager) as ResourceManager)

	var helper := scene_helper.new() as SceneHelperBase
	if helper == null:
		GFLog.fatal("Can not create scene helper.")
		return

	helper.name = GFScript.get_class_name(scene_helper)
	add_child(helper)
	_scene_manager.set_scene_helper(helper)


func on_exit_tree() -> void:
	# 关闭时补全所有挂起的场景加载任务，避免 await 调用方永久挂起。
	var pending := _loading_tasks.values()
	_loading_tasks.clear()
	for awaiter: SceneAwaiter in pending:
		_complete(awaiter, null, "Scene component is shutting down.")

	if _scene_manager != null:
		if _scene_manager.load_scene_success.is_connected(_on_load_scene_success):
			_scene_manager.load_scene_success.disconnect(_on_load_scene_success)
		if _scene_manager.load_scene_failure.is_connected(_on_load_scene_failure):
			_scene_manager.load_scene_failure.disconnect(_on_load_scene_failure)
		if _scene_manager.load_scene_update.is_connected(_on_load_scene_update):
			_scene_manager.load_scene_update.disconnect(_on_load_scene_update)
		if _scene_manager.unload_scene_success.is_connected(_on_unload_scene_success):
			_scene_manager.unload_scene_success.disconnect(_on_unload_scene_success)
		_scene_manager = null

	super.on_exit_tree()


func is_scene_loaded(asset_path: String) -> bool:
	return _scene_manager.scene_is_loaded(asset_path)


func is_scene_loading(asset_path: String) -> bool:
	return _scene_manager.scene_is_loading(asset_path)


func get_loaded_scene(asset_path: String) -> Node:
	return _scene_manager.get_scene_instance(asset_path) as Node


func load_scene(
	scene_asset_name: String,
	mode: LoadSceneMode.Mode = LoadSceneMode.Mode.SINGLE,
	priority: int = DEFAULT_PRIORITY,
	user_data: Variant = null
) -> void:
	if mode == LoadSceneMode.Mode.SINGLE:
		unload_all_scenes()

	_scene_manager.load_scene(scene_asset_name, priority, user_data)


## 加载场景并等待结果，失败时返回 null 并记录错误。
func load_scene_async(
	scene_asset_name: String,
	mode: LoadSceneMode.Mode = LoadSceneMode.Mode.SINGLE,
	priority: int = DEFAULT_PRIORITY,
	user_data: Variant = null
) -> Node:
	if scene_asset_name.is_empty():
		GFLog.error("[SceneComponent] Scene asset path is invalid.")
		return null

	if mode == LoadSceneMode.Mode.SINGLE:
		unload_all_scenes()

	# 先登记再发起加载：加载失败时回调会在当前调用栈内同步触发。
	var awaiter := SceneAwaiter.new()
	_loading_tasks[scene_asset_name] = awaiter
	if not _scene_manager.load_scene(scene_asset_name, priority, user_data):
		_loading_tasks.erase(scene_asset_name)
		return null

	if not awaiter.finished:
		await awaiter.completed

	if not awaiter.error_message.is_empty():
		GFLog.error("[SceneComponent] %s" % awaiter.error_message)
		return null

	return awaiter.instance as Node


func unload_scene(asset_path: String, user_data: Variant = null) -> void:
	_scene_manager.unload_scene(asset_path, user_data)


func unload_all_scenes() -> void:
	for asset_path in _scene_manager.get_loaded_scene_asset_names():
		unload_scene(asset_path)

	# 场景被整体卸载后，仍在加载中的请求不会再有回调，按失败完结避免调用方挂起。
	var pending := _loading_tasks.values()
	_loading_tasks.clear()
	for awaiter: SceneAwaiter in pending:
		_complete(awaiter, null, "All scenes are unloaded.")


## 从场景资源路径提取场景节点名。
static func get_scene_name(asset_path: String) -> String:
	if asset_path.is_empty():
		return "Scene"

	var name_start := asset_path.rfind("/") + 1
	var name_end := asset_path.rfind(".")
	if name_end < name_start:
		name_end = asset_path.length()

	return asset_path.substr(name_start, name_end - name_start)


func _complete(awaiter: SceneAwaiter, instance: Variant, error_message: String) -> void:
	if awaiter.finished:
		return

	awaiter.finished = true
	awaiter.instance = instance
	awaiter.error_message = error_message
	awaiter.completed.emit()


func _on_load_scene_success(e: LoadSceneSuccessEventArgs) -> void:
	var instance := e.scene_instance as Node
	if instance != null:
		instance.name = get_scene_name(e.scene_asset_name)
		add_child(instance)

	var awaiter := _loading_tasks.get(e.scene_asset_name) as SceneAwaiter
	if awaiter != null:
		_loading_tasks.erase(e.scene_asset_name)
		if instance != null:
			_complete(awaiter, instance, "")
		else:
			_complete(awaiter, null, "Scene instance for '%s' is null." % e.scene_asset_name)

	if enable_load_scene_success_event and instance != null:
		_event_component.fire(self, e)


func _on_load_scene_failure(e: LoadSceneFailureEventArgs) -> void:
	GFLog.warning("Load scene failure, asset '%s', msg '%s'." % [e.scene_asset_name, e.error_message])

	var awaiter := _loading_tasks.get(e.scene_asset_name) as SceneAwaiter
	if awaiter != null:
		_loading_tasks.erase(e.scene_asset_name)
		_complete(awaiter, null, e.error_message)

	if enable_load_scene_failure_event:
		_event_component.fire(self, e)


func _on_load_scene_update(e: LoadSceneUpdateEventArgs) -> void:
	if enable_load_scene_update:
		_event_component.fire(self, e)


func _on_unload_scene_success(e: UnloadSceneSuccessEventArgs) -> void:
	if enable_unload_scene_success_event:
		_event_component.fire(self, e)
