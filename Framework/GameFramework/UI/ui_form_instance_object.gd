class_name UIFormInstanceObject
extends ObjectBase
## 界面实例对象，交给对象池管理复用。

var ui_form_asset: Variant
var ui_form_helper: UIFormHelperBase


static func create(p_name: String, p_ui_form_asset: Variant, p_ui_form_instance: Variant, p_ui_form_helper: UIFormHelperBase) -> UIFormInstanceObject:
	if p_ui_form_asset == null:
		push_error("UI form asset is invalid.")
		return null

	if p_ui_form_helper == null:
		push_error("UI form helper is invalid.")
		return null

	var ui_form_instance_object := UIFormInstanceObject.new()
	ui_form_instance_object.initialize(p_ui_form_instance, p_name)
	ui_form_instance_object.ui_form_asset = p_ui_form_asset
	ui_form_instance_object.ui_form_helper = p_ui_form_helper
	return ui_form_instance_object


func release(_is_shutdown: bool) -> void:
	# 组件退树后辅助器与界面实例都可能已被释放，此时无需再走释放流程。
	if not is_instance_valid(ui_form_helper) or not is_instance_valid(target):
		return

	ui_form_helper.release_ui_form(ui_form_asset, target)
