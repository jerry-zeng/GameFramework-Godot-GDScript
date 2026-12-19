class_name TbCharacterConfig
extends RefCounted
## Luban 生成的角色配置表。

var _data_map := {}
var _data_list: Array[CharacterConfig] = []


func _init(p_buf: ByteBuf) -> void:
	var n := p_buf.read_size()
	for i in n:
		var v := CharacterConfig.deserialize(p_buf)
		_data_list.append(v)
		_data_map[v.id] = v


var data_map: Dictionary:
	get:
		return _data_map


var data_list: Array[CharacterConfig]:
	get:
		return _data_list


func get_or_default(key: int) -> CharacterConfig:
	return _data_map.get(key, null)


func get_config(key: int) -> CharacterConfig:
	return _data_map[key]


func resolve_ref(tables: GameConfigTables) -> void:
	for v in _data_list:
		v.resolve_ref(tables)
