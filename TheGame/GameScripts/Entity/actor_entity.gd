class_name ActorEntity
extends CharacterBody2D
## 角色实体基类，提供生命值、队伍与受伤/治疗逻辑。

enum EntityTeam {
	PLAYER,
	ENEMY,
}

signal hp_changed(hp: int)

var id: int = 0
var entity_asset_name: String = ""
var entity_group: EntityGroup
var anim: AnimatedSprite2D
var actor_data: ActorData
var team: int = EntityTeam.PLAYER

var _config: CharacterConfig
var _check: PhysicsCheck2D


var handle: Variant:
	get:
		return self


var is_dead: bool:
	get:
		return actor_data != null and actor_data.hp <= 0


func on_init(p_entity_id: int, p_entity_asset_name: String, p_entity_group: EntityGroup, is_new_instance: bool, _user_data: Variant) -> void:
	id = p_entity_id
	entity_asset_name = p_entity_asset_name
	name = "Entity_%d_%s" % [p_entity_id, p_entity_asset_name]
	entity_group = p_entity_group

	if is_new_instance:
		anim = NodeExtension.get_child_of_type(self, "AnimatedSprite2D") as AnimatedSprite2D
		actor_data = ActorData.new()

	actor_data.max_hp = 100
	actor_data.hp = actor_data.max_hp


func on_recycle() -> void:
	id = 0
	entity_asset_name = ""
	name = "Entity (Recycled)"
	visible = false
	position = Vector2.ZERO
	rotation = 0.0
	velocity = Vector2.ZERO


func on_show(_user_data: Variant) -> void:
	visible = true


func on_hide(_is_shutdown: bool, _user_data: Variant) -> void:
	visible = false
	collision_layer = LayerMask.layer_to_mask_2d("Ignore")


func on_update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	if OS.has_feature("editor"):
		queue_redraw()


func on_attached(_child_entity: Variant, _user_data: Variant) -> void:
	pass


func on_detached(_child_entity: Variant, _user_data: Variant) -> void:
	pass


func on_attach_to(_parent_entity: Variant, _user_data: Variant) -> void:
	pass


func on_detach_from(_parent_entity: Variant, _user_data: Variant) -> void:
	pass


func hurt(p_entity_id: int, damage: int) -> void:
	actor_data.hp = maxi(0, actor_data.hp - damage)
	hp_changed.emit(actor_data.hp)

	SoundExtension.play_sfx(GF.sound(), ResourcesCollectionConstant.SFX_Dead)

	var damage_pop := NodePool.acquire(ResourcesCollectionConstant.UIs_DamagePop, self) as DamagePop
	if damage_pop != null:
		damage_pop.set_pop_text(global_position, damage, Color.RED)

	Log.debug("%s 受到 %d 点伤害，剩余 HP: %d" % [name, damage, actor_data.hp])

	if actor_data.hp <= 0:
		die()


func heal(heal_value: int) -> void:
	actor_data.hp = mini(actor_data.hp + heal_value, actor_data.max_hp)
	hp_changed.emit(actor_data.hp)


## 死亡，子类可重写后先调用 super.die()。
func die() -> void:
	EntityExtension.hide_entity_safe(GF.entity(), self)


func _draw() -> void:
	if _config != null:
		draw_circle(Vector2.ZERO, _config.check_range, Color.RED, false, 2.0)

	if _check != null:
		_check.draw_debug_lines(Color.GREEN)


func _exit_tree() -> void:
	_check = null
