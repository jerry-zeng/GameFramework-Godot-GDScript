class_name PhysicsCheck2D
extends RefCounted
## 2D 形状重叠检测。

## 被检测的目标节点，会自动从查询结果中排除。
var target_node: Node2D

## 物理形状查询参数。
var query_parameters: PhysicsShapeQueryParameters2D

## 最近一次检测命中的碰撞节点列表，已过滤、已去重。
var colliding_nodes: Array[Node2D] = []

var _max_results := 32


var colliding_count: int:
	get:
		return colliding_nodes.size()


## 创建检测实例，target_node 同时用于设置查询变换。
## collision_mask 为 0 表示不限制层，max_results 为 0 表示不限制结果数。
static func create(target_node: Node2D, shape: Shape2D, collision_mask: int = 0, max_results: int = 32, collide_with_bodies: bool = true, collide_with_areas: bool = false, margin: float = 0.0) -> PhysicsCheck2D:
	var check := PhysicsCheck2D.new()
	check.target_node = target_node
	check._max_results = max_results
	check.query_parameters = PhysicsShapeQueryParameters2D.new()
	check.query_parameters.shape = shape
	check.query_parameters.transform = target_node.global_transform
	check.query_parameters.collision_mask = collision_mask
	check.query_parameters.collide_with_bodies = collide_with_bodies
	check.query_parameters.collide_with_areas = collide_with_areas
	check.query_parameters.margin = margin
	return check


## 执行检测，返回是否存在有效碰撞节点。
## 每次检测都会用目标节点的当前变换刷新查询位置，支持持久持有后重复调用。
func is_colliding() -> bool:
	query_parameters.transform = target_node.global_transform
	var space_state := target_node.get_world_2d().direct_space_state
	var results := space_state.intersect_shape(query_parameters, _max_results) if _max_results > 0 else space_state.intersect_shape(query_parameters)

	colliding_nodes.clear()
	for result: Dictionary in results:
		var collider := result["collider"] as Node2D
		if collider != null and collider != target_node and collider.is_inside_tree() and collider.visible:
			colliding_nodes.append(collider)

	return not colliding_nodes.is_empty()


## 执行检测并返回按距离升序排列的碰撞节点列表。
func get_colliding_nodes_sorted() -> Array[Node2D]:
	is_colliding()
	var origin := target_node.global_position
	colliding_nodes.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return origin.distance_squared_to(a.global_position) < origin.distance_squared_to(b.global_position))
	return colliding_nodes


## 必须在 CanvasItem 的 _draw 内部调用，否则不生效。
func draw_debug_lines(color: Color = Color.GREEN, line_width: float = 2.0) -> void:
	for node in colliding_nodes:
		target_node.draw_line(Vector2.ZERO, target_node.to_local(node.global_position), color, line_width)


func clear() -> void:
	target_node = null
	query_parameters = null
	colliding_nodes.clear()
