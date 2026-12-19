class_name DownloadInformationWindow
extends ScrollableDebuggerWindowBase
## 下载信息调试器窗口（代理计数）。


func on_draw_scrollable_window() -> void:
	draw.title("Download Information")

	var download_manager := GameFrameworkEntry.find_module(DownloadManager) as DownloadManager
	if download_manager == null:
		draw.label("Download manager is invalid.")
		return

	draw.begin_table()
	draw.draw_item("Total Agents", str(download_manager.total_agent_count))
	draw.draw_item("Free Agents", str(download_manager.free_agent_count))
	draw.draw_item("Working Agents", str(download_manager.working_agent_count))
	draw.draw_item("Waiting Tasks", str(download_manager.waiting_task_count))
	draw.end_table()
