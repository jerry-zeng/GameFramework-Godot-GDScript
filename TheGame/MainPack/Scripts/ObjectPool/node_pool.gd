class_name NodePool
extends SingletonNode
## 通用 Node 对象池，基于 GF.ObjectPool。
##
## 池化的节点需要实现 on_get() 与 on_release()（对应 C# 的 IPoolable 接口）。

var config: NodePoolConfig

## 每种场景对应的容器节点（挂在 NodePool 下），归还时对象放回此处。
static var _containers: Array[PoolContainer] = []

## 节点实例编号 → 所属池容器。获取时记录，归还时查询并清理。
static var _node_to_container: Dictionary = {}

## 池名 → PackedScene，获取时懒加载实例化用。
static var _pool_scenes: Dictionary = {}


static func get_instance() -> NodePool:
	return SingletonNode.get_or_create(NodePool) as NodePool


func on_load() -> void:
	super.on_load()

	config = GF.resource().load_asset(ResourcesCollectionConstant.Resources_NodePoolConfigRes) as NodePoolConfig
	if config == null:
		Log.warning("[NodePool] 未找到 NodePoolConfig: %s" % ResourcesCollectionConstant.Resources_NodePoolConfigRes)
		return

	if config.entries.is_empty():
		Log.warning("[NodePool] NodePoolConfig.Entries 为空，请在编辑器中点击 Scan 按钮生成。")
		return

	var seen_pools := {}

	for entry in config.entries:
		if entry == null or entry.scene.is_empty():
			Log.warning("[NodePool] 跳过空条目")
			continue

		var scene_path := entry.scene
		var pool_name := scene_path

		if seen_pools.has(pool_name):
			Log.warning("[NodePool] 跳过重复条目: %s" % pool_name)
			continue
		seen_pools[pool_name] = true

		if GF.object_pool().has_object_pool(NodeObject, pool_name):
			Log.info("[NodePool] 池已存在，跳过: %s" % pool_name)
			continue

		var packed_scene := ResourceLoader.load(scene_path) as PackedScene
		if packed_scene == null:
			Log.warning("[NodePool] 无法加载场景: %s" % scene_path)
			continue

		var container := PoolContainer.new(pool_name)
		add_child(container)
		_containers.append(container)

		var capacity := entry.capacity if entry.capacity > 0 else config.default_capacity
		var expire_time := entry.expire_time if entry.expire_time > 0.0 else config.default_expire_time
		var auto_release := entry.auto_release_interval if entry.auto_release_interval > 0.0 else config.default_auto_release_interval

		# 创建池（懒加载，不预实例化）
		GF.object_pool().create_object_pool(NodeObject, pool_name, false, auto_release, capacity, expire_time, 0)
		_pool_scenes[pool_name] = packed_scene

		Log.info("[NodePool] 已注册: %s (容量=%d, 过期=%ss, 懒加载)" % [scene_path, capacity, expire_time])


## ── 获取 ──

## 从池中获取节点，parent 非空时自动挂到该父节点下。
static func acquire(scene_path: String, parent: Node = null) -> Node:
	var pool := GF.object_pool().get_object_pool(NodeObject, scene_path)
	if pool == null:
		Log.error("[NodePool] 对象池不存在: %s" % scene_path)
		return null

	var node_object := pool.spawn(scene_path) as NodeObject
	# 池中无闲置对象 → 懒加载实例化新的
	if node_object == null:
		var packed_scene: PackedScene = _pool_scenes.get(scene_path)
		if packed_scene == null:
			Log.error("[NodePool] 无法实例化：未找到 PackedScene: %s" % scene_path)
			return null

		var new_node := packed_scene.instantiate()
		if not new_node.has_method("on_get") or not new_node.has_method("on_release"):
			Log.error("[NodePool] 实例化的节点未实现 on_get/on_release: %s" % scene_path)
			new_node.queue_free()
			return null

		# 挂在容器下
		var container := _try_get_container(scene_path)
		if container != null:
			container.add_child(new_node)

		# 注册到池（spawned = true 表示已获取状态），对象池自动管理容量
		node_object = NodeObject.create(scene_path, new_node)
		pool.register(node_object, true)

	var node := node_object.target as Node
	if node == null:
		Log.error("[NodePool] Target 不是 Node: %s" % scene_path)
		pool.unspawn(node_object)
		return null

	if node.has_method("on_get"):
		node.on_get()

	_set_visible(node, true)

	# 挂到请求的父节点下（会从容器下摘走）
	if parent != null:
		var current_parent := node.get_parent()
		if current_parent != null:
			current_parent.remove_child(node)
		parent.add_child(node)

	# 记录归属容器（归还时用）
	var return_container := _try_get_container(scene_path)
	if return_container != null:
		_node_to_container[node.get_instance_id()] = return_container

	return node


## ── 归还 ──

## 归还 NodeObject 到池中。
static func release_object(node_object: NodeObject) -> void:
	if node_object == null:
		return

	var target := node_object.target as Node
	if target == null:
		return

	var id := target.get_instance_id()
	if not _node_to_container.has(id):
		Log.warning("[NodePool] 无法归还：未找到节点 %s 的归属池" % target.name)
		return

	var container: PoolContainer = _node_to_container[id]
	_node_to_container.erase(id)

	if target.has_method("on_release"):
		target.on_release()

	_set_visible(target, false)

	if target.get_parent() != container:
		container.add_child(target)

	var pool := GF.object_pool().get_object_pool(NodeObject, container.pool_name)
	if pool != null:
		pool.unspawn(node_object)
	else:
		Log.warning("[NodePool] 无法归还：对象池 '%s' 不存在" % container.pool_name)


## 归还池化节点到池中。
static func release_node(node: Node) -> void:
	if node == null:
		return

	var id := node.get_instance_id()
	if not _node_to_container.has(id):
		Log.warning("[NodePool] 无法归还节点：未找到节点 %s 的归属池" % node.name)
		return

	var container: PoolContainer = _node_to_container[id]

	# 从池中反向找到 NodeObject 包装
	var pool := GF.object_pool().get_object_pool(NodeObject, container.pool_name)
	if pool == null:
		Log.warning("[NodePool] 无法归还：对象池 '%s' 不存在" % container.pool_name)
		return

	pool.unspawn_target(node)

	if node.has_method("on_release"):
		node.on_release()

	_set_visible(node, false)

	var current_parent := node.get_parent()
	if current_parent != null:
		current_parent.remove_child(node)

	if node.get_parent() != container:
		container.add_child(node)

	_node_to_container.erase(id)


## 回收所有已获取的节点到池中。
static func release_all() -> void:
	# 先收集所有编号，避免迭代时修改字典
	var ids := _node_to_container.keys()
	for id: int in ids:
		if not _node_to_container.has(id):
			continue

		var node := _node_from_id(id)
		if node != null and node.has_method("on_release"):
			release_node(node)
		elif node == null:
			# 节点已被外部释放，清理残留的追踪记录
			_node_to_container.erase(id)


## 回收指定场景的所有已获取节点到池中，scene_path 同时也是池名称。
static func release_all_of(scene_path: String) -> void:
	if scene_path.is_empty():
		return

	var ids := _node_to_container.keys()
	for id: int in ids:
		var container: PoolContainer = _node_to_container.get(id)
		if container == null or container.pool_name != scene_path:
			continue

		var node := _node_from_id(id)
		if node != null and node.has_method("on_release"):
			release_node(node)
		elif node == null:
			_node_to_container.erase(id)


## ── 容器查找 ──

static func _try_get_container(scene_path: String) -> PoolContainer:
	for container in _containers:
		if container.pool_name == scene_path:
			return container

	return null


static func _node_from_id(id: int) -> Node:
	var obj := instance_from_id(id)
	if obj == null or not is_instance_valid(obj):
		return null

	return obj as Node


static func _set_visible(node: Node, visible_value: bool) -> void:
	if node is CanvasItem:
		(node as CanvasItem).visible = visible_value
	elif node is Node3D:
		(node as Node3D).visible = visible_value
