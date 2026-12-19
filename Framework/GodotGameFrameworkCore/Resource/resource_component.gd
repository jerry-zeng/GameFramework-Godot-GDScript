class_name ResourceComponent
extends GameFrameworkComponent
## 资源组件。

const DEFAULT_PRIORITY := 0

## 每个加载请求的等待器，按路径登记，结果写在字段上供 await 之后读取。
class AssetAwaiter:
    extends RefCounted

    signal completed

    var asset: Variant = null
    var error_message: String = ""


class BinaryAwaiter:
    extends RefCounted

    signal completed

    var bytes: Variant = null
    var error_message: String = ""


@export var resource_load_helper: Script = DefaultResourceLoadHelper
@export var resource_mode: ResourceMode.Mode = ResourceMode.Mode.PACKAGE
@export var update_setting_res: UpdateSettingRes
@export_range(0, 20, 1) var agent_count := 10
@export_range(0, 10, 1) var binary_agent_count := 2

var _resource_manager: ResourceManager
var _event_component: EventComponent
var _load_asset_callbacks: LoadAssetCallbacks
var _asset_awaiters: Dictionary = {}
var _binary_awaiters: Array[BinaryAwaiter] = []


func on_init() -> void:
    super.on_init()
    _resource_manager = GameFrameworkEntry.get_module(ResourceManager) as ResourceManager
    if _resource_manager == null:
        GFLog.fatal("Resource manager is invalid.")

    _event_component = GameEntry.get_component(EventComponent) as EventComponent
    _load_asset_callbacks = LoadAssetCallbacks.new(_on_load_asset_success, _on_load_asset_failure, _on_load_asset_update)

    _resource_manager.set_resource_mode(resource_mode)
    process_mode = Node.PROCESS_MODE_ALWAYS

    # 创建资源加载辅助器并注入管理器，必须在创建加载代理之前。
    var helper := resource_load_helper.new() as ResourceLoadHelperBase
    if helper != null:
        helper.name = GFScript.get_class_name(resource_load_helper)
        add_child(helper)
        _resource_manager.set_resource_load_helper(helper)
    else:
        GFLog.error("[ResourceComponent] Can not create resource load helper '%s'." % resource_load_helper)

    _resource_manager.set_load_asset_agent_count(agent_count)
    _resource_manager.set_load_binary_agent_count(binary_agent_count)
    GFLog.info("[ResourceComponent] Initialized. Mode: %s, AssetAgents: %d, BinaryAgents: %d" % [ResourceMode.Mode.keys()[resource_mode - 1], agent_count, binary_agent_count])


func on_exit_tree() -> void:
    # 关闭时补全所有挂起的加载请求，避免 await 调用方永久挂起。
    # 先清空再唤醒，防止续体在遍历期间重入修改字典。
    var pending := _asset_awaiters.values()
    _asset_awaiters.clear()
    for awaiter: AssetAwaiter in pending:
        awaiter.error_message = "Resource component is shutting down."
        awaiter.completed.emit()

    pending = _binary_awaiters.duplicate()
    _binary_awaiters.clear()
    for awaiter: BinaryAwaiter in pending:
        awaiter.error_message = "Resource component is shutting down."
        awaiter.completed.emit()

    _resource_manager = null
    super.on_exit_tree()


## 检查资源或文件是否存在。
func exists(path: String) -> bool:
    return not path.is_empty() and (ResourceLoader.exists(path) or FileAccess.file_exists(path))


## 同步加载资源，不存在或失败时返回 null。
func load_asset(path: String) -> Variant:
    if path.is_empty() or not ResourceLoader.exists(path):
        return null

    return ResourceLoader.load(path)


## 异步加载资源，失败时返回 null 并记录错误。
func load_asset_async(path: String, priority: int = DEFAULT_PRIORITY, user_data: Variant = null) -> Variant:
    if path.is_empty():
        GFLog.error("[ResourceComponent] load_asset_async: path is null or empty.")
        return null

    if not ResourceLoader.exists(path):
        GFLog.error("[ResourceComponent] Resource '%s' does not exist." % path)
        return null

    if _asset_awaiters.has(path):
        # 保持原有语义：同路径并发请求直接报“加载中”，不做合并。
        GFLog.error("[ResourceComponent] Resource '%s' is already being loaded." % path)
        return null

    # 先登记再发起加载：加载可能在当前调用栈内同步触发回调，
    # 若先加载后登记，回调会找不到等待器，请求永远不完成。
    var awaiter := AssetAwaiter.new()
    _asset_awaiters[path] = awaiter
    _resource_manager.load_asset(path, priority, _load_asset_callbacks, user_data)

    await awaiter.completed
    if not awaiter.error_message.is_empty():
        GFLog.error("[ResourceComponent] load_asset_async failed: %s" % awaiter.error_message)
        return null

    return awaiter.asset


## 同步加载二进制文件，不存在时返回 null。小文件可用，大文件请用 load_binary_async。
func load_binary(path: String) -> Variant:
    if path.is_empty() or not FileAccess.file_exists(path):
        return null

    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        GFLog.warning("[ResourceComponent] load_binary failed: %s" % error_string(FileAccess.get_open_error()))
        return null

    return file.get_buffer(file.get_length())


## 异步加载二进制文件，失败时返回 null 并记录错误。
func load_binary_async(path: String) -> Variant:
    if path.is_empty():
        return null

    if not FileAccess.file_exists(path):
        GFLog.error("[ResourceComponent] Binary '%s' does not exist." % path)
        return null

    var awaiter := BinaryAwaiter.new()
    _binary_awaiters.append(awaiter)

    var on_success := func(_binary_asset_name: String, bytes: Variant, _duration: float, _user_data: Variant) -> void:
        awaiter.bytes = bytes
        awaiter.completed.emit()

    var on_failure := func(binary_asset_name: String, status: LoadResourceStatus.Status, error_message: String, _user_data: Variant) -> void:
        awaiter.error_message = "load_binary_async failed: %s %s %s" % [binary_asset_name, LoadResourceStatus.Status.keys()[status], error_message]
        awaiter.completed.emit()

    _resource_manager.load_binary_async(path, LoadBinaryCallbacks.new(on_success, on_failure), null)

    await awaiter.completed
    _binary_awaiters.erase(awaiter)
    if not awaiter.error_message.is_empty():
        GFLog.error("[ResourceComponent] %s" % awaiter.error_message)
        return null

    return awaiter.bytes


## 同步加载文本文件，不存在时返回 null。
func load_text(path: String) -> Variant:
    if path.is_empty() or not FileAccess.file_exists(path):
        return null

    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        GFLog.warning("[ResourceComponent] load_text failed: %s" % error_string(FileAccess.get_open_error()))
        return null

    return file.get_as_text()


func _on_load_asset_success(asset_name: String, asset: Variant, _duration: float, _user_data: Variant) -> void:
    # 先移除再完成：续体可能在唤醒内同步执行，此时仍登记着会被误判为“加载中”。
    var awaiter := _asset_awaiters.get(asset_name) as AssetAwaiter
    if awaiter == null:
        return

    _asset_awaiters.erase(asset_name)
    awaiter.asset = asset
    awaiter.completed.emit()


func _on_load_asset_failure(asset_name: String, status: LoadResourceStatus.Status, error_message: String, _user_data: Variant) -> void:
    var awaiter := _asset_awaiters.get(asset_name) as AssetAwaiter
    if awaiter == null:
        return

    _asset_awaiters.erase(asset_name)
    awaiter.error_message = "%s %s %s" % [asset_name, LoadResourceStatus.Status.keys()[status], error_message]
    awaiter.completed.emit()


func _on_load_asset_update(_asset_name: String, _progress: float, _user_data: Variant) -> void:
    pass
