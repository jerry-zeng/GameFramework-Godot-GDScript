class_name IdleState
extends FsmState
## 猫咪待机状态。


func on_enter(fsm: Fsm) -> void:
	fsm.owner.anim.play("Idle")
	Log.info("IdleState")


func on_update(fsm: Fsm, _elapse_seconds: float, _real_elapse_seconds: float) -> void:
	if fsm.owner.m_is_moving:
		change_state(fsm, MoveState)
		Log.info("m_IsMoving:")
