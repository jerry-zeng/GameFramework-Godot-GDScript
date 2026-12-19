class_name ArchiveSetting
extends Resource
## 存档配置。

## 存档目录，位于 user:// 下。
@export var folder: String = "GameData"

@export var enable_aes_encryption: bool = false

@export var key: String = "GodotGameFramework"

@export var salt: String = "Rkb4jvUy/ye7Cd7k89QQgQ=="
