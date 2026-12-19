class_name UIManager
extends GameFrameworkModule
## 界面管理器。

signal open_ui_form_success(e: OpenUIFormSuccessEventArgs)
signal open_ui_form_failure(e: OpenUIFormFailureEventArgs)
signal open_ui_form_update(e: OpenUIFormUpdateEventArgs)
signal close_ui_form_complete(e: CloseUIFormCompleteEventArgs)

const DEFAULT_PRIORITY := 0
## 打开界面失败时返回的序列编号。
const INVALID_SERIAL_ID := -1

## 界面组名称 -> UIGroup。
var _ui_groups: Dictionary = {}
## 序列编号 -> 界面资源名称。
var _ui_forms_being_loaded: Dictionary = {}
## 加载完成后需要直接释放的序列编号集合。
var _ui_forms_to_release_on_load: Dictionary = {}
var _recycle_queue: Array = []
var _load_asset_callbacks: LoadAssetCallbacks
var _object_pool_manager: ObjectPoolManager
var _resource_manager: ResourceManager
var _instance_pool: ObjectPool
var _ui_form_helper: UIFormHelperBase
var _serial := 0
var _is_shutdown := false


func _init() -> void:
    _load_asset_callbacks = LoadAssetCallbacks.new(_load_asset_success_callback, _load_asset_failure_callback, _load_asset_update_callback)


var ui_group_count: int:
    get:
        return _ui_groups.size()


var instance_auto_release_interval: float:
    get:
        return _instance_pool.auto_release_interval
    set(value):
        _instance_pool.auto_release_interval = value


var instance_capacity: int:
    get:
        return _instance_pool.capacity
    set(value):
        _instance_pool.capacity = value


var instance_expire_time: float:
    get:
        return _instance_pool.expire_time
    set(value):
        _instance_pool.expire_time = value


var instance_priority: int:
    get:
        return _instance_pool.priority
    set(value):
        _instance_pool.priority = value


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
    while not _recycle_queue.is_empty():
        var ui_form: Variant = _recycle_queue.pop_front()
        # 界面实例可能随组件退树一并释放，此时直接跳过回收。
        if not is_instance_valid(ui_form):
            continue

        ui_form.on_recycle()
        _instance_pool.unspawn_target(ui_form.handle)

    for ui_group: UIGroup in _ui_groups.values():
        ui_group.update(elapse_seconds, real_elapse_seconds)


func shutdown() -> void:
    _is_shutdown = true
    close_all_loaded_ui_forms()
    _ui_groups.clear()
    _ui_forms_being_loaded.clear()
    _ui_forms_to_release_on_load.clear()
    _recycle_queue.clear()


func set_object_pool_manager(object_pool_manager: ObjectPoolManager) -> void:
    if object_pool_manager == null:
        push_error("Object pool manager is invalid.")
        return

    _object_pool_manager = object_pool_manager
    _instance_pool = object_pool_manager.create_object_pool(UIFormInstanceObject, "UI Instance Pool", false)


func set_resource_manager(resource_manager: ResourceManager) -> void:
    if resource_manager == null:
        push_error("Resource manager is invalid.")
        return

    _resource_manager = resource_manager


func set_ui_form_helper(ui_form_helper: UIFormHelperBase) -> void:
    if ui_form_helper == null:
        push_error("UI form helper is invalid.")
        return

    _ui_form_helper = ui_form_helper


func has_ui_group(ui_group_name: String) -> bool:
    if ui_group_name.is_empty():
        push_error("UI group name is invalid.")
        return false

    return _ui_groups.has(ui_group_name)


func get_ui_group(ui_group_name: String) -> UIGroup:
    if ui_group_name.is_empty():
        push_error("UI group name is invalid.")
        return null

    return _ui_groups.get(ui_group_name) as UIGroup


func get_all_ui_groups() -> Array:
    return _ui_groups.values()


func add_ui_group(ui_group_name: String, ui_group_depth: int, ui_group_helper: UIGroupHelperBase) -> bool:
    if ui_group_name.is_empty():
        push_error("UI group name is invalid.")
        return false

    if ui_group_helper == null:
        push_error("UI group helper is invalid.")
        return false

    if has_ui_group(ui_group_name):
        return false

    _ui_groups[ui_group_name] = UIGroup.new(ui_group_name, ui_group_depth, ui_group_helper)
    return true


func has_ui_form(serial_id: int) -> bool:
    for ui_group: UIGroup in _ui_groups.values():
        if ui_group.has_ui_form(serial_id):
            return true

    return false


func has_ui_form_asset(ui_form_asset_name: String) -> bool:
    if ui_form_asset_name.is_empty():
        push_error("UI form asset name is invalid.")
        return false

    for ui_group: UIGroup in _ui_groups.values():
        if ui_group.has_ui_form_asset(ui_form_asset_name):
            return true

    return false


func get_ui_form(serial_id: int) -> Variant:
    for ui_group: UIGroup in _ui_groups.values():
        var ui_form: Variant = ui_group.get_ui_form(serial_id)
        if ui_form != null:
            return ui_form

    return null


func get_ui_form_by_asset_name(ui_form_asset_name: String) -> Variant:
    if ui_form_asset_name.is_empty():
        push_error("UI form asset name is invalid.")
        return null

    for ui_group: UIGroup in _ui_groups.values():
        var ui_form: Variant = ui_group.get_ui_form_by_asset_name(ui_form_asset_name)
        if ui_form != null:
            return ui_form

    return null


func get_ui_forms(ui_form_asset_name: String) -> Array:
    if ui_form_asset_name.is_empty():
        push_error("UI form asset name is invalid.")
        return []

    var results: Array = []
    for ui_group: UIGroup in _ui_groups.values():
        results.append_array(ui_group.get_ui_forms(ui_form_asset_name))

    return results


func get_all_loaded_ui_forms() -> Array:
    var results: Array = []
    for ui_group: UIGroup in _ui_groups.values():
        results.append_array(ui_group.get_all_ui_forms())

    return results


func get_all_loading_ui_form_serial_ids() -> Array[int]:
    var results: Array[int] = []
    for serial_id: int in _ui_forms_being_loaded.keys():
        results.append(serial_id)

    return results


func is_loading_ui_form(serial_id: int) -> bool:
    return _ui_forms_being_loaded.has(serial_id)


func is_loading_ui_form_asset(ui_form_asset_name: String) -> bool:
    if ui_form_asset_name.is_empty():
        push_error("UI form asset name is invalid.")
        return false

    return _ui_forms_being_loaded.values().has(ui_form_asset_name)


func is_valid_ui_form(ui_form: Variant) -> bool:
    if ui_form == null:
        return false

    return has_ui_form(ui_form.serial_id)


## 打开界面，返回序列编号，参数非法时返回 INVALID_SERIAL_ID。
func open_ui_form(
    ui_form_asset_name: String,
    ui_group_name: String,
    priority: int = DEFAULT_PRIORITY,
    pause_covered_ui_form: bool = false,
    user_data: Variant = null
) -> int:
    if _resource_manager == null:
        push_error("You must set resource manager first.")
        return INVALID_SERIAL_ID

    if _instance_pool == null:
        push_error("You must set object pool manager first.")
        return INVALID_SERIAL_ID

    if not is_instance_valid(_ui_form_helper):
        push_error("You must set UI form helper first.")
        return INVALID_SERIAL_ID

    if ui_form_asset_name.is_empty():
        push_error("UI form asset name is invalid.")
        return INVALID_SERIAL_ID

    if ui_group_name.is_empty():
        push_error("UI group name is invalid.")
        return INVALID_SERIAL_ID

    var ui_group := get_ui_group(ui_group_name)
    if ui_group == null:
        push_error("UI group '%s' is not exist." % ui_group_name)
        return INVALID_SERIAL_ID

    _serial += 1
    var serial_id := _serial
    var ui_form_instance_object := _instance_pool.spawn(ui_form_asset_name) as UIFormInstanceObject
    if ui_form_instance_object == null:
        _ui_forms_being_loaded[serial_id] = ui_form_asset_name
        _resource_manager.load_asset(
            ui_form_asset_name,
            priority,
            _load_asset_callbacks,
            OpenUIFormInfo.create(serial_id, ui_group, pause_covered_ui_form, user_data)
        )
    else:
        _internal_open_ui_form(
            serial_id,
            ui_form_asset_name,
            ui_group,
            ui_form_instance_object.target,
            pause_covered_ui_form,
            false,
            0.0,
            user_data
        )

    return serial_id


func close_ui_form(serial_id: int, user_data: Variant = null) -> void:
    if is_loading_ui_form(serial_id):
        _ui_forms_to_release_on_load[serial_id] = true
        _ui_forms_being_loaded.erase(serial_id)
        return

    var ui_form: Variant = get_ui_form(serial_id)
    if ui_form == null:
        push_error("Can not find UI form '%d'." % serial_id)
        return

    close_ui_form_instance(ui_form, user_data)


func close_ui_form_instance(ui_form: Variant, user_data: Variant = null) -> void:
    if ui_form == null:
        push_error("UI form is invalid.")
        return

    var ui_group := ui_form.ui_group as UIGroup
    if ui_group == null:
        push_error("UI group is invalid.")
        return

    ui_group.remove_ui_form(ui_form)
    ui_form.on_close(_is_shutdown, user_data)
    ui_group.refresh()

    if not close_ui_form_complete.get_connections().is_empty():
        close_ui_form_complete.emit(CloseUIFormCompleteEventArgs.new(
            ui_form.serial_id,
            ui_form.ui_form_asset_name,
            ui_group,
            user_data
        ))

    _recycle_queue.append(ui_form)


func close_all_loaded_ui_forms(user_data: Variant = null) -> void:
    for ui_form: Variant in get_all_loaded_ui_forms():
        if not has_ui_form(ui_form.serial_id):
            continue

        close_ui_form_instance(ui_form, user_data)


func close_all_loading_ui_forms() -> void:
    for serial_id: int in _ui_forms_being_loaded.keys():
        _ui_forms_to_release_on_load[serial_id] = true

    _ui_forms_being_loaded.clear()


func refocus_ui_form(serial_id: int, user_data: Variant = null) -> void:
    var ui_form: Variant = get_ui_form(serial_id)
    if ui_form == null:
        push_error("Can not find UI form '%d'." % serial_id)
        return

    refocus_ui_form_instance(ui_form, user_data)


func refocus_ui_form_instance(ui_form: Variant, user_data: Variant = null) -> void:
    if ui_form == null:
        push_error("UI form is invalid.")
        return

    var ui_group := ui_form.ui_group as UIGroup
    if ui_group == null:
        push_error("UI group is invalid.")
        return

    ui_group.refocus_ui_form(ui_form, user_data)
    ui_group.refresh()
    ui_form.on_refocus(user_data)


func set_ui_form_instance_locked(ui_form_instance: Variant, locked: bool) -> void:
    if ui_form_instance == null:
        push_error("UI form instance is invalid.")
        return

    _instance_pool.set_locked_target(ui_form_instance, locked)


func set_ui_form_instance_priority(ui_form_instance: Variant, priority: int) -> void:
    if ui_form_instance == null:
        push_error("UI form instance is invalid.")
        return

    _instance_pool.set_priority_target(ui_form_instance, priority)


func _internal_open_ui_form(
    serial_id: int,
    ui_form_asset_name: String,
    ui_group: UIGroup,
    ui_form_instance: Variant,
    pause_covered_ui_form: bool,
    is_new_instance: bool,
    duration: float,
    user_data: Variant
) -> void:
    # 组件退树后辅助器可能已被释放，此时按创建失败处理。
    if not is_instance_valid(_ui_form_helper):
        _open_ui_form_failure(
            serial_id,
            ui_form_asset_name,
            ui_group.name,
            pause_covered_ui_form,
            "UI form helper is invalid.",
            user_data
        )
        return

    var ui_form: Variant = _ui_form_helper.create_ui_form(ui_form_instance, ui_group, user_data)
    if ui_form == null:
        _open_ui_form_failure(
            serial_id,
            ui_form_asset_name,
            ui_group.name,
            pause_covered_ui_form,
            "Can not create UI form in UI form helper.",
            user_data
        )
        return

    ui_form.on_init(serial_id, ui_form_asset_name, ui_group, pause_covered_ui_form, is_new_instance, user_data)
    ui_group.add_ui_form(ui_form)
    ui_form.on_open(user_data)
    ui_group.refresh()

    if not open_ui_form_success.get_connections().is_empty():
        open_ui_form_success.emit(OpenUIFormSuccessEventArgs.new(ui_form, duration, user_data))


func _open_ui_form_failure(
    serial_id: int,
    ui_form_asset_name: String,
    ui_group_name: String,
    pause_covered_ui_form: bool,
    error_message: String,
    user_data: Variant
) -> void:
    if open_ui_form_failure.get_connections().is_empty():
        push_error(error_message)
        return

    open_ui_form_failure.emit(OpenUIFormFailureEventArgs.new(
        serial_id,
        ui_form_asset_name,
        ui_group_name,
        pause_covered_ui_form,
        error_message,
        user_data
    ))


func _load_asset_success_callback(ui_form_asset_name: String, ui_form_asset: Variant, duration: float, user_data: Variant) -> void:
    var open_ui_form_info := user_data as OpenUIFormInfo
    if open_ui_form_info == null:
        push_error("Open UI form info is invalid.")
        return

    if _ui_forms_to_release_on_load.has(open_ui_form_info.serial_id):
        _ui_forms_to_release_on_load.erase(open_ui_form_info.serial_id)
        # 加载期间被关闭：补发失败事件，避免组件层的等待器永久挂起。
        _open_ui_form_failure(
            open_ui_form_info.serial_id,
            ui_form_asset_name,
            open_ui_form_info.ui_group.name,
            open_ui_form_info.pause_covered_ui_form,
            "Load UI form '%s' cancelled by CloseUIForm." % ui_form_asset_name,
            open_ui_form_info.user_data
        )
        if is_instance_valid(_ui_form_helper):
            _ui_form_helper.release_ui_form(ui_form_asset, null)
        return

    _ui_forms_being_loaded.erase(open_ui_form_info.serial_id)
    var ui_form_instance_object: UIFormInstanceObject = null
    if is_instance_valid(_ui_form_helper):
        ui_form_instance_object = UIFormInstanceObject.create(
            ui_form_asset_name,
            ui_form_asset,
            _ui_form_helper.instantiate_ui_form(ui_form_asset),
            _ui_form_helper
        )

    if ui_form_instance_object == null:
        _open_ui_form_failure(
            open_ui_form_info.serial_id,
            ui_form_asset_name,
            open_ui_form_info.ui_group.name,
            open_ui_form_info.pause_covered_ui_form,
            "Can not instantiate UI form '%s'." % ui_form_asset_name,
            open_ui_form_info.user_data
        )
        return

    _instance_pool.register(ui_form_instance_object, true)
    _internal_open_ui_form(
        open_ui_form_info.serial_id,
        ui_form_asset_name,
        open_ui_form_info.ui_group,
        ui_form_instance_object.target,
        open_ui_form_info.pause_covered_ui_form,
        true,
        duration,
        open_ui_form_info.user_data
    )


func _load_asset_failure_callback(ui_form_asset_name: String, status: LoadResourceStatus.Status, error_message: String, user_data: Variant) -> void:
    var open_ui_form_info := user_data as OpenUIFormInfo
    if open_ui_form_info == null:
        push_error("Open UI form info is invalid.")
        return

    var cancelled := _ui_forms_to_release_on_load.has(open_ui_form_info.serial_id)
    if cancelled:
        _ui_forms_to_release_on_load.erase(open_ui_form_info.serial_id)

    _ui_forms_being_loaded.erase(open_ui_form_info.serial_id)
    _open_ui_form_failure(
        open_ui_form_info.serial_id,
        ui_form_asset_name,
        open_ui_form_info.ui_group.name,
        open_ui_form_info.pause_covered_ui_form,
        "Load UI form failure, asset name '%s', status '%s', error message '%s'.%s" % [
            ui_form_asset_name,
            LoadResourceStatus.Status.keys()[status],
            error_message,
            " (cancelled by CloseUIForm)" if cancelled else ""
        ],
        open_ui_form_info.user_data
    )


func _load_asset_update_callback(ui_form_asset_name: String, progress: float, user_data: Variant) -> void:
    var open_ui_form_info := user_data as OpenUIFormInfo
    if open_ui_form_info == null:
        push_error("Open UI form info is invalid.")
        return

    if open_ui_form_update.get_connections().is_empty():
        return

    open_ui_form_update.emit(OpenUIFormUpdateEventArgs.new(
        open_ui_form_info.serial_id,
        ui_form_asset_name,
        open_ui_form_info.ui_group.name,
        open_ui_form_info.pause_covered_ui_form,
        progress,
        open_ui_form_info.user_data
    ))
