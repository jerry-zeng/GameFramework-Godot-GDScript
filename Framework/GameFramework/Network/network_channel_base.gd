class_name NetworkChannelBase
extends RefCounted
## 网络频道基类。
##
## C# 版用 Socket 异步回调加 lock 实现，GDScript 没有 Socket 与线程，
## 因此改为 StreamPeerTCP 轮询收发，lock 全部去掉（单线程）。

const DEFAULT_HEART_BEAT_INTERVAL := 30.0

signal network_channel_connected(network_channel: NetworkChannelBase, user_data: Variant)
signal network_channel_closed(network_channel: NetworkChannelBase)
signal network_channel_miss_heart_beat(network_channel: NetworkChannelBase, miss_heart_beat_count: int)
signal network_channel_error(network_channel: NetworkChannelBase, error_code: int, socket_error_code: int, error_message: String)
signal network_channel_custom_error(network_channel: NetworkChannelBase, custom_error_data: Variant)

var _name: String
var _send_packet_pool: Array[Packet] = []
var _receive_packet_pool: EventPool
var _network_channel_helper: NetworkChannelHelperBase
var _address_family: int = AddressFamily.Value.UNKNOWN
var _reset_heart_beat_elapse_seconds_when_receive_packet: bool = false
var _heart_beat_interval: float = DEFAULT_HEART_BEAT_INTERVAL
var _socket: StreamPeerTCP
var _send_state: NetworkSendState = NetworkSendState.new()
var _receive_state: NetworkReceiveState = NetworkReceiveState.new()
var _heart_beat_state: NetworkHeartBeatState = NetworkHeartBeatState.new()
var _sent_packet_count: int = 0
var _received_packet_count: int = 0
var _active: bool = false
var _service_type: int = ServiceType.Value.TCP


## 网络频道名称。
var name: String:
	get:
		return _name


## 网络频道所使用的 Socket。
var socket: StreamPeerTCP:
	get:
		return _socket


## 是否已连接。
var connected: bool:
	get:
		return _socket != null and _socket.get_status() == StreamPeerTCP.STATUS_CONNECTED


## 网络服务类型。
var service_type: int:
	get:
		return _service_type


## 网络地址类型。
var address_family: int:
	get:
		return _address_family


## 要发送的消息包数量。
var send_packet_count: int:
	get:
		return _send_packet_pool.size()


## 累计发送的消息包数量。
var sent_packet_count: int:
	get:
		return _sent_packet_count


## 已接收未处理的消息包数量。
var receive_packet_count: int:
	get:
		return _receive_packet_pool.event_count


## 累计已接收的消息包数量。
var received_packet_count: int:
	get:
		return _received_packet_count


## 当收到消息包时是否重置心跳流逝时间。
var reset_heart_beat_elapse_seconds_when_receive_packet: bool:
	get:
		return _reset_heart_beat_elapse_seconds_when_receive_packet
	set(value):
		_reset_heart_beat_elapse_seconds_when_receive_packet = value


## 丢失心跳的次数。
var miss_heart_beat_count: int:
	get:
		return _heart_beat_state.miss_heart_beat_count


## 心跳间隔时长，以秒为单位。
var heart_beat_interval: float:
	get:
		return _heart_beat_interval
	set(value):
		_heart_beat_interval = value


## 心跳等待时长，以秒为单位。
var heart_beat_elapse_seconds: float:
	get:
		return _heart_beat_state.heart_beat_elapse_seconds


func _init(p_name: String, p_network_channel_helper: NetworkChannelHelperBase) -> void:
	_name = p_name
	_receive_packet_pool = EventPool.new()
	_network_channel_helper = p_network_channel_helper
	_network_channel_helper.initialize(self)


## 网络频道轮询。
func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	if _socket == null or not _active:
		return

	_process_send()
	_process_receive()
	if _socket == null or not _active:
		return

	_receive_packet_pool.update(elapse_seconds, real_elapse_seconds)

	if _heart_beat_interval > 0.0:
		var send_heart_beat := false
		var miss_heart_beat_count := 0

		if _socket == null or not _active:
			return

		_heart_beat_state.heart_beat_elapse_seconds += real_elapse_seconds
		if _heart_beat_state.heart_beat_elapse_seconds >= _heart_beat_interval:
			send_heart_beat = true
			miss_heart_beat_count = _heart_beat_state.miss_heart_beat_count
			_heart_beat_state.heart_beat_elapse_seconds = 0.0
			_heart_beat_state.miss_heart_beat_count += 1

		if send_heart_beat and _network_channel_helper.send_heart_beat():
			if miss_heart_beat_count > 0:
				network_channel_miss_heart_beat.emit(self, miss_heart_beat_count)


## 关闭网络频道。
func shutdown() -> void:
	close()
	_receive_packet_pool.shutdown()
	_network_channel_helper.shutdown()


## 注册网络消息包处理函数。
func register_handler(handler: PacketHandlerBase) -> void:
	if handler == null:
		push_error("Packet handler is invalid.")
		return

	_receive_packet_pool.subscribe(handler.id, handler.handle)


## 设置默认事件处理函数。
func set_default_handler(handler: Callable) -> void:
	_receive_packet_pool.set_default_handler(handler)


## 连接到远程主机，返回地址类型是否受支持。
## C# 版方法名为 Connect，与 Object.connect 冲突，因此改名。
func connect_to_host(ip_address: String, port: int, _user_data: Variant = null) -> bool:
	if _socket != null:
		close()

	if not ip_address.is_valid_ip_address():
		_report_error(NetworkErrorCode.Value.ADDRESS_FAMILY_ERROR, OK, "Not supported address family '%s'." % ip_address)
		return false

	_address_family = AddressFamily.Value.IPV6 if ip_address.contains(":") else AddressFamily.Value.IPV4

	_send_state.reset()
	_receive_state.prepare_for_packet_header(_network_channel_helper.packet_header_length)
	return true


## 关闭连接并释放所有相关资源。
func close() -> void:
	if _socket == null:
		return

	_active = false
	_socket.disconnect_from_host()
	_socket = null
	network_channel_closed.emit(self)

	_sent_packet_count = 0
	_received_packet_count = 0
	_send_packet_pool.clear()
	_receive_packet_pool.clear()
	_heart_beat_state.reset(true)


## 向远程主机发送消息包。
func send(packet: Packet) -> void:
	if _socket == null:
		_report_error(NetworkErrorCode.Value.SEND_ERROR, OK, "You must connect first.")
		return

	if not _active:
		_report_error(NetworkErrorCode.Value.SEND_ERROR, OK, "Socket is not active.")
		return

	if packet == null:
		_report_error(NetworkErrorCode.Value.SEND_ERROR, OK, "Packet is invalid.")
		return

	_send_packet_pool.append(packet)


## 把待发送队列序列化进发送缓冲区，缓冲区已有数据或队列为空时返回 false。
func _process_send() -> bool:
	if _send_state.stream.get_size() > 0 or _send_packet_pool.is_empty():
		return false

	while not _send_packet_pool.is_empty():
		var packet: Packet = _send_packet_pool.pop_front()

		if not _network_channel_helper.serialize(packet, _send_state.stream):
			_report_error(NetworkErrorCode.Value.SERIALIZE_ERROR, OK, "Serialized packet failure.")
			return false

	_send_state.stream.seek(0)
	return true


func _process_receive() -> void:
	pass


func _process_packet_header() -> bool:
	var result := _network_channel_helper.deserialize_packet_header(_receive_state.stream)
	var packet_header: Variant = result[0]
	var custom_error_data: Variant = result[1]

	if custom_error_data != null:
		network_channel_custom_error.emit(self, custom_error_data)

	if packet_header == null:
		_report_error(NetworkErrorCode.Value.DESERIALIZE_PACKET_HEADER_ERROR, OK, "Packet header is invalid.")
		return false

	_receive_state.prepare_for_packet(packet_header as PacketHeaderBase)
	if (packet_header as PacketHeaderBase).get_packet_length() <= 0:
		var process_success := _process_packet()
		_received_packet_count += 1
		return process_success

	return true


func _process_packet() -> bool:
	_heart_beat_state.reset(_reset_heart_beat_elapse_seconds_when_receive_packet)

	var result := _network_channel_helper.deserialize_packet(_receive_state.packet_header, _receive_state.stream)
	var packet: Variant = result[0]
	var custom_error_data: Variant = result[1]

	if custom_error_data != null:
		network_channel_custom_error.emit(self, custom_error_data)

	if packet != null:
		_receive_packet_pool.fire(self, packet as Packet)

	_receive_state.prepare_for_packet_header(_network_channel_helper.packet_header_length)
	return true


## 上报错误：没有监听者时额外打印错误，避免故障被静默吞掉。
func _report_error(error_code: int, socket_error_code: int, error_message: String) -> void:
	if network_channel_error.get_connections().is_empty():
		push_error(error_message)

	network_channel_error.emit(self, error_code, socket_error_code, error_message)
