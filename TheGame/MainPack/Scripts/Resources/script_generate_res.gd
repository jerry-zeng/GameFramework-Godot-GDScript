class_name ScriptGenerateRes
extends Resource
## 脚本生成配置，供编辑器插件生成界面与实体脚本时读取。

@export var name_space: String = "GameLogic"
@export var node_prefix: String = "m_"

@export_dir var ui_out_put_path_ge: String = "res://TheGame/GameScripts/GameProto/UIGe/"
@export_dir var ui_out_put_path_logic: String = "res://TheGame/GameScripts/UI/"
@export_dir var entity_out_put_path_ge: String = "res://TheGame/GameScripts/GameProto/EntityGe/"
@export_dir var entity_out_put_path_logic: String = "res://TheGame/GameScripts/Entity/"
