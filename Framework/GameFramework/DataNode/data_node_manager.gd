class_name DataNodeManager
extends GameFrameworkModule
## 数据结点管理器。

const ROOT_NAME := "<Root>"

var _root: DataNode


func _init() -> void:
	_root = DataNode.create(ROOT_NAME, null)


var root: DataNode:
	get:
		return _root


func get_data(path: String, node: DataNode = null) -> Variant:
	var current := get_data_node(path, node)
	if current == null:
		push_error("Data node is not exist, path '%s'." % path)
		return null
	return current.data


func set_data(path: String, data: Variant, node: DataNode = null) -> void:
	get_or_add_data_node(path, node).data = data


func get_data_node(path: String, node: DataNode = null) -> DataNode:
	var current: DataNode = node if node != null else _root
	for part in _split_path(path):
		current = current.get_child_by_name(part)
		if current == null:
			return null
	return current


func get_or_add_data_node(path: String, node: DataNode = null) -> DataNode:
	var current: DataNode = node if node != null else _root
	for part in _split_path(path):
		current = current.get_or_add_child(part)
	return current


func remove_node(path: String, node: DataNode = null) -> void:
	var current: DataNode = node if node != null else _root
	var parent := current.parent
	for part in _split_path(path):
		parent = current
		current = current.get_child_by_name(part)
		if current == null:
			return

	if parent != null:
		parent.remove_child_by_name(current.name)


func clear() -> void:
	_root.clear()


func shutdown() -> void:
	_root = null


static func _split_path(path: String) -> PackedStringArray:
	if path.is_empty():
		return PackedStringArray()

	return path.replace("\\", ".").replace("/", ".").split(".", false)
