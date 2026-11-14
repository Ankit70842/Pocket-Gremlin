extends RefCounted
## Frame-based animation state machine; region textures share their source atlas.
const STAGES := ["baby","growing","evolved"]
const SEQUENCES := {
	"idle":[0,0,0,0,0,0,0,1,0,0], "look":[2,2,3,3],
	"walk":[4,5], "run":[6,7], "hop":[9,8,8,9], "land":[9,9,0],
	"sit":[10], "sleep":[11], "stretch":[10,12,12,0], "yawn":[18,12,10],
	"eat":[13,13,0,13], "play":[14,14,23], "love":[15,15,21],
	"drag":[16], "fall":[17], "sad":[18], "annoyed":[19],
	"surprised":[20], "celebrate":[21,23,21], "magic":[22,22,23], "fidget":[2,0,3,0]
}
static var metadata: Dictionary = {}
static var atlases: Dictionary = {}
static var regions: Dictionary = {}
var animation: String = "idle"
var time: float = 0
var frame: int = 0
var stage: int = 0

static func prepare() -> void:
	if metadata.is_empty():
		metadata = JSON.parse_string(FileAccess.get_file_as_string("res://assets/creature/manifest.json"))

static func texture(form: int, index: int) -> AtlasTexture:
	prepare()
	var key := "%d:%d" % [form,index]
	if not regions.has(key):
		if not atlases.has(form):
			atlases[form] = load("res://assets/creature/%s.png" % STAGES[form])
		var tile := AtlasTexture.new()
		tile.atlas = atlases[form]
		tile.region = Rect2((index%4)*256,(index/4)*256,256,256)
		regions[key] = tile
	return regions[key]

func select(pose: String, emotion: String = "happy") -> bool:
	var next := pose if SEQUENCES.has(pose) else "idle"
	if pose in ["idle","fidget"]:
		if emotion == "annoyed": next = "annoyed"
		elif emotion == "bored": next = "sad"
		elif emotion == "surprised": next = "surprised"
	if next == animation:
		return false
	animation = next
	time = 0
	frame = SEQUENCES[animation][0]
	return true

func tick(delta: float, enabled: bool = true) -> int:
	if enabled:
		time += delta
	var sequence: Array = SEQUENCES[animation]
	var rate := 8.0 if animation == "run" else (5.0 if animation == "walk" else 3.0)
	frame = sequence[int(time*rate)%sequence.size()] if enabled else sequence[0]
	return frame

static func frame_data(form: int, index: int) -> Dictionary:
	prepare()
	return metadata.stages[STAGES[form]][index]

static func outline(form: int, index: int, scale_value: float, mirrored: bool) -> PackedVector2Array:
	var data := frame_data(form,index)
	var result := PackedVector2Array()
	for item in data.mask:
		var point := Vector2(item[0]-128,item[1]-data.baseline)*scale_value
		if mirrored: point.x *= -1
		result.append(point)
	return result
