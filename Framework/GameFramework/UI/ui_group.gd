class_name UIGroup
extends RefCounted
## 界面组，管理组内界面的层级、暂停与遮挡状态。

var name: String
var _depth := 0
var _pause := false
var _helper: UIGroupHelperBase
## 界面信息列表，下标 0 为最上层界面。
var _ui_form_infos: Array[UIFormInfo] = []


func _init(p_name: String, p_depth: int, p_helper: UIGroupHelperBase) -> void:
	if p_name.is_empty():
		push_error("UI group name is invalid.")
		return

	if p_helper == null:
		push_error("UI group helper is invalid.")
		return

	name = p_name
	_helper = p_helper
	depth = p_depth


var depth: int:
	get:
		return _depth
	set(value):
		if _depth == value:
			return

		_depth = value
		# 组件退树后辅助器可能已被释放。
		if is_instance_valid(_helper):
			_helper.set_depth(_depth)
		refresh()


var pause: bool:
	get:
		return _pause
	set(value):
		if _pause == value:
			return

		_pause = value
		refresh()


var ui_form_count: int:
	get:
		return _ui_form_infos.size()


var current_ui_form: Variant:
	get:
		if _ui_form_infos.is_empty():
			return null

		return _ui_form_infos[0].ui_form


var helper: UIGroupHelperBase:
	get:
		return _helper


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	# 回调可能关闭界面，快照加存在性检查避免遍历到已移除的界面。
	for ui_form_info: UIFormInfo in _ui_form_infos.duplicate():
		if not _ui_form_infos.has(ui_form_info):
			continue

		if ui_form_info.paused:
			break

		var ui_form: Variant = ui_form_info.ui_form
		if not is_instance_valid(ui_form):
			continue

		ui_form.on_update(elapse_seconds, real_elapse_seconds)


func has_ui_form(serial_id: int) -> bool:
	for ui_form_info: UIFormInfo in _ui_form_infos:
		if ui_form_info.ui_form.serial_id == serial_id:
			return true

	return false


func has_ui_form_asset(ui_form_asset_name: String) -> bool:
	if ui_form_asset_name.is_empty():
		push_error("UI form asset name is invalid.")
		return false

	for ui_form_info: UIFormInfo in _ui_form_infos:
		if ui_form_info.ui_form.ui_form_asset_name == ui_form_asset_name:
			return true

	return false


func get_ui_form(serial_id: int) -> Variant:
	for ui_form_info: UIFormInfo in _ui_form_infos:
		if ui_form_info.ui_form.serial_id == serial_id:
			return ui_form_info.ui_form

	return null


func get_ui_form_by_asset_name(ui_form_asset_name: String) -> Variant:
	if ui_form_asset_name.is_empty():
		push_error("UI form asset name is invalid.")
		return null

	for ui_form_info: UIFormInfo in _ui_form_infos:
		if ui_form_info.ui_form.ui_form_asset_name == ui_form_asset_name:
			return ui_form_info.ui_form

	return null


func get_ui_forms(ui_form_asset_name: String) -> Array:
	if ui_form_asset_name.is_empty():
		push_error("UI form asset name is invalid.")
		return []

	var results: Array = []
	for ui_form_info: UIFormInfo in _ui_form_infos:
		if ui_form_info.ui_form.ui_form_asset_name == ui_form_asset_name:
			results.append(ui_form_info.ui_form)

	return results


func get_all_ui_forms() -> Array:
	var results: Array = []
	for ui_form_info: UIFormInfo in _ui_form_infos:
		results.append(ui_form_info.ui_form)

	return results


func add_ui_form(ui_form: Variant) -> void:
	_ui_form_infos.push_front(UIFormInfo.create(ui_form))


func remove_ui_form(ui_form: Variant) -> void:
	var ui_form_info := _get_ui_form_info(ui_form)
	if ui_form_info == null:
		push_error("Can not find UI form info for serial id '%s', UI form asset name is '%s'." % [ui_form.serial_id, ui_form.ui_form_asset_name])
		return

	if not ui_form_info.covered:
		ui_form_info.covered = true
		ui_form.on_cover()

	if not ui_form_info.paused:
		ui_form_info.paused = true
		ui_form.on_pause()

	if not _ui_form_infos.has(ui_form_info):
		push_error("UI group '%s' not exists specified UI form '[%s]%s'." % [name, ui_form.serial_id, ui_form.ui_form_asset_name])
		return

	_ui_form_infos.erase(ui_form_info)


func refocus_ui_form(ui_form: Variant, _user_data: Variant) -> void:
	var ui_form_info := _get_ui_form_info(ui_form)
	if ui_form_info == null:
		push_error("Can not find UI form info.")
		return

	_ui_form_infos.erase(ui_form_info)
	_ui_form_infos.push_front(ui_form_info)


## 重新计算组内界面的层级、暂停与遮挡状态。
func refresh() -> void:
	var paused_all := _pause
	var covered_all := false
	var ui_form_depth := ui_form_count

	for ui_form_info: UIFormInfo in _ui_form_infos.duplicate():
		if not _ui_form_infos.has(ui_form_info):
			continue

		var ui_form: Variant = ui_form_info.ui_form
		if not is_instance_valid(ui_form):
			continue

		ui_form.on_depth_changed(_depth, ui_form_depth)
		ui_form_depth -= 1
		if not _ui_form_infos.has(ui_form_info):
			continue

		if paused_all:
			if not ui_form_info.covered:
				ui_form_info.covered = true
				ui_form.on_cover()
				if not _ui_form_infos.has(ui_form_info):
					continue

			if not ui_form_info.paused:
				ui_form_info.paused = true
				ui_form.on_pause()
		else:
			if ui_form_info.paused:
				ui_form_info.paused = false
				ui_form.on_resume()
				if not _ui_form_infos.has(ui_form_info):
					continue

			if ui_form.pause_covered_ui_form:
				paused_all = true

			if covered_all:
				if not ui_form_info.covered:
					ui_form_info.covered = true
					ui_form.on_cover()
			else:
				if ui_form_info.covered:
					ui_form_info.covered = false
					ui_form.on_reveal()

				covered_all = true


func _get_ui_form_info(ui_form: Variant) -> UIFormInfo:
	if ui_form == null:
		push_error("UI form is invalid.")
		return null

	for ui_form_info: UIFormInfo in _ui_form_infos:
		if ui_form_info.ui_form == ui_form:
			return ui_form_info

	return null
