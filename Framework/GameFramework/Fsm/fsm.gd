class_name Fsm
extends GameFrameworkModule
## 有限状态机。

var name: String
var owner: Variant
var current_state: FsmState
var current_state_time: float = 0.0

var _states: Dictionary = {}
var _blackboard: Dictionary = {}


var is_running: bool:
    get:
        return current_state != null


static func create(fsm_name: String, fsm_owner: Variant, states: Array) -> Fsm:
    var fsm := Fsm.new()
    fsm.name = fsm_name
    fsm.owner = fsm_owner
    for state: FsmState in states:
        fsm._states[state.get_script()] = state
        state.on_init(fsm)
    return fsm


func start(state_class: GDScript) -> void:
    if is_running:
        push_error("FSM '%s' is running, can not start again." % name)
        return

    var state := get_state(state_class)
    if state == null:
        push_error("FSM '%s' can not start state which is not exist." % name)
        return

    current_state_time = 0.0
    current_state = state
    current_state.on_enter(self)


func has_state(state_class: GDScript) -> bool:
    return _states.has(state_class)


func get_state(state_class: GDScript) -> FsmState:
    return _states.get(state_class)


func get_all_states() -> Array:
    return _states.values()


func change_state(state_class: GDScript) -> void:
    if current_state == null:
        push_error("Current state is invalid.")
        return

    var state := get_state(state_class)
    if state == null:
        push_error("FSM '%s' can not change state to which is not exist." % name)
        return

    current_state.on_leave(self, false)
    current_state_time = 0.0
    current_state = state
    current_state.on_enter(self)


func has_data(data_name: String) -> bool:
    return _blackboard.has(data_name)


func get_data(data_name: String) -> Variant:
    return _blackboard.get(data_name)


func set_data(data_name: String, value: Variant) -> void:
    _blackboard[data_name] = value


func remove_data(data_name: String) -> bool:
    return _blackboard.erase(data_name)


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
    if current_state == null:
        return

    current_state_time += elapse_seconds
    current_state.on_update(self, elapse_seconds, real_elapse_seconds)


func shutdown() -> void:
    if current_state != null:
        current_state.on_leave(self, true)
        current_state = null

    for state: FsmState in _states.values():
        state.on_destroy(self)

    _states.clear()
    _blackboard.clear()
