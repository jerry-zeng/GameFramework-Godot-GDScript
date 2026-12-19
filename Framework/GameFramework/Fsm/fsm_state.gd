class_name FsmState
extends RefCounted
## 有限状态机状态基类。


func on_init(_fsm: Fsm) -> void:
	pass


func on_enter(_fsm: Fsm) -> void:
	pass


func on_update(_fsm: Fsm, _elapse_seconds: float, _real_elapse_seconds: float) -> void:
	pass


func on_leave(_fsm: Fsm, _is_shutdown: bool) -> void:
	pass


func on_destroy(_fsm: Fsm) -> void:
	pass


## 切换当前有限状态机状态。
func change_state(fsm: Fsm, state_class: GDScript) -> void:
	fsm.change_state(state_class)
