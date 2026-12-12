extends RefCounted
## 两套画册共用整格裁切，保留画笔边缘的透明度。
const SHEET = preload("res://assets/storybook/village.png")
enum { MILL, MARKET, BAKERY, BREAD, NORA, CRATE, FIELD, AMAI, ROD, BOOK, HOME, LETTER }

static func texture(index: int, source: Texture2D = SHEET) -> AtlasTexture:
	var part := AtlasTexture.new()
	part.atlas = source
	part.region = Rect2(Vector2(index % 4, index / 4) * 288, Vector2(288, 288))
	part.filter_clip = true
	return part

static func picture(image: Texture2D, width: int, height: int) -> TextureRect:
	var view := TextureRect.new()
	view.texture = image
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.custom_minimum_size = Vector2(width, height)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view
