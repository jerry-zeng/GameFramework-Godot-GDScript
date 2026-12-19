class_name ProcedureComponent
extends GameFrameworkComponent
## 流程组件。

@export var enter_procedure: Script
@export var procedures: Array[Script] = []

var _procedure_manager: ProcedureManager
var _entrance_procedure: ProcedureBase


var current_procedure: ProcedureBase:
    get:
        return _procedure_manager.current_procedure


var current_procedure_time: float:
    get:
        return _procedure_manager.current_procedure_time


func on_init() -> void:
    super.on_init()
    _procedure_manager = GameFrameworkEntry.get_module(ProcedureManager) as ProcedureManager
    if _procedure_manager == null:
        GFLog.fatal("Procedure manager is invalid.")
        return
    _load_procedures()


func start_procedure() -> void:
    if _entrance_procedure == null:
        GFLog.error("Entrance procedure is invalid.")
        return
    _procedure_manager.start_procedure(_entrance_procedure.get_script())


func has_procedure(procedure_class: GDScript) -> bool:
    return _procedure_manager.has_procedure(procedure_class)


func get_procedure(procedure_class: GDScript) -> ProcedureBase:
    return _procedure_manager.get_procedure(procedure_class)


func _load_procedures() -> void:
    if procedures.is_empty():
        GFLog.fatal("Available procedure type names is invalid.")
        return

    var fsm_manager := GameFrameworkEntry.get_module(FsmManager) as FsmManager
    if fsm_manager == null:
        GFLog.fatal("FSM manager is invalid.")
        return

    var procedure_list: Array = []
    for procedure_class in procedures:
        var procedure := procedure_class.new() as ProcedureBase
        if procedure == null:
            GFLog.error("Can not create procedure instance.")
            return

        procedure_list.append(procedure)
        if procedure_class == enter_procedure:
            _entrance_procedure = procedure

    if _entrance_procedure == null:
        GFLog.error("Entrance procedure is invalid.")
        return

    _procedure_manager.initialize(fsm_manager, procedure_list)
