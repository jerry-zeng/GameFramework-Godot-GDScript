class_name BulletData
extends RefCounted
## 子弹初始化数据，由发射者通过 user_data 传给子弹实体。

var direction: Vector2 = Vector2.UP
var is_player_bullet: bool = true
var speed: float = 300.0
