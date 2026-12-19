class_name GFScript
extends RefCounted
## 脚本工具。


## 获取脚本的类名，优先使用全局类名，未注册时回退到文件名。
static func get_class_name(script: Variant) -> String:
	if script == null:
		return ""

	var gdscript := script as GDScript
	if gdscript == null:
		return str(script)

	var global_name := str(gdscript.get_global_name())
	if not global_name.is_empty():
		return global_name

	return gdscript.resource_path.get_file()
