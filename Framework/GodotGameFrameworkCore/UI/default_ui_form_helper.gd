class_name DefaultUIFormHelper
extends UIFormHelperBase
## 默认界面辅助器，基于 PackedScene 实例化与 Node 释放。


func instantiate_ui_form(ui_form_asset: Variant) -> Variant:
	return NodeUtility.instantiate_pack(ui_form_asset)


## 界面实例必须实现界面逻辑接口的全部成员，这里用 on_init 与 on_open 判断是否具备。
func create_ui_form(ui_form_instance: Variant, ui_group: UIGroup, _user_data: Variant) -> Variant:
	if ui_form_instance == null:
		GFLog.warning("UI form instance is invalid.")
		return null

	if not ui_form_instance.has_method("on_init") or not ui_form_instance.has_method("on_open"):
		GFLog.warning("UI form instance is not a UI form logic: %s." % ui_form_instance)
		return null

	var node := ui_form_instance as Node
	if node == null:
		GFLog.warning("UI form instance is not a Node: %s." % ui_form_instance)
		return null

	if ui_group == null or not is_instance_valid(ui_group.helper):
		GFLog.error("UI group helper is invalid.")
		return null

	var group_container := ui_group.helper
	if node.get_parent() != group_container:
		node.name = "UIForm_%s" % NodeUtility.get_node_script_class_name(node)
		group_container.add_child(node)

	var canvas_item := node as CanvasItem
	if canvas_item != null:
		canvas_item.move_to_front()

	return ui_form_instance


func release_ui_form(_ui_form_asset: Variant, ui_form_instance: Variant) -> void:
	NodeUtility.release_node(ui_form_instance)
