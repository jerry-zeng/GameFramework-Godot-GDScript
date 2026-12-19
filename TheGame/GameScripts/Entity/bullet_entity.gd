class_name BulletEntity
extends Area2D
## 子弹实体基类：沿方向飞行，命中敌对阵营的角色后造成伤害并回收。

const MAX_LIFE_TIME := 8.0
const PLAYER_BULLET_DAMAGE := 20
const ENEMY_BULLET_DAMAGE := 15

var id: int = 0
var entity_asset_name: String = ""
var entity_group: EntityGroup

var _life_time: float = 0.0
var _direction: Vector2 = Vector2.UP
var _is_player_bullet: bool = true
var _speed: float = 300.0
var _has_hit: bool = false
## 防止隐藏后编号归零又被轮询或碰撞回调重复调用。
var _is_dead: bool = false


var handle: Variant:
	get:
		return self


func on_init(p_entity_id: int, p_entity_asset_name: String, p_entity_group: EntityGroup, is_new_instance: bool, _user_data: Variant) -> void:
	id = p_entity_id
	entity_asset_name = p_entity_asset_name
	name = "Entity_%d_%s" % [p_entity_id, p_entity_asset_name]
	entity_group = p_entity_group

	if is_new_instance:
		body_entered.connect(_on_body_entered)


func on_recycle() -> void:
	id = 0
	entity_asset_name = ""
	name = "Entity (Recycled)"
	visible = false


func on_show(user_data: Variant) -> void:
	visible = true

	_life_time = 0.0
	_has_hit = false
	_is_dead = false
	_direction = Vector2.UP
	_is_player_bullet = true
	_speed = 300.0

	if user_data is BulletData:
		var data := user_data as BulletData
		_direction = data.direction.normalized()
		_is_player_bullet = data.is_player_bullet
		if data.speed > 0.0:
			_speed = data.speed
		rotation = _direction.angle()


func on_hide(_is_shutdown: bool, _user_data: Variant) -> void:
	visible = false


func on_attached(_child_entity: Variant, _user_data: Variant) -> void:
	pass


func on_detached(_child_entity: Variant, _user_data: Variant) -> void:
	pass


func on_attach_to(_parent_entity: Variant, _user_data: Variant) -> void:
	pass


func on_detach_from(_parent_entity: Variant, _user_data: Variant) -> void:
	pass


func on_update(elapse_seconds: float, _real_elapse_seconds: float) -> void:
	if _is_dead:
		return

	_life_time += elapse_seconds
	position += _direction * _speed * elapse_seconds

	if _life_time > MAX_LIFE_TIME:
		_is_dead = true
		GF.entity().hide_entity(self)


func _on_body_entered(body: Node2D) -> void:
	if _has_hit or _is_dead or body == null:
		return

	var actor := body as ActorEntity
	if actor == null or actor.is_dead:
		return

	# 玩家子弹 → 敌人；敌人子弹 → 玩家
	var damage := 0
	if _is_player_bullet and actor.team == ActorEntity.EntityTeam.ENEMY:
		damage = PLAYER_BULLET_DAMAGE
	elif not _is_player_bullet and actor.team == ActorEntity.EntityTeam.PLAYER:
		damage = ENEMY_BULLET_DAMAGE

	if damage == 0:
		return

	_has_hit = true
	_is_dead = true
	actor.hurt(id, damage)
	GF.entity().hide_entity(self)
