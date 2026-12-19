class_name CatEntity
extends ActorEntity
## 玩家操控的猫咪实体，自动朝最近的敌人发射子弹。

@export var m_HitBox: Area2D

var m_is_moving: bool = false

var _last_atk_time: float = 0.0
var _aim_shape: CircleShape2D
var _shot_pos: Node2D
var _fsm: Fsm


func on_init(p_entity_id: int, p_entity_asset_name: String, p_entity_group: EntityGroup, is_new_instance: bool, user_data: Variant) -> void:
	super.on_init(p_entity_id, p_entity_asset_name, p_entity_group, is_new_instance, user_data)

	if is_new_instance:
		_fsm = GF.fsm().create_fsm(name, self, [IdleState.new(), MoveState.new()])

		var table := ConfigSystem.get_tables().tb_character_config
		if table != null:
			for config: CharacterConfig in table.data_list:
				if config.entity_id == EntityId.CAT:
					_config = config
					break

		_shot_pos = get_node("ShotPos") as Node2D
		m_HitBox.body_entered.connect(_on_body_entered)
		_fsm.start(IdleState)

	_aim_shape = CircleShape2D.new()
	_aim_shape.radius = _config.check_range
	_check = PhysicsCheck2D.create(self, _aim_shape, LayerMask.layer_to_mask_2d("Enemy"), 16, true, false)

	team = EntityTeam.PLAYER


func on_show(user_data: Variant) -> void:
	super.on_show(user_data)
	collision_layer = LayerMask.layer_to_mask_2d("Player")


func on_update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	super.on_update(elapse_seconds, real_elapse_seconds)

	_keybord_move()

	_last_atk_time += real_elapse_seconds
	if _last_atk_time >= 1.0 / _config.atk_speed:
		_last_atk_time = 0.0
		if not _check.is_colliding():
			return
		_spawn_bullet()


## 以玩家为中心做圆形区域检测，返回最近敌人的方向，没有敌人时返回 Vector2.UP。
func _get_aim_direction() -> Vector2:
	var nodes := _check.get_colliding_nodes_sorted()
	if not nodes.is_empty():
		var nearest := nodes[0] as ActorEntity
		if nearest != null:
			return (nearest.global_position - global_position).normalized()

	return Vector2.UP


func _spawn_bullet() -> void:
	var bullet_id := _config.bullet_id
	if bullet_id != EntityId.GAN_TAN and bullet_id != EntityId.LIGHTNING_BALL:
		return

	var data := BulletData.new()
	data.direction = _get_aim_direction()
	data.is_player_bullet = true
	data.speed = 300.0

	var bullet: Variant = await EntityExtension.show_entity_async_by_id(GF.entity(), bullet_id, data)
	if bullet == null:
		return

	(bullet as Node2D).global_position = _shot_pos.global_position
	SoundExtension.play_sfx(GF.sound(), ResourcesCollectionConstant.SFX_Shoot)


func _keybord_move() -> void:
	var hor := Input.get_axis("ui_left", "ui_right")
	var ver := Input.get_axis("ui_up", "ui_down")
	velocity = Vector2(hor, ver) * _config.speed
	move_and_slide()

	m_is_moving = hor != 0.0 or ver != 0.0
	if hor != 0.0:
		anim.flip_h = hor < 0.0


func die() -> void:
	super.die()
	UIExtension.open_ui_form_by_id(GF.ui(), UIFormId.GAME_OVER)


func _on_body_entered(body: Node2D) -> void:
	var actor := body as ActorEntity
	if actor == null or actor.is_dead:
		return

	if actor.team == EntityTeam.ENEMY and not is_dead:
		hurt(actor.id, 20)
