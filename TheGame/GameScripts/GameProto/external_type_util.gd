class_name ExternalTypeUtil
extends RefCounted
## Luban 外部类型转换。


static func new_vector2(v: ConfigVector2) -> Vector2:
	return Vector2(v.x, v.y)


static func new_vector3(v: ConfigVector3) -> Vector3:
	return Vector3(v.x, v.y, v.z)


static func new_vector4(v: ConfigVector4) -> Vector4:
	return Vector4(v.x, v.y, v.z, v.w)


static func new_vector2_int(v: ConfigVector2Int) -> Vector2i:
	return Vector2i(v.x, v.y)


static func new_vector3_int(v: ConfigVector3Int) -> Vector3i:
	return Vector3i(v.x, v.y, v.z)
