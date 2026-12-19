class_name TcpNetworkChannel
extends NetworkChannelBase
## TCP 网络频道。
##
## C# 版有 Tcp 与 TcpWithSyncReceive 两种通道（异步回调接收与 update 中同步接收），
## 轮询模型下两者等价，因此合并为同一个实现，由构造参数区分服务类型。

var _connect_user_data: Variant
var _is_connecting: bool = false
var _send_position: int = 0


func _init(p_name: String, p_network_channel_helper: NetworkChannelHelperBase, p_service_type: int = ServiceType.Value.TCP) -> void:
	super._init(p_name, p_network_channel_helper)
	_service_type = p_service_type


func connect_to_host(ip_address: String, port: int, user_data: Variant = null) -> bool:
	if not super.connect_to_host(ip_address, port, user_data):
		return false

	_connect_user_data = user_data
	_socket = StreamPeerTCP.new()
	_network_channel_helper.prepare_for_connecting()
	_is_connecting = true

	var error := _socket.connect_to_host(ip_address, port)
	if error != OK:
		_is_connecting = false
		_report_error(NetworkErrorCode.Value.CONNECT_ERROR, error, "Connect to host failure.")

	return true


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	if _socket != null:
		_socket.poll()

		if _is_connecting:
			_poll_connecting()
		elif _active and _socket.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			close()

	super.update(elapse_seconds, real_elapse_seconds)


func _poll_connecting() -> void:
	match _socket.get_status():
		StreamPeerTCP.STATUS_CONNECTING:
			return

		StreamPeerTCP.STATUS_CONNECTED:
			_is_connecting = false
			_on_connected()

		_:
			_is_connecting = false
			_report_error(NetworkErrorCode.Value.CONNECT_ERROR, ERR_CANT_CONNECT, "Connect to host failure.")


func _on_connected() -> void:
	_sent_packet_count = 0
	_received_packet_count = 0
	_send_packet_pool.clear()
	_receive_packet_pool.clear()
	_heart_beat_state.reset(true)

	network_channel_connected.emit(self, _connect_user_data)
	_active = true


func _process_send() -> bool:
	var has_new_packet := super._process_send()
	if _send_state.stream.get_size() > 0:
		_send_pending()
		return true

	return has_new_packet


## 发送缓冲区中的剩余数据，未发完时留待下次轮询继续。
func _send_pending() -> void:
	var data := _send_state.stream.data_array
	var total := data.size()

	while _send_position < total:
		var result := _socket.put_partial_data(data.slice(_send_position))
		var error: int = result[0]
		var bytes_sent: int = result[1]

		if error != OK:
			_active = false
			_report_error(NetworkErrorCode.Value.SEND_ERROR, error, "Send packet failure.")
			return

		if bytes_sent <= 0:
			return

		_send_position += bytes_sent

	_sent_packet_count += 1
	_send_position = 0
	_send_state.reset()


func _process_receive() -> void:
	while _socket != null and _socket.get_available_bytes() > 0:
		if not _receive_once():
			break


func _receive_once() -> bool:
	var stream := _receive_state.stream
	var remaining := stream.get_size() - stream.get_position()
	if remaining <= 0:
		return false

	var result := _socket.get_partial_data(remaining)
	var error: int = result[0]
	var data: PackedByteArray = result[1]

	if error != OK:
		_active = false
		_report_error(NetworkErrorCode.Value.RECEIVE_ERROR, error, "Receive packet failure.")
		return false

	if data.is_empty():
		return false

	stream.put_data(data)
	if stream.get_position() < stream.get_size():
		return false

	stream.seek(0)

	var process_success := false
	if _receive_state.packet_header != null:
		process_success = _process_packet()
		_received_packet_count += 1
	else:
		process_success = _process_packet_header()

	return process_success
