class_name UIFormHelperBase
extends Node
## 界面辅助器基类，负责界面实例的创建与释放。


func instantiate_ui_form(_ui_form_asset: Variant) -> Variant:
	push_error("UI form helper does not implement 'instantiate_ui_form'.")
	return null


func create_ui_form(_ui_form_instance: Variant, _ui_group: UIGroup, _user_data: Variant) -> Variant:
	push_error("UI form helper does not implement 'create_ui_form'.")
	return null


func release_ui_form(_ui_form_asset: Variant, _ui_form_instance: Variant) -> void:
	push_error("UI form helper does not implement 'release_ui_form'.")
