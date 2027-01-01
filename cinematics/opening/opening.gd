extends CanvasLayer

signal closed(watched: bool)

const BASE = "res://cinematics/opening/"
const BODY = preload("res://cinematics/opening/fonts/Lora-Bold.ttf")
const TITLE = preload("res://cinematics/opening/fonts/CormorantGaramond-Bold.ttf")
const EN = preload("res://cinematics/opening/subtitles/en.json")
const TR = preload("res://cinematics/opening/subtitles/tr.json")
const CACHE = "user://bbvoid-opening.ogv"

var player := VideoStreamPlayer.new()
var caption := Label.new()
var skip := Button.new()
var black := ColorRect.new()
var cues: Array
var index := -1
var closing := false
var temporary := false

func _ready():
	layer = 10
	black.color = Color.BLACK
	add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.expand = true
	player.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(player)
	player.finished.connect(finish)
	add_child(caption)
	caption.hide()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	caption.add_theme_color_override("font_outline_color", Color("060914"))
	caption.add_theme_color_override("font_shadow_color", Color(0,0,0,0.8))
	add_child(skip)
	skip.flat = true
	skip.focus_mode = Control.FOCUS_NONE
	skip.add_theme_font_override("font", BODY)
	skip.add_theme_color_override("font_outline_color", Color.BLACK)
	skip.pressed.connect(finish)
	get_viewport().size_changed.connect(_layout)

func start(language: String, volume_db: float):
	cues = TR.data if language == "tr" else EN.data
	skip.text = "Atla  ›" if language == "tr" else "Skip  ›"
	_layout()
	player.volume_db = volume_db
	player.stream = _stream()
	if player.stream:
		player.play()
	if not player.is_playing():
		finish(false)

func _stream() -> VideoStream:
	# iOS builds contain the joined stream. Editor and Web can use the source parts.
	if ResourceLoader.exists(BASE + "opening.ogv"):
		return load(BASE + "opening.ogv")
	var file := FileAccess.open(CACHE, FileAccess.WRITE)
	if not file:
		return null
	temporary = true
	for part in ["00", "01"]:
		var data := FileAccess.get_file_as_bytes(BASE + "source/opening.part" + part)
		if data.is_empty() or not file.store_buffer(data):
			return null
	file.close()
	var stream := VideoStreamTheora.new()
	stream.file = CACHE
	return stream

func _layout():
	var bounds := get_viewport().get_visible_rect()
	var k := minf(bounds.size.x / 1080.0, bounds.size.y / 1920.0)
	player.size = Vector2(1080,1920) * k
	player.position = (bounds.size - player.size) * 0.5
	caption.scale = Vector2.ONE * k
	caption.position = player.position + Vector2(30,1392) * k
	caption.size = Vector2(1020,280)
	skip.add_theme_font_size_override("font_size", maxi(16,roundi(k*40)))
	skip.add_theme_constant_override("outline_size", maxi(2,roundi(k*3)))
	skip.size = Vector2(maxf(84,215*k),maxf(44,116*k))
	skip.position = player.position + Vector2(player.size.x-skip.size.x-32*k,160*k)

func _process(_delta):
	if not closing and not player.paused:
		update_caption(player.stream_position)

func update_caption(t: float):
	skip.visible = t < 94.45
	while index + 1 < cues.size() and t >= cues[index + 1].start:
		index += 1
		var cue: Dictionary = cues[index]
		caption.text = cue.text
		caption.add_theme_font_override("font", TITLE if cue.title else BODY)
		caption.add_theme_font_size_override("font_size", 86 if cue.title else 58)
		caption.add_theme_color_override("font_color", Color("e7f6ff") if cue.title else Color("fffaf3"))
		caption.add_theme_constant_override("outline_size", 7)
		caption.add_theme_constant_override("shadow_outline_size", 7)
		caption.add_theme_constant_override("shadow_offset_y", 4)
	caption.visible = index >= 0 and t < cues[index].end
	if caption.visible:
		caption.modulate.a = clampf((cues[index].end-t)/(0.43 if cues[index].title else 0.105),0,1)

func finish(watched := true):
	if closing: return
	closing = true
	skip.hide()
	caption.hide()
	player.stop()
	player.hide()
	closed.emit(watched)
	var fade := create_tween()
	fade.tween_property(black, "modulate:a", 0.0, 0.5)
	fade.tween_callback(queue_free)

func _exit_tree():
	if temporary:
		player.stream = null
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CACHE))
