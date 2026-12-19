class_name ResourceManager
extends GameFrameworkModule
## 资源管理器。

const GAME_FRAMEWORK_VERSION_DATA := "GameFrameworkVersion.dat"
const SUB_PACK := "subpackages"
const DEFAULT_PRIORITY := 0

## 当前本地缓存的版本清单，与 user://GameFrameworkVersion.dat 同步。
## 由更新流程在加载后写入，全局统一从此读取。
static var local_pack_version_list: PackVersionList

var _asset_task_pool := TaskPool.new()
var _binary_task_pool := TaskPool.new()
var _resource_load_helper: ResourceLoadHelperBase
var _resource_mode: ResourceMode.Mode = ResourceMode.Mode.PACKAGE


var resource_mode: ResourceMode.Mode:
	get:
		return _resource_mode


var total_asset_agent_count: int:
	get:
		return _asset_task_pool.total_agent_count


var free_asset_agent_count: int:
	get:
		return _asset_task_pool.free_agent_count


var working_asset_agent_count: int:
	get:
		return _asset_task_pool.working_agent_count


var waiting_asset_task_count: int:
	get:
		return _asset_task_pool.waiting_task_count


var total_binary_agent_count: int:
	get:
		return _binary_task_pool.total_agent_count


var free_binary_agent_count: int:
	get:
		return _binary_task_pool.free_agent_count


var working_binary_agent_count: int:
	get:
		return _binary_task_pool.working_agent_count


var waiting_binary_task_count: int:
	get:
		return _binary_task_pool.waiting_task_count


func set_resource_mode(mode: ResourceMode.Mode) -> void:
	_resource_mode = mode


## 设置资源加载辅助器，须在设置加载代理数量之前调用。
func set_resource_load_helper(resource_load_helper: ResourceLoadHelperBase) -> void:
	_resource_load_helper = resource_load_helper


## 最大并发加载数即代理数量，TaskPool 负责优先级调度与并发控制。
func set_load_asset_agent_count(agent_count: int) -> void:
	var current_count := _asset_task_pool.total_agent_count
	# 幂等：模块静态复用，场景重载时会重复调用，达到目标即返回以避免代理累积。
	if current_count >= agent_count:
		return

	for i in range(current_count, agent_count):
		_asset_task_pool.add_agent(LoadAssetAgent.new(_resource_load_helper))


func set_load_binary_agent_count(agent_count: int) -> void:
	var current_count := _binary_task_pool.total_agent_count
	if current_count >= agent_count:
		return

	for i in range(current_count, agent_count):
		_binary_task_pool.add_agent(LoadBinaryAgent.new(_resource_load_helper))


func has_asset(asset_name: String) -> HasAssetResult.Result:
	if asset_name.is_empty():
		return HasAssetResult.Result.NOT_EXIST

	if _resource_load_helper == null:
		return HasAssetResult.Result.NOT_EXIST

	if _resource_load_helper.asset_exists(asset_name):
		return HasAssetResult.Result.ASSET_ON_DISK

	if asset_name.ends_with(".bytes") and _resource_load_helper.file_exists(asset_name):
		return HasAssetResult.Result.BINARY_ON_DISK

	return HasAssetResult.Result.NOT_EXIST


func get_binary_length(binary_asset_name: String) -> int:
	if _resource_load_helper == null:
		return -1
	return _resource_load_helper.get_binary_length(binary_asset_name)


## 异步加载资源，TaskPool 按优先级降序调度，代理不足时排队等待。
func load_asset(asset_name: String, priority: int, callbacks: LoadAssetCallbacks, user_data: Variant) -> void:
	if asset_name.is_empty():
		_notify_asset_failure(callbacks, asset_name, LoadResourceStatus.Status.NOT_EXIST, "Asset name is invalid.", user_data)
		return

	if _resource_load_helper == null or not _resource_load_helper.asset_exists(asset_name):
		_notify_asset_failure(callbacks, asset_name, LoadResourceStatus.Status.NOT_EXIST, "Asset '%s' does not exist." % asset_name, user_data)
		return

	_asset_task_pool.add_task(LoadAssetTask.create(asset_name, priority, callbacks, user_data))


## 同步加载二进制资源，仅用于小文件，大文件请用 load_binary_async。
func load_binary(binary_asset_name: String, callbacks: LoadBinaryCallbacks, user_data: Variant) -> void:
	if binary_asset_name.is_empty():
		_notify_binary_failure(callbacks, binary_asset_name, LoadResourceStatus.Status.NOT_EXIST, "Binary asset name is invalid.", user_data)
		return

	if _resource_load_helper == null or not _resource_load_helper.file_exists(binary_asset_name):
		_notify_binary_failure(callbacks, binary_asset_name, LoadResourceStatus.Status.NOT_EXIST, "Binary asset '%s' does not exist." % binary_asset_name, user_data)
		return

	var bytes: Variant = _resource_load_helper.load_binary(binary_asset_name)
	if bytes == null:
		_notify_binary_failure(callbacks, binary_asset_name, LoadResourceStatus.Status.ASSET_ERROR, "Read binary asset '%s' failed." % binary_asset_name, user_data)
		return

	if callbacks.on_success.is_valid():
		callbacks.on_success.call(binary_asset_name, bytes, 0.0, user_data)


## 异步加载二进制文件，适合大文件读取场景，避免阻塞主线程。
func load_binary_async(binary_asset_name: String, callbacks: LoadBinaryCallbacks, user_data: Variant) -> void:
	if binary_asset_name.is_empty():
		_notify_binary_failure(callbacks, binary_asset_name, LoadResourceStatus.Status.NOT_EXIST, "Binary asset name is invalid.", user_data)
		return

	if _resource_load_helper == null or not _resource_load_helper.file_exists(binary_asset_name):
		_notify_binary_failure(callbacks, binary_asset_name, LoadResourceStatus.Status.NOT_EXIST, "Binary asset '%s' does not exist." % binary_asset_name, user_data)
		return

	_binary_task_pool.add_task(LoadBinaryTask.create(binary_asset_name, callbacks, user_data))


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	_asset_task_pool.update(elapse_seconds, real_elapse_seconds)
	_binary_task_pool.update(elapse_seconds, real_elapse_seconds)


func shutdown() -> void:
	_asset_task_pool.shutdown()
	_binary_task_pool.shutdown()
	_resource_load_helper = null


static func _notify_asset_failure(callbacks: LoadAssetCallbacks, asset_name: String, status: LoadResourceStatus.Status, error_message: String, user_data: Variant) -> void:
	if callbacks != null and callbacks.on_failure.is_valid():
		callbacks.on_failure.call(asset_name, status, error_message, user_data)


static func _notify_binary_failure(callbacks: LoadBinaryCallbacks, binary_asset_name: String, status: LoadResourceStatus.Status, error_message: String, user_data: Variant) -> void:
	if callbacks != null and callbacks.on_failure.is_valid():
		callbacks.on_failure.call(binary_asset_name, status, error_message, user_data)
