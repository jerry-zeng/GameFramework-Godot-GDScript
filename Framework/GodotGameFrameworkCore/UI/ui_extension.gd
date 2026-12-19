class_name UIExtension
extends RefCounted
## 界面组件扩展方法。
##
## C# 版是 UIComponent 的扩展方法，GDScript 没有扩展方法，
## 因此改为静态方法并显式传入组件。
## C# 版靠重载区分「资源名」与「界面编号」两套接口，这里用方法名区分。

const MAIN_PACK := "MainPack"


## 指定资源下是否存在指定类型的界面。
static func has_ui_form_of_type(ui_component: UIComponent, ui_form_asset_name: String, form_class: GDScript) -> bool:
	for ui_form: Variant in ui_component.get_ui_forms(ui_form_asset_name):
		if ui_form is Node and NodeExtension.matches(ui_form, form_class):
			return true

	return false


## 按资源名关闭界面。
static func close_ui_form_by_asset(ui_component: UIComponent, ui_form_asset_name: String, user_data: Variant = null) -> void:
	var ui_form: Variant = ui_component.get_ui_form_by_asset_name(ui_form_asset_name)
	if ui_form != null:
		ui_component.close_ui_form(ui_form, user_data)


## 关闭指定界面组下的所有界面。
static func close_ui_forms_in_group(ui_component: UIComponent, ui_group_name: String, user_data: Variant = null) -> void:
	for ui_form: Variant in ui_component.get_all_loaded_ui_forms():
		if ui_form == null or not ui_component.is_valid_ui_form(ui_form):
			continue

		var ui_group := ui_form.ui_group as UIGroup
		if ui_group != null and ui_group.name == ui_group_name:
			ui_component.close_ui_form(ui_form, user_data)


## 获取最顶层的界面，没有已加载界面时返回 null。
static func get_top_ui_form(ui_component: UIComponent) -> Variant:
	var ui_forms := ui_component.get_all_loaded_ui_forms()
	if ui_forms.is_empty():
		return null

	# 所有已加载的 UI 都已被 Refresh 算法排序，最后一个即为最顶层（深度最大）。
	return ui_forms[ui_forms.size() - 1]


## 按界面编号打开界面，返回序列编号。
static func open_ui_form_by_id(ui_component: UIComponent, form_id: int, user_data: Variant = null) -> int:
	var form_config := _find_form_config(form_id)
	if form_config == null:
		return UIManager.INVALID_SERIAL_ID

	return ui_component.open_ui_form(form_config.asset_path, form_config.ui_group_name, UIComponent.DEFAULT_PRIORITY, false, user_data)


## 按界面编号异步打开界面，失败时返回 null。
static func open_ui_form_async_by_id(ui_component: UIComponent, form_id: int, user_data: Variant = null) -> Variant:
	var form_config := _find_form_config(form_id)
	if form_config == null:
		return null

	return await ui_component.open_ui_form_async(
		form_config.asset_path,
		form_config.ui_group_name,
		UIComponent.DEFAULT_PRIORITY,
		form_config.pause_covered_ui_form,
		user_data
	)


## 异步打开加载界面，失败时返回 null。
static func open_loading_ui_form_async(ui_component: UIComponent) -> Variant:
	ui_component.add_ui_group(MAIN_PACK)
	return await ui_component.open_ui_form_async(ResourcesCollectionConstant.UI_LoadingForm, MAIN_PACK)


## 异步打开询问提示界面并设置按钮回调。
static func open_question_tips_async(
	ui_component: UIComponent,
	content_txt: String,
	cancel_txt: String,
	confirm_txt: String,
	cancel: Callable = Callable(),
	confirm: Callable = Callable()
) -> void:
	ui_component.add_ui_group(MAIN_PACK)
	var tip: Variant = await ui_component.open_ui_form_async(ResourcesCollectionConstant.UI_QuestionTips, MAIN_PACK)
	if tip == null:
		return

	tip.set_action(content_txt, cancel_txt, confirm_txt, cancel, confirm)


## 指定界面编号的界面是否已打开。
static func has_ui_form_by_id(ui_component: UIComponent, form_id: int) -> bool:
	var form_config := _find_form_config(form_id)
	if form_config == null:
		return false

	return not ui_component.get_ui_forms(form_config.asset_path).is_empty()


## 按界面编号关闭最上层的界面。
static func close_ui_form_by_id(ui_component: UIComponent, form_id: int, user_data: Variant = null) -> void:
	var form_config := _find_form_config(form_id)
	if form_config == null:
		return

	var ui_form: Variant = ui_component.get_ui_form_by_asset_name(form_config.asset_path)
	if ui_form != null:
		ui_component.close_ui_form(ui_form, user_data)


## 按界面编号关闭所有界面。
static func close_ui_forms_by_id(ui_component: UIComponent, form_id: int, user_data: Variant = null) -> void:
	var form_config := _find_form_config(form_id)
	if form_config == null:
		return

	for ui_form: Variant in ui_component.get_ui_forms(form_config.asset_path):
		if ui_form != null and ui_component.is_valid_ui_form(ui_form):
			ui_component.close_ui_form(ui_form, user_data)


## 指定界面编号的界面是否处于打开状态。
static func is_opening_form(ui_component: UIComponent, form_id: int) -> bool:
	var form_config := _find_form_config(form_id)
	if form_config == null:
		return false

	for ui_form: Variant in ui_component.get_all_loaded_ui_forms():
		if ui_form == null or not ui_component.is_valid_ui_form(ui_form):
			continue

		if ui_form.ui_form_asset_name == form_config.asset_path:
			return true

	return false


static func _find_form_config(form_id: int) -> UIFormConfig:
	var table := ConfigSystem.get_tables().tb_ui_form_config
	if table == null:
		push_error("UIFormConfig data table is not available.")
		return null

	for form_config: UIFormConfig in table.data_list:
		if form_config.ui_form_id == form_id:
			return form_config

	push_error("找不到UIFormId:%s的配置" % form_id)
	return null
