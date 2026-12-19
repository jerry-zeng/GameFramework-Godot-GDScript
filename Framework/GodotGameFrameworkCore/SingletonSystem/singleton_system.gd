class_name SingletonSystem
extends RefCounted
## 单例系统，登记单例实例并通过更新驱动器轮询它们。

static var _update_driver: UpdateDriver
static var _singletons: Array = []
static var _updates: Array = []
static var _fixed_updates: Array = []
## 节点名 -> 节点。
static var _nodes: Dictionary = {}
static var _listeners_registered := false


## 设置 Update 驱动器，由 Godot 侧的节点在初始化时调用以注入驱动。
static func set_update_driver(driver: UpdateDriver) -> void:
	_update_driver = driver
	_register_listeners()


## 登记非节点单例。
static func retain(singleton: Variant) -> void:
	_register_listeners()
	_singletons.append(singleton)
	_build_life_cycle(singleton)


## 登记节点单例，同名节点已登记时不再重复登记。
static func retain_node(node: Node, singleton: Variant) -> void:
	_register_listeners()
	if _nodes.has(String(node.name)):
		return

	_nodes[String(node.name)] = node
	_build_life_cycle(singleton)


## 释放节点单例。
static func release_node(node: Node, singleton: Variant) -> void:
	var node_name := String(node.name)
	if not _nodes.has(node_name):
		return

	_nodes.erase(node_name)
	node.queue_free()
	_release_life_cycle(singleton)


## 释放非节点单例。
static func release(singleton: Variant) -> void:
	if not _singletons.has(singleton):
		return

	_singletons.erase(singleton)
	_release_life_cycle(singleton)


## 释放全部单例。
static func release_all() -> void:
	for node: Node in _nodes.values():
		node.queue_free()
	_nodes.clear()

	for i in range(_singletons.size() - 1, -1, -1):
		_singletons[i].release()
	_singletons.clear()


## 获取已登记的节点单例，不存在或已失效时返回 null。
static func get_node(node_name: String) -> Node:
	var node: Variant = _nodes.get(node_name, null)
	if node != null and not is_instance_valid(node):
		_nodes.erase(node_name)
		return null

	return node


static func contains_key(node_name: String) -> bool:
	return get_node(node_name) != null


## 按类名获取已登记的非节点单例。
static func get_singleton(singleton_name: String) -> Variant:
	for singleton: Variant in _singletons:
		if singleton is Object and GFScript.get_class_name(singleton.get_script()) == singleton_name:
			return singleton

	return null


static func _build_life_cycle(singleton: Variant) -> void:
	if singleton.has_method("on_update"):
		_updates.append(singleton)

	if singleton.has_method("on_fixed_update"):
		_fixed_updates.append(singleton)


static func _release_life_cycle(singleton: Variant) -> void:
	_updates.erase(singleton)
	_fixed_updates.erase(singleton)


## 没有更新驱动器时只登记单例，不注册轮询。
static func _register_listeners() -> void:
	if _listeners_registered or _update_driver == null:
		return

	_listeners_registered = true
	_update_driver.add_update_listener(_on_update)
	_update_driver.add_fixed_update_listener(_on_fixed_update)


static func _on_update(delta: float) -> void:
	for update: Variant in _updates.duplicate():
		if update.has_method("on_update"):
			update.on_update(delta)


static func _on_fixed_update(delta: float) -> void:
	for fixed_update: Variant in _fixed_updates.duplicate():
		if fixed_update.has_method("on_fixed_update"):
			fixed_update.on_fixed_update(delta)
