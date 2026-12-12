class_name PhonePhotosApp
extends Control
## Photos app: placeholder gallery photos (gradient textures with captions)
## until the in-game photo capture lands in a later milestone.

class PhotoTile:
	var caption: String
	var top: Color
	var bottom: Color

func _ready() -> void:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	add_child(scroll)

	_add(grid, "golden hour, rooftop", Color(0.98, 0.55, 0.30), Color(0.45, 0.25, 0.50))
	_add(grid, "city glow, night market", Color(0.10, 0.16, 0.30), Color(0.85, 0.45, 0.55))
	_add(grid, "the street, 6 pm", Color(0.85, 0.60, 0.35), Color(0.25, 0.22, 0.35))
	_add(grid, "sari-sari lights", Color(0.15, 0.20, 0.15), Color(0.98, 0.80, 0.35))

func _add(grid: GridContainer, caption: String, top: Color, bottom: Color) -> void:
	var tile := VBoxContainer.new()
	tile.add_theme_constant_override("separation", 4)
	var tex := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([top, bottom])
	tex.gradient = grad
	tex.fill_from = Vector2(0.2, 0.0)
	tex.fill_to = Vector2(0.8, 1.0)
	tex.width = 256
	tex.height = 192
	var rect := TextureRect.new()
	rect.texture = tex
	rect.custom_minimum_size = Vector2(150, 112)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tile.add_child(rect)
	var cap := Label.new()
	cap.text = caption
	cap.add_theme_font_size_override("font_size", 12)
	cap.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	tile.add_child(cap)
	grid.add_child(tile)

func refresh() -> void:
	pass
