class_name DropItem
extends Node2D
## 掉落物，由对象池管理，飞行到目标位置后触发回调并归还。

var _tween: Tween


func on_get() -> void:
	pass


func on_release() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


func move_to(target_position: Vector2, finish: Callable = Callable()) -> void:
	if _tween != null:
		return

	_tween = GTween.do_move(self, target_position, 0.5)
	_tween.finished.connect(func() -> void:
		if finish.is_valid():
			finish.call()
		NodePool.release_node(self))
