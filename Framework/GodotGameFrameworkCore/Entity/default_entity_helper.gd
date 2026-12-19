class_name DefaultEntityHelper
extends EntityHelperBase
## 默认实体辅助器，基于 PackedScene 实例化与 Node 释放。


func instantiate_entity(entity_asset: Variant) -> Variant:
	var packed_scene := entity_asset as PackedScene
	if packed_scene == null:
		GFLog.warning("Entity asset is not a PackedScene: %s." % entity_asset)
		return null

	return packed_scene.instantiate()


## 实体实例必须实现实体逻辑接口的全部成员，这里用 on_init 与 on_show 判断是否具备。
func create_entity(entity_instance: Variant, entity_group: EntityGroup, _user_data: Variant) -> Variant:
	if entity_instance == null:
		GFLog.warning("Entity instance is invalid.")
		return null

	if not entity_instance.has_method("on_init") or not entity_instance.has_method("on_show"):
		GFLog.warning("Entity instance is not an entity logic: %s." % entity_instance)
		return null

	var node := entity_instance as Node
	if node == null:
		GFLog.warning("Entity instance is not a Node: %s." % entity_instance)
		return null

	if entity_group != null and is_instance_valid(entity_group.helper) and node.get_parent() != entity_group.helper:
		entity_group.helper.add_child(node)

	var canvas_item := node as CanvasItem
	if canvas_item != null:
		canvas_item.move_to_front()

	return entity_instance


func release_entity(_entity_asset: Variant, entity_instance: Variant) -> void:
	var node := entity_instance as Node
	if node != null:
		node.queue_free()
