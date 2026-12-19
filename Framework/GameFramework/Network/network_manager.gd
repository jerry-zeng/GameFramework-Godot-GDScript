class_name NetworkManager
extends GameFrameworkModule
## 网络管理器。

signal network_connected(e: NetworkConnectedEventArgs)
signal network_closed(e: NetworkClosedEventArgs)
signal network_miss_heart_beat(e: NetworkMissHeartBeatEventArgs)
signal network_error(e: NetworkErrorEventArgs)
signal network_custom_error(e: NetworkCustomErrorEventArgs)

var _network_channels: Dictionary = {}


## 网络频道数量。
var network_channel_count: int:
	get:
		return _network_channels.size()


func has_network_channel(channel_name: String) -> bool:
	return _network_channels.has(channel_name)


func get_network_channel(channel_name: String) -> NetworkChannelBase:
	return _network_channels.get(channel_name)


func get_all_network_channels() -> Array[NetworkChannelBase]:
	var results: Array[NetworkChannelBase] = []
	for channel: NetworkChannelBase in _network_channels.values():
		results.append(channel)
	return results


func create_network_channel(channel_name: String, service_type: int, network_channel_helper: NetworkChannelHelperBase) -> NetworkChannelBase:
	if network_channel_helper == null:
		push_error("Network channel helper is invalid.")
		return null

	if network_channel_helper.packet_header_length < 0:
		push_error("Packet header length is invalid.")
		return null

	if has_network_channel(channel_name):
		push_error("Already exist network channel '%s'." % channel_name)
		return null

	var network_channel: NetworkChannelBase
	match service_type:
		ServiceType.Value.TCP, ServiceType.Value.TCP_WITH_SYNC_RECEIVE:
			network_channel = TcpNetworkChannel.new(channel_name, network_channel_helper, service_type)

		_:
			push_error("Not supported service type '%s'." % service_type)
			return null

	network_channel.network_channel_connected.connect(_on_network_channel_connected)
	network_channel.network_channel_closed.connect(_on_network_channel_closed)
	network_channel.network_channel_miss_heart_beat.connect(_on_network_channel_miss_heart_beat)
	network_channel.network_channel_error.connect(_on_network_channel_error)
	network_channel.network_channel_custom_error.connect(_on_network_channel_custom_error)
	_network_channels[channel_name] = network_channel
	return network_channel


func destroy_network_channel(channel_name: String) -> bool:
	var network_channel := get_network_channel(channel_name)
	if network_channel == null:
		return false

	_disconnect_channel_signals(network_channel)
	network_channel.shutdown()
	_network_channels.erase(channel_name)
	return true


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	# values() 返回新数组，频道在回调中被销毁时不会影响本次遍历。
	for channel: NetworkChannelBase in _network_channels.values():
		channel.update(elapse_seconds, real_elapse_seconds)


func shutdown() -> void:
	for channel: NetworkChannelBase in _network_channels.values():
		_disconnect_channel_signals(channel)
		channel.shutdown()

	_network_channels.clear()


func _disconnect_channel_signals(network_channel: NetworkChannelBase) -> void:
	network_channel.network_channel_connected.disconnect(_on_network_channel_connected)
	network_channel.network_channel_closed.disconnect(_on_network_channel_closed)
	network_channel.network_channel_miss_heart_beat.disconnect(_on_network_channel_miss_heart_beat)
	network_channel.network_channel_error.disconnect(_on_network_channel_error)
	network_channel.network_channel_custom_error.disconnect(_on_network_channel_custom_error)


func _on_network_channel_connected(network_channel: NetworkChannelBase, user_data: Variant) -> void:
	network_connected.emit(NetworkConnectedEventArgs.new(network_channel, user_data))


func _on_network_channel_closed(network_channel: NetworkChannelBase) -> void:
	network_closed.emit(NetworkClosedEventArgs.new(network_channel))


func _on_network_channel_miss_heart_beat(network_channel: NetworkChannelBase, miss_heart_beat_count: int) -> void:
	network_miss_heart_beat.emit(NetworkMissHeartBeatEventArgs.new(network_channel, miss_heart_beat_count))


func _on_network_channel_error(network_channel: NetworkChannelBase, error_code: int, socket_error_code: int, error_message: String) -> void:
	network_error.emit(NetworkErrorEventArgs.new(network_channel, error_code, socket_error_code, error_message))


func _on_network_channel_custom_error(network_channel: NetworkChannelBase, custom_error_data: Variant) -> void:
	network_custom_error.emit(NetworkCustomErrorEventArgs.new(network_channel, custom_error_data))
