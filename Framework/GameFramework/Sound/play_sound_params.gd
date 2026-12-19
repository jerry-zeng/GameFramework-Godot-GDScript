class_name PlaySoundParams
extends RefCounted
## 播放声音参数。

const DEFAULT_TIME := 0.0
const DEFAULT_MUTE := false
const DEFAULT_PRIORITY := 0
const DEFAULT_VOLUME := 1.0
const DEFAULT_FADE_IN_SECONDS := 0.0
const DEFAULT_FADE_OUT_SECONDS := 0.0
const DEFAULT_PITCH := 1.0
const DEFAULT_PAN_STEREO := 0.0
const DEFAULT_SPATIAL_BLEND := 0.0
const DEFAULT_MAX_DISTANCE := 100.0
const DEFAULT_DOPPLER_LEVEL := 1.0

var time := DEFAULT_TIME
var mute_in_sound_group := DEFAULT_MUTE
var priority := DEFAULT_PRIORITY
var volume_in_sound_group := DEFAULT_VOLUME
var fade_in_seconds := DEFAULT_FADE_IN_SECONDS
var pitch := DEFAULT_PITCH
var pan_stereo := DEFAULT_PAN_STEREO
var spatial_blend := DEFAULT_SPATIAL_BLEND
var max_distance := DEFAULT_MAX_DISTANCE
var doppler_level := DEFAULT_DOPPLER_LEVEL


static func create() -> PlaySoundParams:
	return PlaySoundParams.new()


func clear() -> void:
	time = DEFAULT_TIME
	mute_in_sound_group = DEFAULT_MUTE
	priority = DEFAULT_PRIORITY
	volume_in_sound_group = DEFAULT_VOLUME
	fade_in_seconds = DEFAULT_FADE_IN_SECONDS
	pitch = DEFAULT_PITCH
	pan_stereo = DEFAULT_PAN_STEREO
	spatial_blend = DEFAULT_SPATIAL_BLEND
	max_distance = DEFAULT_MAX_DISTANCE
	doppler_level = DEFAULT_DOPPLER_LEVEL
