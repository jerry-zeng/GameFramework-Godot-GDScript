class_name NodeExtension
extends RefCounted
## Godot Node 扩展工具。
##
## C# 版是泛型扩展方法，GDScript 没有泛型与扩展方法，
## 因此改为静态方法并显式传入节点，类型参数 type 支持：
## 引擎类名（String）、脚本（GDScript）或判断 Callable。


## 获取或添加指定类型的子节点。
## 指定名称的子节点已存在且类型匹配时直接返回，否则创建新的节点并添加为子节点。
static func get_or_add_child(parent: Node, type: Variant, child_name: String) -> Node:
	var child := parent.get_node_or_null(child_name)
	if child != null and matches(child, type):
		return child

	var new_child: Node = null
	if type is Script:
		new_child = type.new() as Node
	elif type is String:
		new_child = ClassDB.instantiate(type) as Node

	if new_child == null:
		push_error("Can not create child node '%s'." % child_name)
		return null

	new_child.name = child_name
	parent.add_child(new_child)
	return new_child


## 获取第一个指定类型的子节点，未找到返回 null。
static func get_child_of_type(parent: Node, type: Variant) -> Node:
	for i in parent.get_child_count():
		var child := parent.get_child(i)
		if matches(child, type):
			return child

	return null


## 获取所有指定类型的子节点列表。
static func get_children_of_type(parent: Node, type: Variant) -> Array:
	var result: Array = []
	for i in parent.get_child_count():
		var child := parent.get_child(i)
		if matches(child, type):
			result.append(child)

	return result


## 按名称获取指定类型的子节点，未找到返回 null。
static func get_child_by_name(parent: Node, type: Variant, child_name: String) -> Node:
	var child := parent.get_node_or_null(child_name)
	if child != null and matches(child, type):
		return child

	return null


## 在所有子孙节点中查找第一个指定类型的节点，未找到返回 null。
static func find_child_of_type(parent: Node, type: Variant) -> Node:
	for i in parent.get_child_count():
		var child := parent.get_child(i)
		if matches(child, type):
			return child

		var found := find_child_of_type(child, type)
		if found != null:
			return found

	return null


## 在所有子孙节点中查找所有指定类型的节点（深度优先）。
static func find_children_of_type(parent: Node, type: Variant) -> Array:
	var result: Array = []
	_find_children_of_type(parent, type, result)
	return result


## 移除所有子节点。
static func remove_all_children(parent: Node) -> void:
	for i in range(parent.get_child_count() - 1, -1, -1):
		parent.get_child(i).queue_free()


## 获取父节点并转换为指定类型，无父节点或类型不匹配返回 null。
static func get_parent_of_type(node: Node, type: Variant) -> Node:
	var parent := node.get_parent()
	if parent != null and matches(parent, type):
		return parent

	return null


static func _find_children_of_type(parent: Node, type: Variant, result: Array) -> void:
	for i in parent.get_child_count():
		var child := parent.get_child(i)
		if matches(child, type):
			result.append(child)

		_find_children_of_type(child, type, result)


## 判断节点是否属于指定类型，type 支持引擎类名（String）、脚本（GDScript）或判断 Callable。
static func matches(node: Node, type: Variant) -> bool:
	if type is Callable:
		return type.call(node)

	if type is String:
		return node.is_class(type)

	if type is Script:
		var script := node.get_script() as Script
		while script != null:
			if script == type:
				return true
			script = script.get_base_script()

	return false
