class_name EntityConfig
extends RefCounted
## Luban 生成的实体配置。

var id := 0
var entity_id := 0
var asset_path := ""
var entity_group_name := ""
var priority := 0


func _init(p_buf: ByteBuf) -> void:
	id = p_buf.read_int()
	entity_id = p_buf.read_int()
	asset_path = p_buf.read_string()
	entity_group_name = p_buf.read_string()
	priority = p_buf.read_int()


static func deserialize(p_buf: ByteBuf) -> EntityConfig:
	return EntityConfig.new(p_buf)


func resolve_ref(_tables: GameConfigTables) -> void:
	pass


func _to_string() -> String:
	return "{ id:%s,EntityId:%s,AssetPath:%s,EntityGroupName:%s,Priority:%s,}" % [
		id,
		entity_id,
		asset_path,
		entity_group_name,
		priority,
	]
