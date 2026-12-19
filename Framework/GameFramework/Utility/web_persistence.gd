class_name WebPersistence
extends RefCounted
## Web 平台持久化同步。
##
## 浏览器里写入的文件需要显式同步到 IndexedDB，否则页面关闭时可能丢失。
## 源项目依赖的 GF_SyncFs 胶水代码在工程内并不存在，这里做成可选钩子：
## 页面提供了 GF_SyncFs 实现时才调用，否则静默跳过。

static var _sync_available := false
static var _checked := false


## 把指定路径同步到持久化存储，非 Web 平台或页面未提供实现时不做任何事。
static func sync(path: String) -> void:
	if not OS.has_feature("web"):
		return

	if not _checked:
		_checked = true
		_sync_available = bool(JavaScriptBridge.eval("typeof GF_SyncFs === 'function'"))

	if not _sync_available:
		return

	var global_path := ProjectSettings.globalize_path(path)
	global_path = global_path.replace("\\", "\\\\").replace("'", "\\'")
	JavaScriptBridge.eval("GF_SyncFs('%s')" % global_path)
