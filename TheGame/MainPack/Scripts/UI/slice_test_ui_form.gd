class_name SliceTestUIForm
extends Control
## 切片验证用的界面逻辑，实现界面接口的全部成员。

var serial_id := 0
var ui_form_asset_name := ""
var ui_group: UIGroup
var depth_in_ui_group := 0
var pause_covered_ui_form := false
var is_new_instance := false
var user_data: Variant
var is_opened := false
var is_closed := false
var is_paused := false
var is_covered := false
var recycled := false
var refocus_count := 0
var update_count := 0
var ui_group_depth := 0


var handle: Variant:
	get:
		return self


func on_init(
	p_serial_id: int,
	p_ui_form_asset_name: String,
	p_ui_group: UIGroup,
	p_pause_covered_ui_form: bool,
	p_is_new_instance: bool,
	p_user_data: Variant
) -> void:
	serial_id = p_serial_id
	ui_form_asset_name = p_ui_form_asset_name
	ui_group = p_ui_group
	pause_covered_ui_form = p_pause_covered_ui_form
	is_new_instance = p_is_new_instance
	user_data = p_user_data
	is_opened = false
	is_closed = false
	recycled = false


func on_recycle() -> void:
	serial_id = 0
	ui_form_asset_name = ""
	recycled = true


func on_open(_user_data: Variant) -> void:
	is_opened = true
	is_closed = false


func on_close(_is_shutdown: bool, _user_data: Variant) -> void:
	is_closed = true
	is_opened = false


func on_pause() -> void:
	is_paused = true


func on_resume() -> void:
	is_paused = false


func on_cover() -> void:
	is_covered = true


func on_reveal() -> void:
	is_covered = false


func on_refocus(_user_data: Variant) -> void:
	refocus_count += 1


func on_update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	update_count += 1


func on_depth_changed(p_ui_group_depth: int, p_depth_in_ui_group: int) -> void:
	ui_group_depth = p_ui_group_depth
	depth_in_ui_group = p_depth_in_ui_group
