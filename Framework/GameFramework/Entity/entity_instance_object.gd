class_name EntityInstanceObject
extends ObjectBase
## 实体实例对象，交给对象池管理复用。

var entity_asset: Variant
var entity_helper: EntityHelperBase


static func create(p_name: String, p_entity_asset: Variant, p_entity_instance: Variant, p_entity_helper: EntityHelperBase) -> EntityInstanceObject:
	if p_entity_asset == null:
		push_error("Entity asset is invalid.")
		return null

	if p_entity_helper == null:
		push_error("Entity helper is invalid.")
		return null

	var entity_instance_object := EntityInstanceObject.new()
	entity_instance_object.initialize(p_entity_instance, p_name)
	entity_instance_object.entity_asset = p_entity_asset
	entity_instance_object.entity_helper = p_entity_helper
	return entity_instance_object


func release(_is_shutdown: bool) -> void:
	# 组件退树后辅助器与实体实例都可能已被释放，此时无需再走释放流程。
	if not is_instance_valid(entity_helper) or not is_instance_valid(target):
		return

	entity_helper.release_entity(entity_asset, target)
