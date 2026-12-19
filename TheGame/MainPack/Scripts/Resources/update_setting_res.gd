class_name UpdateSettingRes
extends Resource
## 更新配置。

## 远程更新服务器地址。
@export var remote_url: String = "http://127.0.0.1:8080"

## 热更补丁存储目录，留空表示自动选择。
## 自动选择策略：游戏安装目录可写则放游戏目录，不可写则放 user://。
@export var hot_update_path: String = ""
