class_name GFPath
extends RefCounted
## 路径相关的实用函数。


## 获取规范的路径。
static func get_regular_path(path: String) -> String:
	return path.replace("\\", "/")


## 获取远程格式的路径（带有 file:// 或 http:// 前缀）。
static func get_remote_path(path: String) -> String:
	var regular_path := get_regular_path(path)
	# 导出构建里，已经位于工程目录下的绝对路径不需要再加前缀。
	if not OS.has_feature("editor") and is_sub_path(regular_path, ProjectSettings.globalize_path(path)):
		return regular_path

	if regular_path.contains("://"):
		return regular_path

	return ("file:///" + regular_path).replace("file:////", "file:///")


## 检查路径是否等于或位于指定根路径下。
static func is_sub_path(path: String, root_path: String) -> bool:
	var regular_path := get_regular_path(path)
	var regular_root_path := get_regular_path(root_path)
	if regular_path.is_empty() or regular_root_path.is_empty():
		return false

	if regular_path == regular_root_path:
		return true

	if not regular_root_path.ends_with("/"):
		regular_root_path += "/"

	return regular_path.begins_with(regular_root_path)
