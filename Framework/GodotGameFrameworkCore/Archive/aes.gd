class_name Aes
extends RefCounted
## AES-256-CBC 加解密。
##
## Godot 4.5 的 CryptoKey 只能从 PEM 载入，无法写入任意派生密钥，
## 因此这里用纯 GDScript 实现。桌面实测约 250 KB/s，只适合存档这类小数据，
## 大文件应改用 GDExtension 实现。

const BLOCK_SIZE := 16
const KEY_SIZE := 32
const ROUNDS := 14

static var _tables_ready := false
static var _sbox: PackedByteArray
static var _inv_sbox: PackedByteArray
static var _mul2: PackedByteArray
static var _mul3: PackedByteArray
static var _mul9: PackedByteArray
static var _mul11: PackedByteArray
static var _mul13: PackedByteArray
static var _mul14: PackedByteArray


static func _ensure_tables() -> void:
	if _tables_ready:
		return

	_tables_ready = true

	# GF(2^8) 指数表与对数表，本原多项式 0x11B。
	# 生成元必须取 3：2 在这个域里的阶只有 51，构不成长度 255 的完整周期。
	var exp_table := PackedByteArray()
	exp_table.resize(256)
	var log_table := PackedInt32Array()
	log_table.resize(256)

	var x := 1
	for i in 255:
		exp_table[i] = x
		log_table[x] = i
		var doubled := x << 1
		if doubled >= 256:
			doubled ^= 0x11B
		x = doubled ^ x

	# 指数表周期为 255，补上回绕项，1 的逆元才是 1 而不是 0。
	exp_table[255] = exp_table[0]

	_sbox = PackedByteArray()
	_sbox.resize(256)
	_inv_sbox = PackedByteArray()
	_inv_sbox.resize(256)

	for i in 256:
		# 先求乘法逆元，再做仿射变换。
		var inverse := 0 if i == 0 else exp_table[255 - log_table[i]]
		var value := inverse
		for shift in [1, 2, 3, 4]:
			value ^= ((inverse << shift) | (inverse >> (8 - shift))) & 0xFF
		value ^= 0x63
		_sbox[i] = value
		_inv_sbox[value] = i

	_mul2 = _make_mul_table(2)
	_mul3 = _make_mul_table(3)
	_mul9 = _make_mul_table(9)
	_mul11 = _make_mul_table(11)
	_mul13 = _make_mul_table(13)
	_mul14 = _make_mul_table(14)


static func _make_mul_table(factor: int) -> PackedByteArray:
	var table := PackedByteArray()
	table.resize(256)
	for i in 256:
		var result := 0
		var a := i
		var b := factor
		while b > 0:
			if b & 1:
				result ^= a
			a <<= 1
			if a & 0x100:
				a ^= 0x11B
			b >>= 1
		table[i] = result
	return table


## 加密，输出长度按 PKCS7 补齐到 16 字节的整数倍。
static func encrypt_cbc(key: PackedByteArray, iv: PackedByteArray, plaintext: PackedByteArray) -> PackedByteArray:
	_ensure_tables()
	var round_keys := _expand_key(key)
	var padded := _pad(plaintext)
	var output := PackedByteArray()
	output.resize(padded.size())

	var previous := iv
	var offset := 0
	while offset < padded.size():
		var block := PackedByteArray()
		block.resize(BLOCK_SIZE)
		for i in BLOCK_SIZE:
			block[i] = padded[offset + i] ^ previous[i]
		previous = _encrypt_block(round_keys, block)
		for i in BLOCK_SIZE:
			output[offset + i] = previous[i]
		offset += BLOCK_SIZE

	return output


## 解密，补齐内容不合法时返回空数组。
static func decrypt_cbc(key: PackedByteArray, iv: PackedByteArray, ciphertext: PackedByteArray) -> PackedByteArray:
	_ensure_tables()
	if ciphertext.is_empty() or ciphertext.size() % BLOCK_SIZE != 0:
		return PackedByteArray()

	var round_keys := _expand_key(key)
	var output := PackedByteArray()
	output.resize(ciphertext.size())

	var previous := iv
	var offset := 0
	while offset < ciphertext.size():
		var block := ciphertext.slice(offset, offset + BLOCK_SIZE)
		var decrypted := _decrypt_block(round_keys, block)
		for i in BLOCK_SIZE:
			output[offset + i] = decrypted[i] ^ previous[i]
		previous = block
		offset += BLOCK_SIZE

	return _unpad(output)


static func _pad(data: PackedByteArray) -> PackedByteArray:
	var pad_size := BLOCK_SIZE - (data.size() % BLOCK_SIZE)
	var output := data.duplicate()
	for i in pad_size:
		output.append(pad_size)
	return output


static func _unpad(data: PackedByteArray) -> PackedByteArray:
	var pad_size := data[data.size() - 1]
	if pad_size < 1 or pad_size > BLOCK_SIZE or pad_size > data.size():
		return PackedByteArray()

	for i in pad_size:
		if data[data.size() - 1 - i] != pad_size:
			return PackedByteArray()

	return data.slice(0, data.size() - pad_size)


## 密钥扩展，输出 16 * (ROUNDS + 1) 字节，第 r 轮密钥位于 [16r, 16r + 16)。
static func _expand_key(key: PackedByteArray) -> PackedByteArray:
	_ensure_tables()

	var words := PackedInt64Array()
	words.resize(4 * (ROUNDS + 1))

	for i in KEY_SIZE >> 2:
		words[i] = (key[4 * i] << 24) | (key[4 * i + 1] << 16) | (key[4 * i + 2] << 8) | key[4 * i + 3]

	var rcon := [0x01, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40, 0x80, 0x1B, 0x36]
	for i in range(KEY_SIZE >> 2, words.size()):
		var temp := words[i - 1]
		if i % 8 == 0:
			temp = ((temp << 8) | (temp >> 24)) & 0xFFFFFFFF
			temp = _sub_word(temp) ^ (rcon[(i >> 3) - 1] << 24)
		elif i % 8 == 4:
			temp = _sub_word(temp)
		words[i] = (words[i - 8] ^ temp) & 0xFFFFFFFF

	var expanded := PackedByteArray()
	expanded.resize(4 * words.size())
	for i in words.size():
		expanded[4 * i] = (words[i] >> 24) & 0xFF
		expanded[4 * i + 1] = (words[i] >> 16) & 0xFF
		expanded[4 * i + 2] = (words[i] >> 8) & 0xFF
		expanded[4 * i + 3] = words[i] & 0xFF

	return expanded


static func _sub_word(word: int) -> int:
	return (_sbox[(word >> 24) & 0xFF] << 24) | (_sbox[(word >> 16) & 0xFF] << 16) | (_sbox[(word >> 8) & 0xFF] << 8) | _sbox[word & 0xFF]


static func _encrypt_block(round_keys: PackedByteArray, block: PackedByteArray) -> PackedByteArray:
	_ensure_tables()

	var state := block.duplicate()

	_add_round_key(state, round_keys, 0)
	for round in range(1, ROUNDS):
		_sub_bytes(state)
		_shift_rows(state)
		_mix_columns(state)
		_add_round_key(state, round_keys, round)

	_sub_bytes(state)
	_shift_rows(state)
	_add_round_key(state, round_keys, ROUNDS)
	return state


static func _decrypt_block(round_keys: PackedByteArray, block: PackedByteArray) -> PackedByteArray:
	_ensure_tables()

	var state := block.duplicate()

	_add_round_key(state, round_keys, ROUNDS)
	for round in range(ROUNDS - 1, 0, -1):
		_inv_shift_rows(state)
		_inv_sub_bytes(state)
		_add_round_key(state, round_keys, round)
		_inv_mix_columns(state)

	_inv_shift_rows(state)
	_inv_sub_bytes(state)
	_add_round_key(state, round_keys, 0)
	return state


## 状态按列优先存放，下标 i 对应第 i % 4 行、第 i / 4 列。
static func _add_round_key(state: PackedByteArray, round_keys: PackedByteArray, round: int) -> void:
	var base := round * BLOCK_SIZE
	for i in BLOCK_SIZE:
		state[i] ^= round_keys[base + i]


static func _sub_bytes(state: PackedByteArray) -> void:
	for i in BLOCK_SIZE:
		state[i] = _sbox[state[i]]


static func _inv_sub_bytes(state: PackedByteArray) -> void:
	for i in BLOCK_SIZE:
		state[i] = _inv_sbox[state[i]]


static func _shift_rows(state: PackedByteArray) -> void:
	var source := state.duplicate()
	for row in 4:
		for column in 4:
			state[row + 4 * column] = source[row + 4 * ((column + row) % 4)]


static func _inv_shift_rows(state: PackedByteArray) -> void:
	var source := state.duplicate()
	for row in 4:
		for column in 4:
			state[row + 4 * column] = source[row + 4 * ((column - row + 4) % 4)]


static func _mix_columns(state: PackedByteArray) -> void:
	for column in 4:
		var base := 4 * column
		var a0 := state[base]
		var a1 := state[base + 1]
		var a2 := state[base + 2]
		var a3 := state[base + 3]
		state[base] = _mul2[a0] ^ _mul3[a1] ^ a2 ^ a3
		state[base + 1] = a0 ^ _mul2[a1] ^ _mul3[a2] ^ a3
		state[base + 2] = a0 ^ a1 ^ _mul2[a2] ^ _mul3[a3]
		state[base + 3] = _mul3[a0] ^ a1 ^ a2 ^ _mul2[a3]


static func _inv_mix_columns(state: PackedByteArray) -> void:
	for column in 4:
		var base := 4 * column
		var a0 := state[base]
		var a1 := state[base + 1]
		var a2 := state[base + 2]
		var a3 := state[base + 3]
		state[base] = _mul14[a0] ^ _mul11[a1] ^ _mul13[a2] ^ _mul9[a3]
		state[base + 1] = _mul9[a0] ^ _mul14[a1] ^ _mul11[a2] ^ _mul13[a3]
		state[base + 2] = _mul13[a0] ^ _mul9[a1] ^ _mul14[a2] ^ _mul11[a3]
		state[base + 3] = _mul11[a0] ^ _mul13[a1] ^ _mul9[a2] ^ _mul14[a3]
