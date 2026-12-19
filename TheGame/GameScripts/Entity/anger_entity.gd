class_name AngerEntity
extends ActorEntity
## 愤怒敌人实体，追踪玩家并在攻击范围内近战攻击。

@export var m_HSlider: HSlider
@export var m_AttackDamage: int = 15

var _attack_timer: float = 0.0
var _target_player: ActorEntity


func on_init(p_entity_id: int, p_entity_asset_name: String, p_entity_group: EntityGroup, is_new_instance: bool, user_data: Variant) -> void:
	super.on_init(p_entity_id, p_entity_asset_name, p_entity_group, is_new_instance, user_data)

	if is_new_instance:
		var table := ConfigSystem.get_tables().tb_character_config
		if table != null:
			for config: CharacterConfig in table.data_list:
				if config.entity_id == EntityId.ANGER:
					_config = config
					break

	team = EntityTeam.ENEMY

	m_HSlider.max_value = actor_data.max_hp
	m_HSlider.value = actor_data.hp


func on_show(user_data: Variant) -> void:
	super.on_show(user_data)

	_attack_timer = 0.0
	m_HSlider.value = actor_data.hp
	anim.play("Idle")
	collision_layer = LayerMask.layer_to_mask_2d("Enemy")


func set_target(target: ActorEntity) -> void:
	_target_player = target


func on_update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	super.on_update(elapse_seconds, real_elapse_seconds)

	if _target_player == null or not is_instance_valid(_target_player) or _target_player.is_dead:
		return

	var direction := _target_player.global_position - global_position
	if global_position.distance_to(_target_player.global_position) <= _config.check_range:
		# 在攻击范围内 — 面向玩家并计时（攻击逻辑暂未接入）
		_face_direction(direction)
		_attack_timer += elapse_seconds
		if _attack_timer >= _config.atk_speed:
			_attack_timer = 0.0
		return

	# 在攻击范围外 — 向玩家靠近
	var normalized := direction.normalized()
	velocity = normalized * _config.speed
	_face_direction(normalized)
	move_and_slide()


func hurt(p_entity_id: int, damage: int) -> void:
	super.hurt(p_entity_id, damage)
	m_HSlider.value = actor_data.hp


func die() -> void:
	super.die()

	var drop := NodePool.acquire(ResourcesCollectionConstant.Entitys_Drop) as DropItem
	if drop != null:
		drop.global_position = global_position
		if _target_player != null and is_instance_valid(_target_player):
			drop.move_to(_target_player.global_position, _target_player.heal.bind(10))

	var data := GF.archive().current_data as GameData
	if data != null:
		data.score += 100

	GF.event().fire(self, ScoreChangedEventArgs.create(100))
	GF.archive().overwrite()


func _face_direction(direction: Vector2) -> void:
	if absf(direction.x) > 0.01 and anim != null:
		anim.flip_h = direction.x < 0
