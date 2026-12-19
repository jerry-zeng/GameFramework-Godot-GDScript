class_name ArchiveCatalogue
extends RefCounted
## 存档目录条目。

var unit_id: int = 0


## 序列化为字典，键与 C# 版 Newtonsoft 的输出保持一致。
func to_dict() -> Dictionary:
	return {"UnitId": unit_id}


func from_dict(data: Dictionary) -> void:
	unit_id = int(data.get("UnitId", 0))
