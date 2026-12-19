class_name ProcedureGame
extends ProcedureBase
## 游戏流程：打开主菜单并收掉加载遮罩。


func on_enter(fsm: Fsm) -> void:
	super.on_enter(fsm)

	# 标记启动成功：游戏已进入可玩状态，后续崩溃不再归因于热更
	HotUpdateSafetyGuard.mark_startup_success()

	await UIExtension.open_ui_form_async_by_id(GF.ui(), UIFormId.MENU_FORM)

	# 主菜单已打开，收掉加载遮罩（遮罩由 ProcedurePrelode 打开并保持到此）
	if LoadingForm.current != null:
		LoadingForm.current.close_loading()
