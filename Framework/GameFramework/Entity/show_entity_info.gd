class_name ShowEntityInfo
extends RefCounted
## 显示实体请求信息，作为加载资源时的用户数据传递。

var serial_id: int
var entity_id: int
var entity_group: EntityGroup
var user_data: Variant


static func create(p_serial_id: int, p_entity_id: int, p_entity_group: EntityGroup, p_user_data: Variant) -> ShowEntityInfo:
	var show_entity_info := ShowEntityInfo.new()
	show_entity_info.serial_id = p_serial_id
	show_entity_info.entity_id = p_entity_id
	show_entity_info.entity_group = p_entity_group
	show_entity_info.user_data = p_user_data
	return show_entity_info
