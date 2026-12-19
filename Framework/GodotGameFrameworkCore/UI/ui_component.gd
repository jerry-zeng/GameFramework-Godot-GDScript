class_name UIComponent
extends GameFrameworkComponent
## 界面组件。

const DEFAULT_PRIORITY := 0

## 每个打开请求的等待器，按序列编号登记，结果写在字段上供 await 之后读取。
class UIAwaiter:
	extends RefCounted

	signal completed

	var ui_form: Variant = null
	var error_message: String = ""
	## 回调可能在发起打开的同一调用栈内完成，await 之前就已结束，此时不能再等待信号。
	var finished := false


@export var ui_form_helper: Script = DefaultUIFormHelper
@export var ui_group_helper: Script = DefaultUIGroupHelper
@export var enable_open_ui_form_success_event := true
@export var enable_open_ui_form_failure_event := true
@export var enable_open_ui_form_update_event := false
@export var enable_close_ui_form_complete_event := true
@export var instance_auto_release_interval := 60.0:
	set(value):
		instance_auto_release_interval = value
		if _ui_manager != null:
			_ui_manager.instance_auto_release_interval = value
@export var instance_capacity := 16:
	set(value):
		instance_capacity = value
		if _ui_manager != null:
			_ui_manager.instance_capacity = value
@export var instance_expire_time := 60.0:
	set(value):
		instance_expire_time = value
		if _ui_manager != null:
			_ui_manager.instance_expire_time = value
@export var instance_priority := 0:
	set(value):
		instance_priority = value
		if _ui_manager != null:
			_ui_manager.instance_priority = value
@export var instance_root: Node
@export var ui_group_res: UIGroupRes

var _ui_manager: UIManager
var _event_component: EventComponent
## 序列编号 -> 等待器。
var _loading_tasks: Dictionary = {}
## 序列编号要等发起调用返回后才知晓，发起期间先放在这里，供同步回调取用。
var _opening_awaiter: UIAwaiter


func on_init() -> void:
	super.on_init()
	_ui_manager = GameFrameworkEntry.get_module(UIManager) as UIManager
	if _ui_manager == null:
		GFLog.fatal("UI manager is invalid.")
		return

	_event_component = GameEntry.get_component(EventComponent) as EventComponent
	if _event_component == null:
		GFLog.fatal("Event component is invalid.")
		return

	if enable_open_ui_form_success_event:
		_ui_manager.open_ui_form_success.connect(_on_open_ui_form_success)
	_ui_manager.open_ui_form_failure.connect(_on_open_ui_form_failure)
	if enable_open_ui_form_update_event:
		_ui_manager.open_ui_form_update.connect(_on_open_ui_form_update)
	if enable_close_ui_form_complete_event:
		_ui_manager.close_ui_form_complete.connect(_on_close_ui_form_complete)

	_ui_manager.set_resource_manager(GameFrameworkEntry.get_module(ResourceManager) as ResourceManager)
	_ui_manager.set_object_pool_manager(GameFrameworkEntry.get_module(ObjectPoolManager) as ObjectPoolManager)
	_ui_manager.instance_auto_release_interval = instance_auto_release_interval
	_ui_manager.instance_capacity = instance_capacity
	_ui_manager.instance_expire_time = instance_expire_time
	_ui_manager.instance_priority = instance_priority

	var helper := ui_form_helper.new() as UIFormHelperBase
	if helper == null:
		GFLog.fatal("Can not create UI form helper.")
		return

	helper.name = GFScript.get_class_name(ui_form_helper)
	add_child(helper)
	_ui_manager.set_ui_form_helper(helper)

	if instance_root == null:
		instance_root = find_child("InstanceRoot", true, false)
		if instance_root == null:
			var canvas_layer := CanvasLayer.new()
			canvas_layer.name = "InstanceRoot"
			add_child(canvas_layer)
			instance_root = canvas_layer


func on_exit_tree() -> void:
	# 关闭时补全所有挂起的打开请求，避免 await 调用方永久挂起。
	var pending := _loading_tasks.values()
	_loading_tasks.clear()
	for awaiter: UIAwaiter in pending:
		_complete(awaiter, null, "UI component is shutting down.")

	if _ui_manager != null:
		if _ui_manager.open_ui_form_success.is_connected(_on_open_ui_form_success):
			_ui_manager.open_ui_form_success.disconnect(_on_open_ui_form_success)
		if _ui_manager.open_ui_form_failure.is_connected(_on_open_ui_form_failure):
			_ui_manager.open_ui_form_failure.disconnect(_on_open_ui_form_failure)
		if _ui_manager.open_ui_form_update.is_connected(_on_open_ui_form_update):
			_ui_manager.open_ui_form_update.disconnect(_on_open_ui_form_update)
		if _ui_manager.close_ui_form_complete.is_connected(_on_close_ui_form_complete):
			_ui_manager.close_ui_form_complete.disconnect(_on_close_ui_form_complete)
		_ui_manager = null

	super.on_exit_tree()


var ui_group_count: int:
	get:
		return _ui_manager.ui_group_count


func has_ui_group(ui_group_name: String) -> bool:
	return _ui_manager.has_ui_group(ui_group_name)


func get_ui_group(ui_group_name: String) -> UIGroup:
	return _ui_manager.get_ui_group(ui_group_name)


func get_all_ui_groups() -> Array:
	return _ui_manager.get_all_ui_groups()


func add_ui_group(ui_group_name: String, depth: int = 0) -> bool:
	if ui_group_name.is_empty():
		GFLog.error("[UIComponent] UI group name is invalid.")
		return false

	if _ui_manager.has_ui_group(ui_group_name):
		return false

	var group_helper := ui_group_helper.new() as UIGroupHelperBase
	if group_helper == null:
		GFLog.fatal("Failed to create UI group helper.")
		return false

	group_helper.name = "%s-%s" % [GFScript.get_class_name(ui_group_helper), ui_group_name]
	instance_root.add_child(group_helper)
	return _ui_manager.add_ui_group(ui_group_name, depth, group_helper)


func has_ui_form(serial_id: int) -> bool:
	return _ui_manager.has_ui_form(serial_id)


func has_ui_form_asset(ui_form_asset_name: String) -> bool:
	return _ui_manager.has_ui_form_asset(ui_form_asset_name)


func get_ui_form(serial_id: int) -> Variant:
	return _ui_manager.get_ui_form(serial_id)


func get_ui_form_by_asset_name(ui_form_asset_name: String) -> Variant:
	return _ui_manager.get_ui_form_by_asset_name(ui_form_asset_name)


func get_ui_forms(ui_form_asset_name: String) -> Array:
	return _ui_manager.get_ui_forms(ui_form_asset_name)


func get_all_loaded_ui_forms() -> Array:
	return _ui_manager.get_all_loaded_ui_forms()


func get_all_loading_ui_form_serial_ids() -> Array[int]:
	return _ui_manager.get_all_loading_ui_form_serial_ids()


func is_loading_ui_form(serial_id: int) -> bool:
	return _ui_manager.is_loading_ui_form(serial_id)


func is_loading_ui_form_asset(ui_form_asset_name: String) -> bool:
	return _ui_manager.is_loading_ui_form_asset(ui_form_asset_name)


func is_valid_ui_form(ui_form: Variant) -> bool:
	return _ui_manager.is_valid_ui_form(ui_form)


## 打开界面，返回序列编号，参数非法时返回 UIManager.INVALID_SERIAL_ID。
func open_ui_form(
	ui_form_asset_name: String,
	ui_group_name: String,
	priority: int = DEFAULT_PRIORITY,
	pause_covered_ui_form: bool = false,
	user_data: Variant = null
) -> int:
	return _ui_manager.open_ui_form(ui_form_asset_name, ui_group_name, priority, pause_covered_ui_form, user_data)


## 打开界面并等待结果，失败时返回 null 并记录错误。
func open_ui_form_async(
	ui_form_asset_name: String,
	ui_group_name: String,
	priority: int = DEFAULT_PRIORITY,
	pause_covered_ui_form: bool = false,
	user_data: Variant = null
) -> Variant:
	if ui_form_asset_name.is_empty():
		GFLog.error("[UIComponent] UI form asset name is invalid.")
		return null

	if ui_group_name.is_empty():
		GFLog.error("[UIComponent] UI group name is invalid.")
		return null

	# 序列编号要等发起调用返回后才知晓，复用实例时成功回调会在当前调用栈内同步触发，
	# 因此发起期间先把等待器放在 _opening_awaiter 上。
	var awaiter := UIAwaiter.new()
	_opening_awaiter = awaiter
	var serial_id := _ui_manager.open_ui_form(ui_form_asset_name, ui_group_name, priority, pause_covered_ui_form, user_data)
	_opening_awaiter = null
	if serial_id == UIManager.INVALID_SERIAL_ID:
		return null

	if not awaiter.finished:
		_loading_tasks[serial_id] = awaiter
		await awaiter.completed

	if not awaiter.error_message.is_empty():
		GFLog.error("[UIComponent] %s" % awaiter.error_message)
		return null

	return awaiter.ui_form


## 关闭界面，ui_form 可以是序列编号，也可以是界面对象。
func close_ui_form(ui_form: Variant, user_data: Variant = null) -> void:
	if ui_form is int:
		_ui_manager.close_ui_form(ui_form, user_data)
		return

	_ui_manager.close_ui_form_instance(ui_form, user_data)


func close_all_loaded_ui_forms(user_data: Variant = null) -> void:
	_ui_manager.close_all_loaded_ui_forms(user_data)


func close_all_loading_ui_forms() -> void:
	_ui_manager.close_all_loading_ui_forms()


## 重新聚焦界面，ui_form 可以是序列编号，也可以是界面对象。
func refocus_ui_form(ui_form: Variant, user_data: Variant = null) -> void:
	if ui_form is int:
		_ui_manager.refocus_ui_form(ui_form, user_data)
		return

	_ui_manager.refocus_ui_form_instance(ui_form, user_data)


func set_ui_form_instance_locked(ui_form: Variant, locked: bool) -> void:
	if ui_form == null:
		GFLog.warning("UI form is invalid.")
		return

	_ui_manager.set_ui_form_instance_locked(ui_form.handle, locked)


func set_ui_form_instance_priority(ui_form: Variant, priority: int) -> void:
	if ui_form == null:
		GFLog.warning("UI form is invalid.")
		return

	_ui_manager.set_ui_form_instance_priority(ui_form.handle, priority)


func _complete(awaiter: UIAwaiter, ui_form: Variant, error_message: String) -> void:
	if awaiter.finished:
		return

	awaiter.finished = true
	awaiter.ui_form = ui_form
	awaiter.error_message = error_message
	awaiter.completed.emit()


func _on_open_ui_form_success(e: OpenUIFormSuccessEventArgs) -> void:
	_event_component.fire(self, e)

	var serial_id: int = e.ui_form.serial_id
	var awaiter := _loading_tasks.get(serial_id) as UIAwaiter
	if awaiter == null:
		awaiter = _opening_awaiter

	if awaiter != null:
		_loading_tasks.erase(serial_id)
		_complete(awaiter, e.ui_form, "")


func _on_open_ui_form_failure(e: OpenUIFormFailureEventArgs) -> void:
	GFLog.warning("Open UI form failure, asset '%s', group '%s', pause covered '%s', msg '%s'." % [
		e.ui_form_asset_name,
		e.ui_group_name,
		e.pause_covered_ui_form,
		e.error_message
	])

	if enable_open_ui_form_failure_event:
		_event_component.fire(self, e)

	var awaiter := _loading_tasks.get(e.serial_id) as UIAwaiter
	if awaiter == null:
		awaiter = _opening_awaiter

	if awaiter != null:
		_loading_tasks.erase(e.serial_id)
		_complete(awaiter, null, e.error_message)


func _on_open_ui_form_update(e: OpenUIFormUpdateEventArgs) -> void:
	_event_component.fire(self, e)


func _on_close_ui_form_complete(e: CloseUIFormCompleteEventArgs) -> void:
	_event_component.fire(self, e)
