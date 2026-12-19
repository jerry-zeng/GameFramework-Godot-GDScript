class_name OperationsWindow
extends ScrollableDebuggerWindowBase
## 运行时操作调试器窗口。


func on_draw_scrollable_window() -> void:
	draw.title("Operations")
	draw.button("Release All Unused Object Pools", _release_all_unused_object_pools)
	draw.new_line()
	draw.space()

	draw.title("Shutdown")
	draw.label("None: 仅关闭游戏框架；Restart: 重启主场景；Quit: 退出游戏。")
	draw.button("Shutdown (None)", func() -> void: GameEntry.shutdown(GameEntry.ShutdownType.NONE))
	draw.button("Shutdown (Restart)", func() -> void: GameEntry.shutdown(GameEntry.ShutdownType.RESTART))
	draw.button("Shutdown (Quit)", func() -> void: GameEntry.shutdown(GameEntry.ShutdownType.QUIT))
	draw.new_line()


static func _release_all_unused_object_pools() -> void:
	var object_pool_component := GF.object_pool()
	if object_pool_component == null:
		return

	for object_pool in object_pool_component.get_all_object_pools():
		object_pool.release_all_unused()
