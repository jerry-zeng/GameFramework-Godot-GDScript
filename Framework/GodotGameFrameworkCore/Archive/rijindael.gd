class_name Rijindael
extends RefCounted
## 存档加密，AES-256-CBC 加 PBKDF2-HMAC-SHA256 派生密钥。
##
## 密文格式：随机 IV 前置后整体 Base64 编码，解密时取前 16 字节还原 IV。
## 与 C# 版 Rfc2898DeriveBytes + Aes 的实现逐字节兼容。

const IV_SIZE := 16
const PBKDF2_ITERATIONS := 10000
const MIN_SALT_BYTES := 8


## 加密字符串，key 为口令，salt 用于派生密钥。输入非法时返回空字符串。
static func encrypt(plain_text: String, key: String, salt: String) -> String:
	if plain_text.is_empty() or not _validate_key_and_salt(key, salt):
		return ""

	var iv := Crypto.new().generate_random_bytes(IV_SIZE)
	var cipher := Aes.encrypt_cbc(_derive_key(key, salt), iv, plain_text.to_utf8_buffer())
	return Marshalls.raw_to_base64(iv + cipher)


## 解密字符串，失败时返回空字符串并记录原因。
static func decrypt(cipher_text: String, key: String, salt: String) -> String:
	if cipher_text.is_empty():
		push_error("[Rijindael] 密文为空")
		return ""

	if not _validate_key_and_salt(key, salt):
		return ""

	var all_bytes := Marshalls.base64_to_raw(cipher_text)
	if all_bytes.size() <= IV_SIZE:
		push_error("[Rijindael] 密文长度非法")
		return ""

	var plain := Aes.decrypt_cbc(_derive_key(key, salt), all_bytes.slice(0, IV_SIZE), all_bytes.slice(IV_SIZE))
	if plain.is_empty():
		push_error("[Rijindael] 解密失败，密文损坏或密钥、盐值已变更")
		return ""

	return plain.get_string_from_utf8()


## 生成随机盐值（16 字节随机数，Base64 编码）。
static func generate_iv() -> String:
	return Marshalls.raw_to_base64(Crypto.new().generate_random_bytes(IV_SIZE))


static func _validate_key_and_salt(key: String, salt: String) -> bool:
	if key.is_empty():
		push_error("[Rijindael] 密钥为空")
		return false

	if salt.to_utf8_buffer().size() < MIN_SALT_BYTES:
		push_error("[Rijindael] 盐值至少需要 %d 字节" % MIN_SALT_BYTES)
		return false

	return true


static func _derive_key(password: String, salt: String) -> PackedByteArray:
	var crypto := Crypto.new()
	var pwd := password.to_utf8_buffer()
	var block := salt.to_utf8_buffer()
	block.append_array(PackedByteArray([0, 0, 0, 1]))

	# PBKDF2 单块派生，输出长度恰为 SHA256 的 32 字节。
	var u := crypto.hmac_digest(HashingContext.HASH_SHA256, pwd, block)
	var result := u.duplicate()
	for i in range(1, PBKDF2_ITERATIONS):
		u = crypto.hmac_digest(HashingContext.HASH_SHA256, pwd, u)
		for j in result.size():
			result[j] ^= u[j]

	return result
