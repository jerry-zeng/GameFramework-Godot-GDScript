class_name TaskPool
extends RefCounted
## 任务池。

var paused := false

var _free_agents: Array[TaskAgent] = []
var _working_agents: Array[TaskAgent] = []
var _waiting_tasks: Array[TaskBase] = []


var total_agent_count: int:
	get:
		return _free_agents.size() + _working_agents.size()


var free_agent_count: int:
	get:
		return _free_agents.size()


var working_agent_count: int:
	get:
		return _working_agents.size()


var waiting_task_count: int:
	get:
		return _waiting_tasks.size()


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	if paused:
		return

	_process_running_tasks(elapse_seconds, real_elapse_seconds)
	_process_waiting_tasks()


func shutdown() -> void:
	remove_all_tasks()

	while not _free_agents.is_empty():
		_free_agents.pop_back().shutdown()


func add_agent(agent: TaskAgent) -> void:
	if agent == null:
		push_error("Task agent is invalid.")
		return

	agent.initialize()
	_free_agents.append(agent)


func get_task_info(serial_id: int) -> TaskInfo:
	for agent in _working_agents:
		if agent.task.serial_id == serial_id:
			return _make_info(agent.task, TaskStatus.Status.DONE if agent.task.done else TaskStatus.Status.DOING)

	for task in _waiting_tasks:
		if task.serial_id == serial_id:
			return _make_info(task, TaskStatus.Status.TODO)

	return null


func get_task_infos(tag: String) -> Array[TaskInfo]:
	var results: Array[TaskInfo] = []
	for agent in _working_agents:
		if agent.task.tag == tag:
			results.append(_make_info(agent.task, TaskStatus.Status.DONE if agent.task.done else TaskStatus.Status.DOING))

	for task in _waiting_tasks:
		if task.tag == tag:
			results.append(_make_info(task, TaskStatus.Status.TODO))

	return results


func get_all_task_infos() -> Array[TaskInfo]:
	var results: Array[TaskInfo] = []
	for agent in _working_agents:
		results.append(_make_info(agent.task, TaskStatus.Status.DONE if agent.task.done else TaskStatus.Status.DOING))

	for task in _waiting_tasks:
		results.append(_make_info(task, TaskStatus.Status.TODO))

	return results


## 增加任务，按优先级插入等待队列，优先级高的排在前面。
func add_task(task: TaskBase) -> void:
	var index := _waiting_tasks.size() - 1
	while index >= 0 and task.priority > _waiting_tasks[index].priority:
		index -= 1
	_waiting_tasks.insert(index + 1, task)


func remove_task(serial_id: int) -> bool:
	for i in _waiting_tasks.size():
		if _waiting_tasks[i].serial_id == serial_id:
			_waiting_tasks.remove_at(i)
			return true

	for i in _working_agents.size():
		var agent := _working_agents[i]
		if agent.task.serial_id == serial_id:
			_release_agent(i)
			return true

	return false


func remove_tasks(tag: String) -> int:
	var count := 0

	var i := 0
	while i < _waiting_tasks.size():
		if _waiting_tasks[i].tag == tag:
			_waiting_tasks.remove_at(i)
			count += 1
		else:
			i += 1

	i = 0
	while i < _working_agents.size():
		if _working_agents[i].task.tag == tag:
			_release_agent(i)
			count += 1
		else:
			i += 1

	return count


func remove_all_tasks() -> int:
	var count := _waiting_tasks.size() + _working_agents.size()

	_waiting_tasks.clear()

	for i in range(_working_agents.size() - 1, -1, -1):
		_release_agent(i)

	return count


func _release_agent(index: int) -> void:
	var agent := _working_agents[index]
	agent.reset()
	_working_agents.remove_at(index)
	_free_agents.append(agent)


func _process_running_tasks(elapse_seconds: float, real_elapse_seconds: float) -> void:
	var i := 0
	while i < _working_agents.size():
		var agent := _working_agents[i]
		if not agent.task.done:
			agent.update(elapse_seconds, real_elapse_seconds)
			i += 1
			continue

		_release_agent(i)


func _process_waiting_tasks() -> void:
	var i := 0
	while i < _waiting_tasks.size() and not _free_agents.is_empty():
		var agent: TaskAgent = _free_agents.pop_back()
		_working_agents.append(agent)

		var status := agent.start(_waiting_tasks[i])

		if status in [StartTaskStatus.Status.DONE, StartTaskStatus.Status.HAS_TO_WAIT, StartTaskStatus.Status.UNKNOWN_ERROR]:
			_release_agent(_working_agents.size() - 1)

		if status in [StartTaskStatus.Status.DONE, StartTaskStatus.Status.CAN_RESUME, StartTaskStatus.Status.UNKNOWN_ERROR]:
			_waiting_tasks.remove_at(i)
		else:
			i += 1


static func _make_info(task: TaskBase, status: TaskStatus.Status) -> TaskInfo:
	return TaskInfo.new(task.serial_id, task.tag, task.priority, task.user_data, status, task.description)
