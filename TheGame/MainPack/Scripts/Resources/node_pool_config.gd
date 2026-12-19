class_name NodePoolConfig
extends Resource
## NodePool 配置资源，运行时由 NodePool 读取。

## 所有池化场景条目。
@export var entries: Array[PoolEntry] = []

## 全局默认池容量（单条目未配置时使用）。
@export_range(1, 5000, 1) var default_capacity: int = 300

## 全局默认对象过期时间（秒）。
@export_range(0, 3600, 1) var default_expire_time: float = 60.0

## 全局默认自动释放检查间隔（秒）。
@export_range(0, 3600, 1) var default_auto_release_interval: float = 30.0
