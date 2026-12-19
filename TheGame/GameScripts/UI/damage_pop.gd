class_name DamagePop
extends Label
## 伤害飘字，由对象池管理。

var _tween: Tween


func on_get() -> void:
	pass


func on_release() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


## 显示飘字。方法名避开 Label 原生的 set_text。
func set_pop_text(pos: Vector2, damage: int, color: Color = Color(0, 0, 0, 0)) -> void:
	global_position = pos
	text = str(damage)
	if color != Color(0, 0, 0, 0):
		modulate = color

	if _tween != null:
		return

	_tween = GTween.do_scale(self, Vector2(0.5, 0.5), 0.5)
	_tween.finished.connect(func() -> void:
		scale = Vector2.ONE
		modulate = Color.WHITE
		NodePool.release_node(self))
