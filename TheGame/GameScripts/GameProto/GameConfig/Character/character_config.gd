class_name CharacterConfig
extends RefCounted
## Luban 生成的角色配置。

var id := 0
var entity_id := 0
var hp := 0
var speed := 0
var atk_speed := 0.0
var check_range := 0
var bullet_id := 0


func _init(p_buf: ByteBuf) -> void:
	id = p_buf.read_int()
	entity_id = p_buf.read_int()
	hp = p_buf.read_int()
	speed = p_buf.read_int()
	atk_speed = p_buf.read_float()
	check_range = p_buf.read_int()
	bullet_id = p_buf.read_int()


static func deserialize(p_buf: ByteBuf) -> CharacterConfig:
	return CharacterConfig.new(p_buf)


func resolve_ref(_tables: GameConfigTables) -> void:
	pass


func _to_string() -> String:
	return "{ id:%s,EntityId:%s,Hp:%s,Speed:%s,AtkSpeed:%s,CheckRange:%s,BulletId:%s,}" % [
		id,
		entity_id,
		hp,
		speed,
		atk_speed,
		check_range,
		bullet_id,
	]
