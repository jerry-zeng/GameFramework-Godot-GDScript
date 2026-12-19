class_name FsmComponent
extends GameFrameworkComponent
## 有限状态机组件。

var _fsm_manager: FsmManager


var count: int:
    get:
        return _fsm_manager.get_all_fsms().size()


func on_init() -> void:
    super.on_init()
    _fsm_manager = GameFrameworkEntry.get_module(FsmManager) as FsmManager
    if _fsm_manager == null:
        GFLog.fatal("FSM manager is invalid.")


func has_fsm(fsm_name: String) -> bool:
    return _fsm_manager.has_fsm(fsm_name)


func get_fsm(fsm_name: String) -> Fsm:
    return _fsm_manager.get_fsm(fsm_name)


func get_all_fsms() -> Array[Fsm]:
    return _fsm_manager.get_all_fsms()


func create_fsm(fsm_name: String, fsm_owner: Variant, states: Array) -> Fsm:
    return _fsm_manager.create_fsm(fsm_name, fsm_owner, states)


func destroy_fsm(fsm_name: String) -> bool:
    return _fsm_manager.destroy_fsm(fsm_name)


func destroy_fsm_instance(fsm: Fsm) -> bool:
    return _fsm_manager.destroy_fsm_instance(fsm)
