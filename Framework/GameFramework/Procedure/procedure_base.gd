class_name ProcedureBase
extends FsmState
## 流程基类。


func on_init(fsm: Fsm) -> void:
	super.on_init(fsm)
	GFLog.info("Procedure '%s' init." % _class_name())


func on_enter(fsm: Fsm) -> void:
	super.on_enter(fsm)
	GFLog.info("Procedure '%s' enter." % _class_name())


func on_leave(fsm: Fsm, is_shutdown: bool) -> void:
	super.on_leave(fsm, is_shutdown)
	GFLog.info("Procedure '%s' leave." % _class_name())


func on_destroy(fsm: Fsm) -> void:
	super.on_destroy(fsm)
	GFLog.info("Procedure '%s' destroy." % _class_name())


func _class_name() -> String:
	return GFScript.get_class_name(get_script())
