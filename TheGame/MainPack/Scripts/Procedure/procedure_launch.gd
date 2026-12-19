class_name ProcedureLaunch
extends ProcedureBase
## 启动流程。验证框架组件是否就绪。


func on_enter(fsm: Fsm) -> void:
	super.on_enter(fsm)

	Log.fei_bi(Color.YELLOW)
	Log.info("[LaunchProcedure] 验证框架组件...")

	var missing: PackedStringArray = []
	if GF.base() == null:
		missing.append("Base")
	if GF.event() == null:
		missing.append("Event")
	if GF.fsm() == null:
		missing.append("Fsm")
	if GF.procedure() == null:
		missing.append("Procedure")
	if GF.setting() == null:
		missing.append("Setting")
	if GF.data_node() == null:
		missing.append("DataNode")
	if GF.object_pool() == null:
		missing.append("ObjectPool")
	if GF.web_request() == null:
		missing.append("WebRequest")
	if GF.download() == null:
		missing.append("Download")
	if GF.resource() == null:
		missing.append("Resource")
	if GF.localization() == null:
		missing.append("Localization")
	if GF.scene() == null:
		missing.append("Scene")
	if GF.entity() == null:
		missing.append("Entity")
	if GF.ui() == null:
		missing.append("UI")
	if GF.sound() == null:
		missing.append("Sound")
	if GF.debugger() == null:
		missing.append("Debugger")

	if missing.is_empty():
		GFLog.info("[LaunchProcedure] 框架组件验证通过")
		change_state(fsm, ProcedureUpdate)
	else:
		GFLog.fatal("[LaunchProcedure] 框架组件%s验证失败" % ",".join(missing))
