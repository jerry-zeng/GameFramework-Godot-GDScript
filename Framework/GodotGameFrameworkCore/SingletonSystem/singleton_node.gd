class_name SingletonNode
extends Node
## 节点单例基类。
##
## C# 版是泛型 SingletonNode<T>，GDScript 的静态变量不按子类隔离，
## 因此实例统一由 SingletonSystem 按类名登记，子类用静态方法获取：
## static func get_instance() -> Xxx:
##     return SingletonNode.get_or_create(Xxx) as Xxx


## 获取或创建唯一实例。
static func get_or_create(script: GDScript) -> SingletonNode:
	var instance_name := GFScript.get_class_name(script)
	var node := SingletonSystem.get_node(instance_name)
	if node == null:
		node = script.new() as SingletonNode
		node.name = instance_name

		# 延迟加入场景树根节点，避免在入树回调链中 add_child 报错。
		var tree := Engine.get_main_loop() as SceneTree
		tree.root.call_deferred("add_child", node)

		node.active()

	SingletonSystem.retain_node(node, node)
	return node as SingletonNode


## 激活接口，通常用于在某个时机手动实例化。
func active() -> void:
	pass


## 释放接口。
func release() -> void:
	on_release()
	SingletonSystem.release_node(self, self)


func on_release() -> void:
	pass


func _ready() -> void:
	if SingletonSystem.get_node(String(name)) == self:
		on_load()
	else:
		# 删除重复的实例。
		queue_free()


func on_load() -> void:
	pass


func _exit_tree() -> void:
	if SingletonSystem.get_node(String(name)) == self:
		release()
