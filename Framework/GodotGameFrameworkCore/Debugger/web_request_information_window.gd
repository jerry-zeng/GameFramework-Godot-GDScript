class_name WebRequestInformationWindow
extends ScrollableDebuggerWindowBase
## Web 请求信息调试器窗口（代理计数）。


func on_draw_scrollable_window() -> void:
	draw.title("Web Request Information")

	var web_request_manager := GameFrameworkEntry.find_module(WebRequestManager) as WebRequestManager
	if web_request_manager == null:
		draw.label("Web request manager is invalid.")
		return

	draw.begin_table()
	draw.draw_item("Total Agents", str(web_request_manager.total_agent_count))
	draw.draw_item("Free Agents", str(web_request_manager.free_agent_count))
	draw.draw_item("Working Agents", str(web_request_manager.working_agent_count))
	draw.draw_item("Waiting Tasks", str(web_request_manager.waiting_task_count))
	draw.end_table()
