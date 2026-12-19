class_name LevelConfig
extends RefCounted
## Luban 生成的关卡配置。

var id := 0
var level := ""
var map := ""
var waves: Array[MonsterSpawnWaves] = []
var pos := Vector3.ZERO


func _init(p_buf: ByteBuf) -> void:
	id = p_buf.read_int()
	level = p_buf.read_string()
	map = p_buf.read_string()
	var n := p_buf.read_size()
	waves.resize(n)
	for i in n:
		waves[i] = MonsterSpawnWaves.deserialize(p_buf)
	pos = ExternalTypeUtil.new_vector3(ConfigVector3.deserialize(p_buf))


static func deserialize(p_buf: ByteBuf) -> LevelConfig:
	return LevelConfig.new(p_buf)


func resolve_ref(tables: GameConfigTables) -> void:
	for wave in waves:
		wave.resolve_ref(tables)


func _to_string() -> String:
	return "{ id:%s,Level:%s,Map:%s,Waves:%s,pos:%s,}" % [
		id,
		level,
		map,
		LubanStringUtil.collection_to_string(waves),
		pos,
	]
