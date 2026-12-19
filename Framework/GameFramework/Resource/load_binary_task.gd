class_name LoadBinaryTask
extends TaskBase
## 加载二进制资源任务。

static var _serial := 0

var path: String = ""
var callbacks: LoadBinaryCallbacks


static func create(p_path: String, p_callbacks: LoadBinaryCallbacks, p_user_data: Variant = null) -> LoadBinaryTask:
	_serial += 1
	var task := LoadBinaryTask.new()
	task.initialize_task(_serial, "LoadBinaryTask", 0, p_user_data)
	task.path = p_path
	task.callbacks = p_callbacks
	task.description = p_path
	return task
