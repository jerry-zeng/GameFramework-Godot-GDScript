class_name PackVersionList
extends RefCounted
## 版本清单，描述一次热更包含的所有子包。

## 子包类型。Config 最先加载，Resource 和 Script 按顺序加载。
enum PackType {
	## 资源包（场景、贴图、音频、字体等）。
	RESOURCE = 0,
	## 配置包（Luban 二进制、本地化文本）。
	CONFIG = 1,
	## 脚本包（GDScript 等解释型脚本）。
	SCRIPT = 2,
}

var version: String = ""
var packs: Array[Pack] = []
var min_app_version: String = ""
var force_update: bool = false


func _init(p_version: String = "", p_packs: Array[Pack] = []) -> void:
	version = p_version
	packs = p_packs


## 包含任何有效的包数据时返回 true。
func is_valid() -> bool:
	return not version.is_empty() and not packs.is_empty()


## 深度校验清单完整性，通过时返回空字符串，否则返回具体原因。
func validate() -> String:
	if version.is_empty():
		return "Version 为空"

	if packs.is_empty():
		return "Packs 为空"

	var names := {}
	for i in packs.size():
		var pack := packs[i]
		if not pack.is_valid():
			return "Packs[%d] 无效: Name=%s, Size=%d, Hash=%s" % [i, pack.name, pack.size, pack.hash]

		if names.has(pack.name):
			return "Packs 中存在重复包名: %s" % pack.name

		names[pack.name] = true

	return ""


func to_dict() -> Dictionary:
	var pack_list: Array = []
	for pack in packs:
		pack_list.append(pack.to_dict())

	return {
		"Version": version,
		"Packs": pack_list,
		"MinAppVersion": min_app_version,
		"ForceUpdate": force_update,
	}


static func from_dict(data: Dictionary) -> PackVersionList:
	var list := PackVersionList.new(str(data.get("Version", "")))
	list.min_app_version = str(data.get("MinAppVersion", ""))
	list.force_update = bool(data.get("ForceUpdate", false))

	var raw_packs: Variant = data.get("Packs", [])
	if raw_packs is Array:
		for raw_pack: Variant in raw_packs:
			if raw_pack is Dictionary:
				list.packs.append(Pack.from_dict(raw_pack))

	return list


## 解析 JSON 文本，失败时返回 null。
static func from_json(text: String) -> PackVersionList:
	var json := JSON.new()
	if json.parse(text) != OK:
		return null

	if not (json.data is Dictionary):
		return null

	return from_dict(json.data)


static func parse_pack_type(value: Variant) -> int:
	if value is String:
		return PackType.get(value.to_upper()) if PackType.has(value.to_upper()) else PackType.RESOURCE
	return int(value)
