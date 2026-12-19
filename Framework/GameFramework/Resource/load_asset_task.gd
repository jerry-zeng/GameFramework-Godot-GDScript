class_name LoadAssetTask
extends TaskBase
## 加载资源任务。

static var _serial := 0

var asset_path: String = ""
var duration: float = 0.0
var callbacks: LoadAssetCallbacks


static func create(asset_name: String, priority: int, p_callbacks: LoadAssetCallbacks, p_user_data: Variant = null) -> LoadAssetTask:
	_serial += 1
	var task := LoadAssetTask.new()
	task.initialize_task(_serial, "LoadAssetTask", priority, p_user_data)
	task.asset_path = asset_name
	task.duration = 0.0
	task.callbacks = p_callbacks
	task.description = asset_name
	return task
