class_name LoadAssetAgent
extends TaskAgent
## 资源加载代理。每个代理对应一个后台加载槽位，由 TaskPool 调度，代理数量即并发上限。

enum Phase {
	IDLE,
	LOADING,
}

var _helper: ResourceLoadHelperBase
var _phase := Phase.IDLE
var _asset_path := ""
var _duration := 0.0
var _progress := []


func _init(resource_load_helper: ResourceLoadHelperBase) -> void:
	_helper = resource_load_helper


func reset() -> void:
	_phase = Phase.IDLE
	_asset_path = ""
	_duration = 0.0
	task = null


func start(p_task: TaskBase) -> StartTaskStatus.Status:
	task = p_task
	var asset_task := task as LoadAssetTask
	_asset_path = asset_task.asset_path
	_duration = 0.0
	_phase = Phase.LOADING

	if _helper == null:
		_fail(asset_task, "Resource load helper is invalid.")
		return StartTaskStatus.Status.DONE

	_helper.load_asset_async(_asset_path)
	return StartTaskStatus.Status.CAN_RESUME


func update(elapse_seconds: float, _real_elapse_seconds: float) -> void:
	if _phase != Phase.LOADING or task == null:
		return

	var asset_task := task as LoadAssetTask
	_duration += elapse_seconds
	asset_task.duration = _duration

	# 单次查询同时取状态与进度，避免重复查询。
	_progress.clear()
	match _helper.get_load_status(_asset_path, _progress):
		LoadResourceStatus.Status.SUCCESS:
			var asset: Variant = _helper.get_asset(_asset_path)
			_phase = Phase.IDLE
			asset_task.done = true
			if asset_task.callbacks.on_success.is_valid():
				asset_task.callbacks.on_success.call(_asset_path, asset, _duration, asset_task.user_data)

		LoadResourceStatus.Status.IN_PROGRESS:
			# 进度可能卡在 [0] 或直接跳到 [1]，见 https://github.com/godotengine/godot/issues/65380
			var progress := float(_progress[0]) if not _progress.is_empty() else 0.0
			if asset_task.callbacks.on_update.is_valid():
				asset_task.callbacks.on_update.call(_asset_path, progress, asset_task.user_data)

		LoadResourceStatus.Status.ASSET_ERROR:
			_fail(asset_task, "Failed to load '%s'." % _asset_path)


func _fail(asset_task: LoadAssetTask, error_message: String) -> void:
	_phase = Phase.IDLE
	asset_task.done = true
	if asset_task.callbacks.on_failure.is_valid():
		asset_task.callbacks.on_failure.call(_asset_path, LoadResourceStatus.Status.ASSET_ERROR, error_message, asset_task.user_data)
