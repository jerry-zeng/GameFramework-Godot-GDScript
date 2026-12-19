class_name UIFormBase
extends Control
## 界面逻辑基类，承载 C# 生成 partial 类的框架成员。
##
## 子类按需重写生命周期方法；需要框架字段时先调用 super。

var serial_id := 0
var ui_form_asset_name := ""
var ui_group: UIGroup
var depth_in_ui_group := 0
var pause_covered_ui_form := false

var _ui_string_keys: Array = []


var handle: Variant:
	get:
		return self


## 界面内所有实现本地化接口的节点。
var ui_string_keys: Array:
	get:
		if _ui_string_keys.is_empty():
			_ui_string_keys = NodeExtension.find_children_of_type(self, _is_string_key)
		return _ui_string_keys


static func _is_string_key(node: Node) -> bool:
	return node.has_method("set_localization_value") and "string_key" in node


func on_init(
	p_serial_id: int,
	p_ui_form_asset_name: String,
	p_ui_group: UIGroup,
	p_pause_covered_ui_form: bool,
	_is_new_instance: bool,
	_user_data: Variant
) -> void:
	serial_id = p_serial_id
	ui_form_asset_name = p_ui_form_asset_name
	ui_group = p_ui_group
	depth_in_ui_group = 0
	pause_covered_ui_form = p_pause_covered_ui_form
	for key: Variant in ui_string_keys:
		key.set_localization_value()


func on_recycle() -> void:
	serial_id = 0
	depth_in_ui_group = 0
	pause_covered_ui_form = true
	visible = false


func on_open(_user_data: Variant) -> void:
	visible = true


func on_close(_is_shutdown: bool, _user_data: Variant) -> void:
	visible = false


func on_pause() -> void:
	pass


func on_resume() -> void:
	pass


func on_cover() -> void:
	pass


func on_reveal() -> void:
	pass


func on_refocus(_user_data: Variant) -> void:
	pass


func on_update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	pass


func on_depth_changed(_ui_group_depth: int, p_depth_in_ui_group: int) -> void:
	depth_in_ui_group = p_depth_in_ui_group
