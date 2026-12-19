class_name ResourceInformationWindow
extends ScrollableDebuggerWindowBase
## 资源系统信息调试器窗口（资产 / 二进制加载代理计数）。


func on_draw_scrollable_window() -> void:
	draw.title("Resource Information")

	var resource_manager := GameFrameworkEntry.find_module(ResourceManager) as ResourceManager
	if resource_manager == null:
		draw.label("Resource manager is invalid.")
		return

	draw.space()
	draw.title("Asset Load Agents")
	draw.begin_table()
	draw.draw_item("Resource Mode", "Package" if resource_manager.resource_mode == ResourceMode.Mode.PACKAGE else "Updatable")
	draw.draw_item("Total Agents", str(resource_manager.total_asset_agent_count))
	draw.draw_item("Free Agents", str(resource_manager.free_asset_agent_count))
	draw.draw_item("Working Agents", str(resource_manager.working_asset_agent_count))
	draw.draw_item("Waiting Tasks", str(resource_manager.waiting_asset_task_count))
	draw.end_table()

	draw.space()
	draw.title("Binary Load Agents")
	draw.begin_table()
	draw.draw_item("Total Agents", str(resource_manager.total_binary_agent_count))
	draw.draw_item("Free Agents", str(resource_manager.free_binary_agent_count))
	draw.draw_item("Working Agents", str(resource_manager.working_binary_agent_count))
	draw.draw_item("Waiting Tasks", str(resource_manager.waiting_binary_task_count))
	draw.end_table()
