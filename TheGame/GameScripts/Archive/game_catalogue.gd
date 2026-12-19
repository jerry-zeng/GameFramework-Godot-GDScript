class_name GameCatalogue
extends ArchiveCatalogue
## 游戏存档目录条目。

var name: String = ""


func to_dict() -> Dictionary:
	var data := super.to_dict()
	data["Name"] = name
	return data


func from_dict(data: Dictionary) -> void:
	super.from_dict(data)
	name = str(data.get("Name", ""))
