class_name ConfigVector4
extends RefCounted
## Luban 生成的 vector4。

var x := 0.0
var y := 0.0
var z := 0.0
var w := 0.0


func _init(p_buf: ByteBuf = null) -> void:
	if p_buf != null:
		x = p_buf.read_float()
		y = p_buf.read_float()
		z = p_buf.read_float()
		w = p_buf.read_float()


static func deserialize(p_buf: ByteBuf) -> ConfigVector4:
	return ConfigVector4.new(p_buf)


func resolve_ref(_tables: GameConfigTables) -> void:
	pass


func _to_string() -> String:
	return "{ x:%s,y:%s,z:%s,w:%s,}" % [x, y, z, w]
