class_name EntityGroupConfig
extends Resource
## 实体组配置条目。
## 核心层的 EntityGroup 已占用同名类，因此改名。

@export var name := ""
@export var release_interval := 60.0
@export var capacity := 16
@export var expire_time := 60.0
@export var priority := 0
