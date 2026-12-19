class_name ObjectPoolInformationWindow
extends ScrollableDebuggerWindowBase
## 对象池信息调试器窗口。


func on_draw_scrollable_window() -> void:
	draw.title("Object Pool Information")

	var object_pool_component := GF.object_pool()
	if object_pool_component == null:
		draw.label("Object pool component is invalid.")
		return

	var object_pools := object_pool_component.get_all_object_pools(true)
	draw.begin_table()
	draw.draw_item("Object Pool Count", str(object_pools.size()))
	draw.end_table()

	for object_pool in object_pools:
		draw.space()
		draw.title(object_pool.full_name if not object_pool.full_name.is_empty() else "<Unnamed>")
		draw.begin_table()
		draw.draw_item("Name", object_pool.name if not object_pool.name.is_empty() else "<Unnamed>")
		draw.draw_item("Type", GFScript.get_class_name(object_pool.object_class))
		draw.draw_item("Count / Capacity", "%d / %s" % [
			object_pool.count,
			"∞" if object_pool.capacity == ObjectPool.DEFAULT_CAPACITY else str(object_pool.capacity)
		])
		draw.draw_item("Can Release Count", str(object_pool.can_release_count))
		draw.draw_item("Allow Multi Spawn", str(object_pool.allow_multi_spawn))
		draw.draw_item("Auto Release Interval", "Never" if is_inf(object_pool.auto_release_interval) else "%.2f s" % object_pool.auto_release_interval)
		draw.draw_item("Expire Time", "Never" if is_inf(object_pool.expire_time) else "%.2f s" % object_pool.expire_time)
		draw.draw_item("Priority", str(object_pool.priority))
		draw.end_table()

		var captured_pool := object_pool
		draw.button("Release", func() -> void: captured_pool.release())
		draw.button("Release All Unused", func() -> void: captured_pool.release_all_unused())
		draw.new_line()
