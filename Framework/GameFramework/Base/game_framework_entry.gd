class_name GameFrameworkEntry
extends RefCounted
## 游戏框架入口。

static var _modules: Array[GameFrameworkModule] = []


## 查找已注册的模块，不存在时返回 null，不会创建模块。
static func find_module(module_class: GDScript) -> GameFrameworkModule:
	for module in _modules:
		if module.get_script() == module_class:
			return module
	return null


## 获取游戏框架模块，不存在时自动创建。
static func get_module(module_class: GDScript) -> GameFrameworkModule:
	var module := find_module(module_class)
	if module != null:
		return module
	return _create_module(module_class)


static func _create_module(module_class: GDScript) -> GameFrameworkModule:
	var module: GameFrameworkModule = module_class.new()
	var index := _modules.size()
	for i in _modules.size():
		if module.priority > _modules[i].priority:
			index = i
			break
	_modules.insert(index, module)
	return module


## 所有游戏框架模块轮询。
static func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	# 按下标遍历而非直接迭代：模块可在轮询期间注册新模块，新模块应在当帧生效。
	var i := 0
	while i < _modules.size():
		_modules[i].update(elapse_seconds, real_elapse_seconds)
		i += 1


## 关闭并清理所有游戏框架模块。
static func shutdown() -> void:
	for i in range(_modules.size() - 1, -1, -1):
		_modules[i].shutdown()
	_modules.clear()


static func clear() -> void:
	_modules.clear()
