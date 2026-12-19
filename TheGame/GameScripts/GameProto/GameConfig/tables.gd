class_name GameConfigTables
extends RefCounted
## Luban 生成的全部配置表。

var tb_ui_form_config: TbUIFormConfig
var tb_character_config: TbCharacterConfig
var tb_entity_config: TbEntityConfig
var tb_level_config: TbLevelConfig


func _init(loader: Callable) -> void:
	tb_ui_form_config = TbUIFormConfig.new(loader.call("ui_tbuiformconfig"))
	tb_character_config = TbCharacterConfig.new(loader.call("character_tbcharacterconfig"))
	tb_entity_config = TbEntityConfig.new(loader.call("entity_tbentityconfig"))
	tb_level_config = TbLevelConfig.new(loader.call("level_tblevelconfig"))
	_resolve_ref()


func _resolve_ref() -> void:
	tb_ui_form_config.resolve_ref(self)
	tb_character_config.resolve_ref(self)
	tb_entity_config.resolve_ref(self)
	tb_level_config.resolve_ref(self)
