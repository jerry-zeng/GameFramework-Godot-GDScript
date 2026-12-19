class_name ConfigVector2
extends RefCounted
## Luban 生成的 vector2。

var x := 0.0
var y := 0.0


func _init(p_buf: ByteBuf = null) -> void:
	if p_buf != null:
		x = p_buf.read_float()
		y = p_buf.read_float()


static func deserialize(p_buf: ByteBuf) -> ConfigVector2:
	return ConfigVector2.new(p_buf)


func resolve_ref(_tables: GameConfigTables) -> void:
	pass


func _to_string() -> String:
	return "{ x:%s,y:%s,}" % [x, y]
