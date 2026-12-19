class_name ProcedureManager
extends GameFrameworkModule
## 流程管理器。

var _fsm_manager: FsmManager
var _procedure_fsm: Fsm


func _init() -> void:
    priority = -2


var current_procedure: ProcedureBase:
    get:
        if _procedure_fsm == null:
            push_error("You must initialize procedure first.")
            return null
        return _procedure_fsm.current_state as ProcedureBase


var current_procedure_time: float:
    get:
        if _procedure_fsm == null:
            push_error("You must initialize procedure first.")
            return 0.0
        return _procedure_fsm.current_state_time


func initialize(fsm_manager: FsmManager, procedures: Array) -> void:
    if fsm_manager == null:
        push_error("FSM manager is invalid.")
        return

    _fsm_manager = fsm_manager
    _procedure_fsm = _fsm_manager.create_fsm("Procedure", self, procedures)


func start_procedure(procedure_class: GDScript) -> void:
    if _procedure_fsm == null:
        push_error("You must initialize procedure first.")
        return

    if _procedure_fsm.is_running:
        return

    _procedure_fsm.start(procedure_class)


func has_procedure(procedure_class: GDScript) -> bool:
    if _procedure_fsm == null:
        push_error("You must initialize procedure first.")
        return false
    return _procedure_fsm.has_state(procedure_class)


func get_procedure(procedure_class: GDScript) -> ProcedureBase:
    if _procedure_fsm == null:
        push_error("You must initialize procedure first.")
        return null
    return _procedure_fsm.get_state(procedure_class) as ProcedureBase


func shutdown() -> void:
    if _fsm_manager != null and _procedure_fsm != null:
        _fsm_manager.destroy_fsm_instance(_procedure_fsm)
        _procedure_fsm = null
    _fsm_manager = null
