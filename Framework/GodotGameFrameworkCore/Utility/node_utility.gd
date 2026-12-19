class_name NodeUtility
extends RefCounted
## 节点与路径相关的工具。


## 实例化打包的场景资源，asset 不是 PackedScene 时返回 null。
static func instantiate_pack(asset: Variant) -> Variant:
	var packed_scene := asset as PackedScene
	if packed_scene == null:
		GFLog.error("NodeUtility.instantiate_pack: asset is not PackedScene")
		return null

	return packed_scene.instantiate()


static func release_node(node: Variant) -> void:
	var target := node as Node
	if target != null:
		target.queue_free()


## 获取场景根节点脚本的类名，场景或脚本不存在时返回空字符串。
static func get_scene_script_class_name(scene: Variant) -> String:
	var packed_scene := scene as PackedScene
	if packed_scene == null:
		return ""

	var state := packed_scene.get_state()
	if state == null:
		return ""

	for i in state.get_node_property_count(0):
		if state.get_node_property_name(0, i) != "script":
			continue

		var script := state.get_node_property_value(0, i) as GDScript
		if script != null:
			return GFScript.get_class_name(script)

	return ""


## 获取节点脚本的类名，节点无脚本时返回空字符串。
static func get_node_script_class_name(node: Node) -> String:
	if node == null:
		return ""

	var script := node.get_script() as GDScript
	if script == null:
		return ""

	return GFScript.get_class_name(script)


## 收集指定文件夹下所有指定后缀的文件路径。
static func collection_files_by_extension(dir_path: String, extension: String, results: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return

	for file_name in dir.get_files():
		if file_name.ends_with(extension):
			results.append(dir_path.path_join(file_name))

	for sub_dir_name in dir.get_directories():
		collection_files_by_extension(dir_path.path_join(sub_dir_name), extension, results)


## 加载并校验版本清单。JSON 截断、字段缺失或包数据无效时返回 null 并记录具体原因。
static func load_and_validate_version_list(file_name: String) -> PackVersionList:
	var path := "user://".path_join(file_name)
	if not FileAccess.file_exists(path):
		print("[EasySave] 版本文件不存在: %s" % path)
		return null

	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("[EasySave] 版本文件为空或截断: %s" % path)
		return null

	if not text.strip_edges().begins_with("{") or not text.strip_edges().ends_with("}"):
		push_error("[EasySave] 版本文件 JSON 格式损坏，缺少花括号: %s" % path)
		return null

	var version_list := PackVersionList.from_json(text)
	if version_list == null:
		push_error("[EasySave] 版本文件 JSON 解析失败: %s" % path)
		return null

	var error := version_list.validate()
	if not error.is_empty():
		push_error("[EasySave] 版本文件数据校验失败: %s. 文件=%s" % [error, path])
		return null

	return version_list


## 计算文件的 SHA256 哈希值，读取失败时返回空字符串。
static func compute_sha256(file_path: String) -> String:
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return ""

	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	while not file.eof_reached():
		context.update(file.get_buffer(1024 * 1024))

	return context.finish().hex_encode()


## 比较语义化版本号。a > b 返回 1，a == b 返回 0，a < b 返回 -1。
static func compare_versions(a: String, b: String) -> int:
	if a.is_empty() and b.is_empty():
		return 0
	if a.is_empty():
		return -1
	if b.is_empty():
		return 1

	var a_parts := a.split(".")
	var b_parts := b.split(".")
	for i in maxi(a_parts.size(), b_parts.size()):
		var a_num := int(a_parts[i]) if i < a_parts.size() and a_parts[i].is_valid_int() else 0
		var b_num := int(b_parts[i]) if i < b_parts.size() and b_parts[i].is_valid_int() else 0
		if a_num > b_num:
			return 1
		if a_num < b_num:
			return -1

	return 0


## 获取当前 App 版本号，来自 project.godot 的 application/config/version。
static func get_app_version() -> String:
	var version := str(ProjectSettings.get_setting("application/config/version", "")).strip_edges()
	return "1.0.0" if version.is_empty() else version


## 获取指定目录所在磁盘的剩余空间，失败或平台不支持时返回 -1。
static func get_free_disk_space(dir: String) -> int:
	if dir.is_empty():
		return -1

	# Godot 没有跨平台的磁盘剩余空间接口，只在桌面系统通过命令行查询，其余平台返回 -1 表示未知。
	var global_dir := ProjectSettings.globalize_path(dir).replace("'", "'\\''")
	var program := ""
	var args := PackedStringArray()
	var scale := 1

	if OS.has_feature("windows"):
		program = "powershell"
		args = PackedStringArray(["-Command", "(Get-Item '%s').PSDrive.Free" % global_dir])
	elif OS.has_feature("macos") or OS.has_feature("linux"):
		program = "sh"
		args = PackedStringArray(["-c", "df -k '%s' | tail -1 | awk '{print $4}'" % global_dir])
		scale = 1024
	else:
		return -1

	var output: Array = []
	if OS.execute(program, args, output, true) != 0 or output.is_empty():
		return -1

	var text := str(output[0]).strip_edges()
	if not text.is_valid_int():
		return -1

	return int(text) * scale
