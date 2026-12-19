class_name LubanStringUtil
extends RefCounted
## Luban 字符串辅助器。


## 按脚本变量名拼接对象内容，C# 版本依赖反射，这里改用属性列表。
static func to_str(o: Variant) -> String:
	if o == null:
		return "null"
	if not (o is Object):
		return str(o)

	var result := ""
	for p in o.get_property_list():
		var usage: int = p["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var property_name: String = p["name"]
		result += "%s = %s," % [property_name, o.get(property_name)]
	return result


static func array_to_string(arr: Array) -> String:
	return collection_to_string(arr)


static func collection_to_string(arr: Array) -> String:
	var parts := PackedStringArray()
	for v in arr:
		parts.append(str(v))
	return "[" + ",".join(parts) + "]"


static func dictionary_to_string(dic: Dictionary) -> String:
	var result := "{"
	for key in dic:
		result += "%s:%s," % [str(key), str(dic[key])]
	return result + "}"
