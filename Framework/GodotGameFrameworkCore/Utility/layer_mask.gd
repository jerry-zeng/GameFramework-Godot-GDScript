class_name LayerMask
extends RefCounted
## 物理层名与层掩码互转。Godot 使用 1~32 层，对应位 0~31。

const LAYER_COUNT := 32

static var _initialized := false
static var _name_to_index_2d := {}
static var _index_to_name_2d := {}
static var _name_to_index_3d := {}
static var _index_to_name_3d := {}


static func name_to_layer_2d(layer_name: String) -> int:
	_ensure_initialized()
	return _name_to_index_2d.get(layer_name, 0)


static func layer_to_name_2d(layer_index: int) -> String:
	_ensure_initialized()
	return _index_to_name_2d.get(layer_index, "")


static func name_to_layer_3d(layer_name: String) -> int:
	_ensure_initialized()
	return _name_to_index_3d.get(layer_name, 0)


static func layer_to_name_3d(layer_index: int) -> String:
	_ensure_initialized()
	return _index_to_name_3d.get(layer_index, "")


## 把层序号、层名或层名数组转成 2D 碰撞掩码。
static func layer_to_mask_2d(layer: Variant) -> int:
	_ensure_initialized()

	if layer is Array:
		var mask := 0
		for item: Variant in layer:
			mask |= layer_to_mask_2d(item)
		return mask

	if layer is String:
		return _index_to_mask(_name_to_index_2d.get(layer, 0))

	return _index_to_mask(int(layer))


## 把层序号、层名或层名数组转成 3D 碰撞掩码。
static func layer_to_mask_3d(layer: Variant) -> int:
	_ensure_initialized()

	if layer is Array:
		var mask := 0
		for item: Variant in layer:
			mask |= layer_to_mask_3d(item)
		return mask

	if layer is String:
		return _index_to_mask(_name_to_index_3d.get(layer, 0))

	return _index_to_mask(int(layer))


static func _index_to_mask(layer_index: int) -> int:
	if layer_index < 1 or layer_index > LAYER_COUNT:
		return 0
	return 1 << (layer_index - 1)


static func _ensure_initialized() -> void:
	if _initialized:
		return

	for i in range(1, LAYER_COUNT + 1):
		var name_2d := str(ProjectSettings.get_setting("layer_names/2d_physics/layer_%d" % i, ""))
		if not name_2d.is_empty():
			_name_to_index_2d[name_2d] = i
			_index_to_name_2d[i] = name_2d

		var name_3d := str(ProjectSettings.get_setting("layer_names/3d_physics/layer_%d" % i, ""))
		if not name_3d.is_empty():
			_name_to_index_3d[name_3d] = i
			_index_to_name_3d[i] = name_3d

	_initialized = true
