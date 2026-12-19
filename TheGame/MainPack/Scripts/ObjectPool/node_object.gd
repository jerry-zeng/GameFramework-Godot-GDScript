class_name NodeObject
extends ObjectBase
## 对象池中的节点包装对象。


static func create(p_name: String, node: Node) -> NodeObject:
	var node_object := NodeObject.new()
	node_object.initialize(node, p_name)
	return node_object


func release(_is_shutdown: bool) -> void:
	var node := target as Node
	if node != null:
		node.queue_free()
