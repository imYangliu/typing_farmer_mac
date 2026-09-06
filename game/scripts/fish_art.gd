class_name FishArt
extends RefCounted
const SHEET = preload("res://assets/pixel/fish-atlas.png")
const KEY = preload("res://shaders/fish_key.gdshader")

static func texture(index: int) -> AtlasTexture:
	var atlas = AtlasTexture.new()
	atlas.atlas = SHEET
	var width_: float = SHEET.get_width()/4.0
	# The last row has taller fins. Use the blank gutters rather than equal row cuts.
	var ys = [0.0,SHEET.get_height()/3.0,SHEET.get_height()*0.62,float(SHEET.get_height())]
	var row_: int = index/4
	atlas.region = Rect2(index%4*width_,ys[row_],width_,ys[row_+1]-ys[row_])
	atlas.filter_clip = true
	return atlas

static func material() -> ShaderMaterial:
	var m = ShaderMaterial.new()
	m.shader = KEY
	return m

static func picture(index: int, height: float) -> TextureRect:
	var image = TextureRect.new()
	image.texture = texture(index)
	image.material = material()
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size.y = height
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image
