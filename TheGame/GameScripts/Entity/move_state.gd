class_name MoveState
extends FsmState
## 猫咪移动状态。


func on_enter(fsm: Fsm) -> void:
	fsm.owner.anim.play("Walk")
	Log.info("MoveState")


func on_update(fsm: Fsm, _elapse_seconds: float, _real_elapse_seconds: float) -> void:
	if not fsm.owner.m_is_moving:
		change_state(fsm, IdleState)
