class_name EnvironmentInformationWindow
extends ScrollableDebuggerWindowBase
## 环境信息调试器窗口。


func on_draw_scrollable_window() -> void:
	draw.title("Environment Information")
	draw.begin_table()
	draw.draw_item("Godot Version", str(Engine.get_version_info()["string"]))
	draw.draw_item("Architecture", Engine.get_architecture_name())
	draw.draw_item("Debug Build", str(OS.is_debug_build()))
	draw.draw_item("Editor Hint", str(Engine.is_editor_hint()))
	draw.draw_item("Project Name", str(ProjectSettings.get_setting("application/config/name", "")))
	draw.draw_item("Project Version", str(ProjectSettings.get_setting("application/config/version", "")))
	draw.draw_item("Main Scene", str(ProjectSettings.get_setting("application/run/main_scene", "")))
	draw.draw_item("Executable Path", OS.get_executable_path())
	draw.draw_item("Command Line Args", " ".join(OS.get_cmdline_args()))
	draw.draw_item("Feature: Editor", str(OS.has_feature("editor")))
	draw.draw_item("Feature: Template", str(OS.has_feature("template")))
	draw.end_table()
