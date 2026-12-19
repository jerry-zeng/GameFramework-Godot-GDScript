class_name EntityHelperBase
extends Node
## 实体辅助器基类，抽象实体的创建、实例化与释放操作。


## 由实体实例创建实体逻辑，失败时返回 null。
func create_entity(_entity_instance: Variant, _entity_group: EntityGroup, _user_data: Variant) -> Variant:
	push_error("Entity helper must override create_entity.")
	return null


## 实例化实体资源，返回实体实例，失败时返回 null。
func instantiate_entity(_entity_asset: Variant) -> Variant:
	push_error("Entity helper must override instantiate_entity.")
	return null


## 释放实体实例。
func release_entity(_entity_asset: Variant, _entity_instance: Variant) -> void:
	push_error("Entity helper must override release_entity.")
