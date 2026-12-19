class_name MonsterSpawnWaves
extends RefCounted
## Luban 生成的怪物波次。

var id := 0
var num := 0


func _init(p_buf: ByteBuf) -> void:
	id = p_buf.read_int()
	num = p_buf.read_int()


static func deserialize(p_buf: ByteBuf) -> MonsterSpawnWaves:
	return MonsterSpawnWaves.new(p_buf)


func resolve_ref(_tables: GameConfigTables) -> void:
	pass


func _to_string() -> String:
	return "{ Id:%s,Num:%s,}" % [id, num]
