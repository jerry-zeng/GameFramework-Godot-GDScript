class_name DownloadTask
extends TaskBase
## 下载任务。

static var _serial := 0

var status: DownloadTaskStatus.Status = DownloadTaskStatus.Status.TODO
var download_path := ""
var download_uri := ""
var flush_size := 0
var timeout := 0.0


static func create(
	p_download_path: String,
	p_download_uri: String,
	p_tag: String,
	p_priority: int,
	p_flush_size: int,
	p_timeout: float,
	p_user_data: Variant
) -> DownloadTask:
	_serial += 1

	var task := DownloadTask.new()
	task.initialize_task(_serial, p_tag, p_priority, p_user_data)
	task.download_path = p_download_path
	task.download_uri = p_download_uri
	task.flush_size = p_flush_size
	task.timeout = p_timeout
	task.description = p_download_path
	return task
