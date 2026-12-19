class_name ByteBuf
extends RefCounted
## Luban 二进制序列化缓冲区。
## Godot 没有异常机制，读取越界时只推送错误并继续读取。

const MIN_CAPACITY := 16

var bytes := PackedByteArray()
var reader_index := 0
var writer_index := 0


func _init(p_bytes: PackedByteArray = PackedByteArray(), p_read_index: int = 0, p_write_index: int = -1) -> void:
	bytes = p_bytes
	reader_index = p_read_index
	writer_index = bytes.size() if p_write_index < 0 else p_write_index


static func wrap(p_bytes: PackedByteArray) -> ByteBuf:
	return ByteBuf.new(p_bytes)


static func with_capacity(capacity: int) -> ByteBuf:
	var buf := ByteBuf.new()
	buf.bytes.resize(maxi(capacity, 0))
	return buf


var capacity: int:
	get:
		return bytes.size()


var size: int:
	get:
		return writer_index - reader_index


var remaining: int:
	get:
		return writer_index - reader_index


var empty: bool:
	get:
		return writer_index <= reader_index


var not_empty: bool:
	get:
		return writer_index > reader_index


func replace(p_bytes: PackedByteArray, begin_pos: int = 0, end_pos: int = -1) -> void:
	bytes = p_bytes
	reader_index = begin_pos
	writer_index = bytes.size() if end_pos < 0 else end_pos


func add_write_index(add: int) -> void:
	writer_index += add


func add_read_index(add: int) -> void:
	reader_index += add


func copy_data() -> PackedByteArray:
	var n := remaining
	if n <= 0:
		return PackedByteArray()
	return bytes.slice(reader_index, reader_index + n)


func discard_read_bytes() -> void:
	var n := writer_index - reader_index
	for i in n:
		bytes[i] = bytes[reader_index + i]
	writer_index = n
	reader_index = 0


func clear() -> void:
	reader_index = 0
	writer_index = 0


func ensure_write(size: int) -> void:
	if writer_index + size > capacity:
		_ensure_write0(size)


func _ensure_write0(size: int) -> void:
	var need_size := writer_index + size - reader_index
	var n := writer_index - reader_index
	if need_size < capacity:
		for i in n:
			bytes[i] = bytes[reader_index + i]
	else:
		var new_bytes := PackedByteArray()
		new_bytes.resize(_prop_size(capacity, need_size))
		for i in n:
			new_bytes[i] = bytes[reader_index + i]
		bytes = new_bytes
	writer_index = n
	reader_index = 0


static func _prop_size(init_size: int, need_size: int) -> int:
	var i := maxi(init_size, MIN_CAPACITY)
	while i < need_size:
		i <<= 1
	return i


func _ensure_read(size: int) -> void:
	if reader_index + size > writer_index:
		push_error("ByteBuf 读取越界，需要 %d 字节，实际剩余 %d 字节。" % [size, writer_index - reader_index])


func _put(offset: int, value: int) -> void:
	bytes[writer_index + offset] = value & 0xFF


static func _to_int32(x: int) -> int:
	return x - 0x100000000 if x >= 0x80000000 else x


static func _to_int16(x: int) -> int:
	return x - 0x10000 if x >= 0x8000 else x


static func _unsigned_lt(x: int, limit: int) -> bool:
	return x >= 0 and x < limit


func append(x: int) -> void:
	ensure_write(1)
	_put(0, x)
	writer_index += 1


func write_bool(b: bool) -> void:
	ensure_write(1)
	_put(0, 1 if b else 0)
	writer_index += 1


func read_bool() -> bool:
	_ensure_read(1)
	var x: bool = bytes[reader_index] != 0
	reader_index += 1
	return x


func write_byte(x: int) -> void:
	ensure_write(1)
	_put(0, x)
	writer_index += 1


func read_byte() -> int:
	_ensure_read(1)
	var x: int = bytes[reader_index]
	reader_index += 1
	return x


func write_short(x: int) -> void:
	if x >= 0:
		if x < 0x80:
			ensure_write(1)
			_put(0, x)
			writer_index += 1
			return
		elif x < 0x4000:
			ensure_write(2)
			_put(1, x)
			_put(0, (x >> 8) | 0x80)
			writer_index += 2
			return
	ensure_write(3)
	_put(0, 0xff)
	_put(2, x)
	_put(1, x >> 8)
	writer_index += 3


func read_short() -> int:
	_ensure_read(1)
	var h: int = bytes[reader_index]
	if h < 0x80:
		reader_index += 1
		return h
	elif h < 0xc0:
		_ensure_read(2)
		var x: int = ((h & 0x3f) << 8) | bytes[reader_index + 1]
		reader_index += 2
		return x
	elif h == 0xff:
		_ensure_read(3)
		var x: int = (bytes[reader_index + 1] << 8) | bytes[reader_index + 2]
		reader_index += 3
		return _to_int16(x)
	push_error("ByteBuf 读取到非法的 short 标记 %d。" % h)
	return 0


func write_fshort(x: int) -> void:
	ensure_write(2)
	bytes.encode_s16(writer_index, x)
	writer_index += 2


func read_fshort() -> int:
	_ensure_read(2)
	var x := bytes.decode_s16(reader_index)
	reader_index += 2
	return x


func write_int(x: int) -> void:
	write_uint(x & 0xFFFFFFFF)


func read_int() -> int:
	return _to_int32(read_uint())


func write_uint(x: int) -> void:
	if x < 0x80:
		ensure_write(1)
		_put(0, x)
		writer_index += 1
	elif x < 0x4000:
		ensure_write(2)
		_put(1, x)
		_put(0, (x >> 8) | 0x80)
		writer_index += 2
	elif x < 0x200000:
		ensure_write(3)
		_put(2, x)
		_put(1, x >> 8)
		_put(0, (x >> 16) | 0xc0)
		writer_index += 3
	elif x < 0x10000000:
		ensure_write(4)
		_put(3, x)
		_put(2, x >> 8)
		_put(1, x >> 16)
		_put(0, (x >> 24) | 0xe0)
		writer_index += 4
	else:
		ensure_write(5)
		_put(0, 0xf0)
		_put(4, x)
		_put(3, x >> 8)
		_put(2, x >> 16)
		_put(1, x >> 24)
		writer_index += 5


func read_uint() -> int:
	_ensure_read(1)
	var h: int = bytes[reader_index]
	if h < 0x80:
		reader_index += 1
		return h
	elif h < 0xc0:
		_ensure_read(2)
		var x: int = ((h & 0x3f) << 8) | bytes[reader_index + 1]
		reader_index += 2
		return x
	elif h < 0xe0:
		_ensure_read(3)
		var x: int = ((h & 0x1f) << 16) | (bytes[reader_index + 1] << 8) | bytes[reader_index + 2]
		reader_index += 3
		return x
	elif h < 0xf0:
		_ensure_read(4)
		var x: int = ((h & 0x0f) << 24) | (bytes[reader_index + 1] << 16) | (bytes[reader_index + 2] << 8) | bytes[reader_index + 3]
		reader_index += 4
		return x
	_ensure_read(5)
	var x: int = (bytes[reader_index + 1] << 24) | (bytes[reader_index + 2] << 16) | (bytes[reader_index + 3] << 8) | bytes[reader_index + 4]
	reader_index += 5
	return x


func write_fint(x: int) -> void:
	ensure_write(4)
	bytes.encode_s32(writer_index, x)
	writer_index += 4


func read_fint() -> int:
	_ensure_read(4)
	var x := bytes.decode_s32(reader_index)
	reader_index += 4
	return x


func write_fint_safe(x: int) -> void:
	write_fint(x)


func read_fint_safe() -> int:
	return read_fint()


func write_long(x: int) -> void:
	write_ulong(x)


func read_long() -> int:
	return read_ulong()


func write_number_as_long(x: float) -> void:
	write_long(int(x))


func read_long_as_number() -> float:
	return float(read_long())


func write_ulong(x: int) -> void:
	if _unsigned_lt(x, 0x80):
		ensure_write(1)
		_put(0, x)
		writer_index += 1
	elif _unsigned_lt(x, 0x4000):
		ensure_write(2)
		_put(1, x)
		_put(0, (x >> 8) | 0x80)
		writer_index += 2
	elif _unsigned_lt(x, 0x200000):
		ensure_write(3)
		_put(2, x)
		_put(1, x >> 8)
		_put(0, (x >> 16) | 0xc0)
		writer_index += 3
	elif _unsigned_lt(x, 0x10000000):
		ensure_write(4)
		_put(3, x)
		_put(2, x >> 8)
		_put(1, x >> 16)
		_put(0, (x >> 24) | 0xe0)
		writer_index += 4
	elif _unsigned_lt(x, 0x800000000):
		ensure_write(5)
		_put(4, x)
		_put(3, x >> 8)
		_put(2, x >> 16)
		_put(1, x >> 24)
		_put(0, (x >> 32) | 0xf0)
		writer_index += 5
	elif _unsigned_lt(x, 0x40000000000):
		ensure_write(6)
		_put(5, x)
		_put(4, x >> 8)
		_put(3, x >> 16)
		_put(2, x >> 24)
		_put(1, x >> 32)
		_put(0, (x >> 40) | 0xf8)
		writer_index += 6
	elif _unsigned_lt(x, 0x200000000000):
		ensure_write(7)
		_put(6, x)
		_put(5, x >> 8)
		_put(4, x >> 16)
		_put(3, x >> 24)
		_put(2, x >> 32)
		_put(1, x >> 40)
		_put(0, (x >> 48) | 0xfc)
		writer_index += 7
	elif _unsigned_lt(x, 0x100000000000000):
		ensure_write(8)
		_put(7, x)
		_put(6, x >> 8)
		_put(5, x >> 16)
		_put(4, x >> 24)
		_put(3, x >> 32)
		_put(2, x >> 40)
		_put(1, x >> 48)
		_put(0, 0xfe)
		writer_index += 8
	else:
		ensure_write(9)
		_put(0, 0xff)
		_put(8, x)
		_put(7, x >> 8)
		_put(6, x >> 16)
		_put(5, x >> 24)
		_put(4, x >> 32)
		_put(3, x >> 40)
		_put(2, x >> 48)
		_put(1, x >> 56)
		writer_index += 9


func read_ulong() -> int:
	_ensure_read(1)
	var h: int = bytes[reader_index]
	if h < 0x80:
		reader_index += 1
		return h
	elif h < 0xc0:
		_ensure_read(2)
		var x: int = ((h & 0x3f) << 8) | bytes[reader_index + 1]
		reader_index += 2
		return x
	elif h < 0xe0:
		_ensure_read(3)
		var x: int = ((h & 0x1f) << 16) | (bytes[reader_index + 1] << 8) | bytes[reader_index + 2]
		reader_index += 3
		return x
	elif h < 0xf0:
		_ensure_read(4)
		var x: int = ((h & 0x0f) << 24) | (bytes[reader_index + 1] << 16) | (bytes[reader_index + 2] << 8) | bytes[reader_index + 3]
		reader_index += 4
		return x
	elif h < 0xf8:
		_ensure_read(5)
		var xl: int = (bytes[reader_index + 1] << 24) | (bytes[reader_index + 2] << 16) | (bytes[reader_index + 3] << 8) | bytes[reader_index + 4]
		var xh: int = h & 0x07
		reader_index += 5
		return (xh << 32) | xl
	elif h < 0xfc:
		_ensure_read(6)
		var xl: int = (bytes[reader_index + 2] << 24) | (bytes[reader_index + 3] << 16) | (bytes[reader_index + 4] << 8) | bytes[reader_index + 5]
		var xh: int = ((h & 0x03) << 8) | bytes[reader_index + 1]
		reader_index += 6
		return (xh << 32) | xl
	elif h < 0xfe:
		_ensure_read(7)
		var xl: int = (bytes[reader_index + 3] << 24) | (bytes[reader_index + 4] << 16) | (bytes[reader_index + 5] << 8) | bytes[reader_index + 6]
		var xh: int = ((h & 0x01) << 16) | (bytes[reader_index + 1] << 8) | bytes[reader_index + 2]
		reader_index += 7
		return (xh << 32) | xl
	elif h < 0xff:
		_ensure_read(8)
		var xl: int = (bytes[reader_index + 4] << 24) | (bytes[reader_index + 5] << 16) | (bytes[reader_index + 6] << 8) | bytes[reader_index + 7]
		var xh: int = (bytes[reader_index + 1] << 16) | (bytes[reader_index + 2] << 8) | bytes[reader_index + 3]
		reader_index += 8
		return (xh << 32) | xl
	_ensure_read(9)
	var xl: int = (bytes[reader_index + 5] << 24) | (bytes[reader_index + 6] << 16) | (bytes[reader_index + 7] << 8) | bytes[reader_index + 8]
	var xh: int = (bytes[reader_index + 1] << 24) | (bytes[reader_index + 2] << 16) | (bytes[reader_index + 3] << 8) | bytes[reader_index + 4]
	reader_index += 9
	return (xh << 32) | xl


func write_flong(x: int) -> void:
	ensure_write(8)
	bytes.encode_s64(writer_index, x)
	writer_index += 8


func read_flong() -> int:
	_ensure_read(8)
	var x := bytes.decode_s64(reader_index)
	reader_index += 8
	return x


func write_float(x: float) -> void:
	ensure_write(4)
	bytes.encode_float(writer_index, x)
	writer_index += 4


func read_float() -> float:
	_ensure_read(4)
	var x := bytes.decode_float(reader_index)
	reader_index += 4
	return x


func write_double(x: float) -> void:
	ensure_write(8)
	bytes.encode_double(writer_index, x)
	writer_index += 8


func read_double() -> float:
	_ensure_read(8)
	var x := bytes.decode_double(reader_index)
	reader_index += 8
	return x


func write_size(n: int) -> void:
	write_uint(n)


func read_size() -> int:
	return read_uint()


func write_sint(x: int) -> void:
	write_uint(((x << 1) ^ (1 if x < 0 else 0)) & 0xFFFFFFFF)


func read_sint() -> int:
	var x := read_uint()
	return _to_int32(((x >> 1) ^ ((x & 1) << 31)) & 0xFFFFFFFF)


func write_slong(x: int) -> void:
	write_ulong((x << 1) ^ (1 if x < 0 else 0))


func read_slong() -> int:
	var x := read_ulong()
	return ((x >> 1) & 0x7FFFFFFFFFFFFFFF) ^ ((x & 1) << 63)


func write_string(x: String) -> void:
	var data := x.to_utf8_buffer()
	write_size(data.size())
	if data.size() > 0:
		write_bytes_without_size(data)


func read_string() -> String:
	var n := read_size()
	if n <= 0:
		return ""
	_ensure_read(n)
	var s := bytes.slice(reader_index, reader_index + n).get_string_from_utf8()
	reader_index += n
	return s


func write_bytes(x: PackedByteArray) -> void:
	write_size(x.size())
	if x.size() > 0:
		write_bytes_without_size(x)


func read_bytes() -> PackedByteArray:
	var n := read_size()
	if n <= 0:
		return PackedByteArray()
	_ensure_read(n)
	var x := bytes.slice(reader_index, reader_index + n)
	reader_index += n
	return x


func write_bytes_without_size(bs: PackedByteArray, offset: int = 0, length: int = -1) -> void:
	var n := bs.size() - offset if length < 0 else length
	if n <= 0:
		return
	ensure_write(n)
	for i in n:
		bytes[writer_index + i] = bs[offset + i]
	writer_index += n


func write_byte_buf_with_size(o: ByteBuf) -> void:
	var n := o.size
	if n > 0:
		write_size(n)
		write_bytes_without_size(o.bytes, o.reader_index, n)
	else:
		write_byte(0)


func write_byte_buf_without_size(o: ByteBuf) -> void:
	var n := o.size
	if n > 0:
		write_bytes_without_size(o.bytes, o.reader_index, n)


## 读取一个字节，无数据可读时返回 -1。
func try_read_byte() -> int:
	if reader_index + 1 > writer_index:
		return -1
	var x: int = bytes[reader_index]
	reader_index += 1
	return x


func write_vector2(x: Vector2) -> void:
	write_float(x.x)
	write_float(x.y)


func read_vector2() -> Vector2:
	var x := read_float()
	var y := read_float()
	return Vector2(x, y)


func write_vector3(x: Vector3) -> void:
	write_float(x.x)
	write_float(x.y)
	write_float(x.z)


func read_vector3() -> Vector3:
	var x := read_float()
	var y := read_float()
	var z := read_float()
	return Vector3(x, y, z)


func write_vector4(x: Vector4) -> void:
	write_float(x.x)
	write_float(x.y)
	write_float(x.z)
	write_float(x.w)


func read_vector4() -> Vector4:
	var x := read_float()
	var y := read_float()
	var z := read_float()
	var w := read_float()
	return Vector4(x, y, z, w)


func write_quaternion(x: Quaternion) -> void:
	write_float(x.x)
	write_float(x.y)
	write_float(x.z)
	write_float(x.w)


func read_quaternion() -> Quaternion:
	var x := read_float()
	var y := read_float()
	var z := read_float()
	var w := read_float()
	return Quaternion(x, y, z, w)


## Godot 没有 Matrix4x4 类型，按行主序读写 16 个浮点数。
func write_matrix4x4(x: PackedFloat32Array) -> void:
	for i in 16:
		write_float(x[i])


func read_matrix4x4() -> PackedFloat32Array:
	var x := PackedFloat32Array()
	x.resize(16)
	for i in 16:
		x[i] = read_float()
	return x


func _to_string() -> String:
	var parts := PackedStringArray()
	for i in range(reader_index, writer_index):
		parts.append("%02X" % bytes[i])
	return ".".join(parts)
