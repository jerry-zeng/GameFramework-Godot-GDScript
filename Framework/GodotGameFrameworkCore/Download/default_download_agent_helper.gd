class_name DefaultDownloadAgentHelper
extends DownloadAgentHelperBase
## 基于 Godot HTTPClient 的下载代理辅助器。
## 流式下载，内存只占一个缓冲区，支持 HTTP Range 断点续传，不使用线程。

const READ_CHUNK_SIZE := 65536
const MAX_CHUNKS_PER_FRAME := 16

var _client: HTTPClient
var _busy := false
var _cancelled := false
var _connected := false
var _requested := false
var _response_checked := false
var _uri := ""
var _path := ""
var _from_position := -1
var _to_position := -1
var _total_downloaded := 0


func download(download_uri: String, _user_data: Variant, from_position: int = -1, to_position: int = -1) -> void:
	if _busy:
		_fire_error(true, "Download agent helper is busy.")
		return

	var parsed := _parse_uri(download_uri)
	if parsed.is_empty():
		_fire_error(true, "Download uri '%s' is invalid." % download_uri)
		return

	_busy = true
	_cancelled = false
	_connected = false
	_requested = false
	_response_checked = false
	_uri = download_uri
	_path = parsed["path"]
	_from_position = from_position
	_to_position = to_position
	_total_downloaded = 0

	_client = HTTPClient.new()
	_client.set_read_chunk_size(READ_CHUNK_SIZE)
	var tls_options: TLSOptions = TLSOptions.client() if parsed["tls"] else null
	var error := _client.connect_to_host(parsed["host"], parsed["port"], tls_options)
	if error != OK:
		_fire_error(false, "Connect to host failed: %s" % error_string(error))


func reset() -> void:
	_busy = false
	_cancelled = true
	_close_client()


func _exit_tree() -> void:
	reset()


func _process(_delta: float) -> void:
	if not _busy:
		return

	_client.poll()

	# 响应头一到就校验，空响应体（如 416）不会进入 STATUS_BODY，只能在这里拦。
	if not _response_checked and _client.get_response_code() > 0 and not _check_response():
		return

	match _client.get_status():
		HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING:
			return

		HTTPClient.STATUS_CONNECTED:
			_connected = true
			if not _requested:
				_send_request()

		HTTPClient.STATUS_BODY:
			_read_body()

		HTTPClient.STATUS_DISCONNECTED:
			# 连接建立前出现的断开由下载代理的超时机制兜底，这里不提前判失败。
			if _connected:
				if _response_checked:
					_complete()
				else:
					_fire_error(false, "Connection closed before response: %s" % _uri)

		_:
			_fire_error(false, "HTTP client error: %s" % _uri)


func _send_request() -> void:
	var headers := PackedStringArray()
	if _from_position >= 0:
		headers.append("Range: bytes=%d-%s" % [_from_position, str(_to_position) if _to_position >= 0 else ""])
	headers.append("Connection: close")

	var error := _client.request(HTTPClient.METHOD_GET, _path, headers)
	if error != OK:
		_fire_error(false, "Send request failed: %s" % error_string(error))
		return

	_requested = true


func _check_response() -> bool:
	_response_checked = true

	var response_code := _client.get_response_code()
	if response_code < 200 or response_code >= 300:
		# 416：本地 .download 已越界，删除后从头下载；其余错误保留断点文件以便续传重试。
		_fire_error(response_code == 416, "HTTP %d: %s" % [response_code, _uri])
		return false

	# 续传请求必须返回 206。服务器不支持 Range 时会返回 200 全量内容，继续追加写会损坏文件。
	if _from_position >= 0 and response_code != 206:
		_fire_error(true, "Server does not support Range request, will restart: %s" % _uri)
		return false

	return true


func _read_body() -> void:
	# 长度未知（分块响应）时由连接断开后的 STATUS_DISCONNECTED 分支收尾。
	var body_length := _client.get_response_body_length()

	for _i in MAX_CHUNKS_PER_FRAME:
		if body_length >= 0 and _total_downloaded >= body_length:
			break

		var chunk := _client.read_response_body_chunk()
		if chunk.is_empty():
			return

		download_agent_helper_update_bytes.emit(chunk, 0, chunk.size())
		if _cancelled:
			return

		download_agent_helper_update_length.emit(chunk.size())
		if _cancelled:
			return

		_total_downloaded += chunk.size()

	if body_length >= 0 and _total_downloaded >= body_length:
		_complete()


func _complete() -> void:
	var total_downloaded := _total_downloaded
	_busy = false
	_close_client()
	download_agent_helper_complete.emit(total_downloaded)


func _fire_error(delete_downloading: bool, error_message: String) -> void:
	_busy = false
	_close_client()
	download_agent_helper_error.emit(delete_downloading, error_message)


func _close_client() -> void:
	if _client != null:
		_client.close()
		_client = null


## 解析 http/https 地址，失败时返回空字典。
static func _parse_uri(uri: String) -> Dictionary:
	var tls := false
	var port := 80
	var rest := uri

	if rest.begins_with("https://"):
		tls = true
		port = 443
		rest = rest.substr(8)
	elif rest.begins_with("http://"):
		rest = rest.substr(7)
	else:
		return {}

	var slash := rest.find("/")
	var authority := rest if slash < 0 else rest.substr(0, slash)
	var path := "/" if slash < 0 else rest.substr(slash)
	if authority.is_empty():
		return {}

	var colon := authority.rfind(":")
	if colon >= 0:
		return {"host": authority.substr(0, colon), "port": int(authority.substr(colon + 1)), "tls": tls, "path": path}

	return {"host": authority, "port": port, "tls": tls, "path": path}
