class_name ConfigSystem
extends RefCounted
## 配置系统，按需加载 Luban 生成的配置表。

static var _tables: GameConfigTables
static var _loaded := false


static func get_tables() -> GameConfigTables:
	if not _loaded:
		load_tables()
	return _tables


static func load_tables() -> void:
	_tables = GameConfigTables.new(func(file_name: String) -> ByteBuf: return _load_byte_buf(file_name))
	_loaded = true


static func _load_byte_buf(file_name: String) -> ByteBuf:
	var path := GameFolderConstant.GAME_CONFIGS % file_name
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Failed to load config file: %s" % path)
		return ByteBuf.new()
	var bytes := file.get_buffer(file.get_length())
	if bytes.is_empty():
		push_error("Failed to load config file: %s" % path)
	return ByteBuf.new(bytes)
