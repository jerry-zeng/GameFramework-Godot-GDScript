class_name PoolEntry
extends Resource
## 单个池化场景条目。

## 池化的场景模板路径。
@export var scene: String = ""

## 池容量（0 = 使用全局默认值）。
@export_range(0, 1000, 1) var capacity: int = 0

## 对象过期时间（秒，0 = 使用全局默认值）。
@export_range(0, 3600, 1) var expire_time: float = 0.0

## 自动释放检查间隔（秒，0 = 使用全局默认值）。
@export_range(0, 3600, 1) var auto_release_interval: float = 0.0
