class_name UIFormConfig
extends RefCounted
## Luban 生成的界面配置。

var id := 0
var ui_form_id := 0
var asset_path := ""
var pause_covered_ui_form := false
var ui_group_name := ""


func _init(p_buf: ByteBuf) -> void:
	id = p_buf.read_int()
	ui_form_id = p_buf.read_int()
	asset_path = p_buf.read_string()
	pause_covered_ui_form = p_buf.read_bool()
	ui_group_name = p_buf.read_string()


static func deserialize(p_buf: ByteBuf) -> UIFormConfig:
	return UIFormConfig.new(p_buf)


func resolve_ref(_tables: GameConfigTables) -> void:
	pass


func _to_string() -> String:
	return "{ id:%s,UIFormId:%s,AssetPath:%s,pauseCoveredUIForm:%s,UIGroupName:%s,}" % [
		id,
		ui_form_id,
		asset_path,
		pause_covered_ui_form,
		ui_group_name,
	]
