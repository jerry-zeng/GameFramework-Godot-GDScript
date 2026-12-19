class_name SliceTestObject
extends ObjectBase
## 切片验证用的池化对象。


static func create(object_name: String, target: Variant) -> SliceTestObject:
	var obj := SliceTestObject.new()
	obj.initialize(target, object_name)
	return obj


var spawn_count := 0
var unspawn_count := 0
var release_count := 0
var released_on_shutdown := false
var can_release := true


func get_custom_can_release_flag() -> bool:
	return can_release


func on_spawn() -> void:
	spawn_count += 1


func on_unspawn() -> void:
	unspawn_count += 1


func release(is_shutdown: bool) -> void:
	release_count += 1
	released_on_shutdown = is_shutdown
