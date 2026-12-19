class_name SceneInformationWindow
extends ScrollableDebuggerWindowBase
## 场景信息调试器窗口。


func on_draw_scrollable_window() -> void:
	var scene_tree := component.get_tree()

	draw.title("Scene Information")
	draw.begin_table()
	draw.draw_item("Current Scene", str(scene_tree.current_scene.name) if scene_tree.current_scene != null else "<None>")
	draw.draw_item("Scene File", scene_tree.current_scene.scene_file_path if scene_tree.current_scene != null else "<None>")
	draw.draw_item("Tree Paused", str(scene_tree.paused))
	draw.draw_item("FPS", "%.2f (%.0f)" % [component.current_fps, Engine.get_frames_per_second()])
	draw.draw_item("Process Time", "%.2f ms" % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0))
	draw.draw_item("Physics Process Time", "%.2f ms" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0))
	draw.draw_item("Object Count", "%.0f" % Performance.get_monitor(Performance.OBJECT_COUNT))
	draw.draw_item("Node Count", "%.0f" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	draw.draw_item("Orphan Node Count", "%.0f" % Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	draw.draw_item("Resource Count", "%.0f" % Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	draw.end_table()
