class_name FsmManager
extends GameFrameworkModule
## 有限状态机管理器。

var _fsms: Array[Fsm] = []


func has_fsm(fsm_name: String) -> bool:
	return _fsms.any(func(fsm: Fsm) -> bool: return fsm.name == fsm_name)


func get_fsm(fsm_name: String) -> Fsm:
	for fsm in _fsms:
		if fsm.name == fsm_name:
			return fsm
	return null


func get_all_fsms() -> Array[Fsm]:
	return _fsms.duplicate()


func create_fsm(fsm_name: String, fsm_owner: Variant, states: Array) -> Fsm:
	if states.is_empty():
		push_error("FSM states is invalid.")
		return null

	if has_fsm(fsm_name):
		push_error("Already exists FSM '%s'." % fsm_name)
		return null

	var fsm := Fsm.create(fsm_name, fsm_owner, states)
	_fsms.append(fsm)
	return fsm


func destroy_fsm(fsm_name: String) -> bool:
	var fsm := get_fsm(fsm_name)
	if fsm == null:
		return false
	return destroy_fsm_instance(fsm)


func destroy_fsm_instance(fsm: Fsm) -> bool:
	if fsm == null or not _fsms.has(fsm):
		return false

	fsm.shutdown()
	_fsms.erase(fsm)
	return true


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	var i := 0
	while i < _fsms.size():
		_fsms[i].update(elapse_seconds, real_elapse_seconds)
		i += 1


func shutdown() -> void:
	for i in range(_fsms.size() - 1, -1, -1):
		_fsms[i].shutdown()
	_fsms.clear()
