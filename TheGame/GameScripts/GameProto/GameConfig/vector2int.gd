class_name ConfigVector2Int
extends RefCounted
## Luban 生成的 vector2int。

var x := 0
var y := 0


func _init(p_buf: ByteBuf = null) -> void:
	if p_buf != null:
		x = p_buf.read_int()
		y = p_buf.read_int()


static func deserialize(p_buf: ByteBuf) -> ConfigVector2Int:
	return ConfigVector2Int.new(p_buf)


func resolve_ref(_tables: GameConfigTables) -> void:
	pass


func _to_string() -> String:
	return "{ x:%s,y:%s,}" % [x, y]
