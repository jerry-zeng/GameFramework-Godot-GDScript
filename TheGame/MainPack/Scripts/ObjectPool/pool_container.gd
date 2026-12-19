class_name PoolContainer
extends Node
## 单个池的容器节点，归还的对象都挂在这里。

var pool_name: String = ""


func _init(p_pool_name: String = "") -> void:
	pool_name = p_pool_name
	name = p_pool_name
