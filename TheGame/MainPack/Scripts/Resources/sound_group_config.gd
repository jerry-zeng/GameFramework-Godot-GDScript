class_name SoundGroupConfig
extends Resource
## 声音组配置条目。
## 核心层的 SoundGroup 已占用同名类，因此改名。

@export var name := ""
## 声音组代理数量。
@export var agent_counts := 1
@export var avoid_being_replaced_by_same_priority := false
