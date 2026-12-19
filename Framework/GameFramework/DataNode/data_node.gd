class_name DataNode
extends RefCounted
## 数据结点。

const PATH_SEPARATORS := [".", "/", "\\"]

var name: String
var data: Variant

# 父结点持有子结点，子结点只能弱引用父结点，否则形成 RefCounted 无法回收的循环。
var _parent_ref: WeakRef
var _children: Array[DataNode] = []


var parent: DataNode:
	get:
		return _parent_ref.get_ref() as DataNode if _parent_ref != null else null


var full_name: String:
	get:
		var parent_node := parent
		return name if parent_node == null else "%s.%s" % [parent_node.full_name, name]


var child_count: int:
	get:
		return _children.size()


static func create(node_name: String, node_parent: DataNode) -> DataNode:
	if not is_valid_name(node_name):
		push_error("Name of data node is invalid.")
		return null

	var node := DataNode.new()
	node.name = node_name
	node._parent_ref = weakref(node_parent)
	return node


static func is_valid_name(node_name: String) -> bool:
	if node_name.is_empty():
		return false

	for separator: String in PATH_SEPARATORS:
		if node_name.contains(separator):
			return false

	return true


func has_child(index: int) -> bool:
	return index >= 0 and index < _children.size()


func has_child_by_name(child_name: String) -> bool:
	return _find_child(child_name) != null


func get_child(index: int) -> DataNode:
	return _children[index] if has_child(index) else null


func get_child_by_name(child_name: String) -> DataNode:
	return _find_child(child_name)


func get_or_add_child(child_name: String) -> DataNode:
	var child := _find_child(child_name)
	if child != null:
		return child

	child = DataNode.create(child_name, self)
	if child != null:
		_children.append(child)
	return child


func get_all_children() -> Array[DataNode]:
	return _children.duplicate()


func remove_child(index: int) -> void:
	if has_child(index):
		_children.remove_at(index)


func remove_child_by_name(child_name: String) -> void:
	var child := _find_child(child_name)
	if child != null:
		_children.erase(child)


func clear() -> void:
	data = null
	_children.clear()


func _find_child(child_name: String) -> DataNode:
	for child in _children:
		if child.name == child_name:
			return child
	return null
