class_name SliceTestEntity
extends Node2D
## 切片验证用的实体逻辑，实现实体接口的全部成员。

var id := 0
var entity_asset_name := ""
var entity_group: EntityGroup
var is_new_instance := false
var user_data: Variant
var is_shown := false
var is_hidden := false
var recycled := false
var update_count := 0
var attached_children: Array = []


var handle: Variant:
	get:
		return self


func on_init(p_entity_id: int, p_entity_asset_name: String, p_entity_group: EntityGroup, p_is_new_instance: bool, p_user_data: Variant) -> void:
	id = p_entity_id
	entity_asset_name = p_entity_asset_name
	entity_group = p_entity_group
	is_new_instance = p_is_new_instance
	user_data = p_user_data
	is_shown = false
	is_hidden = false
	recycled = false


func on_recycle() -> void:
	id = 0
	entity_asset_name = ""
	recycled = true


func on_show(_user_data: Variant) -> void:
	is_shown = true
	is_hidden = false


func on_hide(_is_shutdown: bool, _user_data: Variant) -> void:
	is_hidden = true
	is_shown = false


func on_attached(child_entity: Variant, _user_data: Variant) -> void:
	attached_children.append(child_entity)


func on_detached(child_entity: Variant, _user_data: Variant) -> void:
	attached_children.erase(child_entity)


func on_attach_to(_parent_entity: Variant, _user_data: Variant) -> void:
	pass


func on_detach_from(_parent_entity: Variant, _user_data: Variant) -> void:
	pass


func on_update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	update_count += 1
