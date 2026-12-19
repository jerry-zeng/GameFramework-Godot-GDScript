class_name Pack
extends RefCounted
## 单个子包的描述信息。

var name: String = ""
var size: int = 0
var hash: String = ""
var url: String = ""
var type: int = PackVersionList.PackType.RESOURCE


func _init(p_name: String = "", p_size: int = 0, p_hash: String = "", p_url: String = "", p_type: int = PackVersionList.PackType.RESOURCE) -> void:
	name = p_name
	size = p_size
	hash = p_hash
	url = p_url
	type = p_type


## 名称、大小、SHA256 均合法时返回 true。
func is_valid() -> bool:
	return not name.is_empty() and size > 0 and not hash.is_empty() and hash.length() == 64


func to_dict() -> Dictionary:
	return {"Name": name, "Size": size, "Hash": hash, "Url": url, "Type": type}


static func from_dict(data: Dictionary) -> Pack:
	return Pack.new(
		str(data.get("Name", "")),
		int(data.get("Size", 0)),
		str(data.get("Hash", "")),
		str(data.get("Url", "")),
		PackVersionList.parse_pack_type(data.get("Type", PackVersionList.PackType.RESOURCE)))
