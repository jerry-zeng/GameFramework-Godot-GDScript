class_name ShowEntityLogicInfo
extends RefCounted
## 显示实体时携带的用户数据，指定实体逻辑类型。
## 核心层的 ShowEntityInfo 已占用同名类，因此改名。

var entity_logic_type: Variant
var user_data: Variant


static func create(p_entity_logic_type: Variant, p_user_data: Variant) -> ShowEntityLogicInfo:
	var info := ShowEntityLogicInfo.new()
	info.entity_logic_type = p_entity_logic_type
	info.user_data = p_user_data
	return info
