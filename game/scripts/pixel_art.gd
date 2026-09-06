class_name ValleyPixelArt
extends RefCounted
const FLORA = preload("res://assets/pixel/flora.png")
const CHARACTERS = preload("res://assets/pixel/characters.png")
const SURFACES = preload("res://assets/pixel/materials.png")
const TERRAIN_SHADER = preload("res://shaders/pixel_surface.gdshader")
# Generated sheets have unequal row heights. Explicit regions prevent neighbours
# leaking into sprites; source PNGs and their alpha are preserved unchanged.
static func region(index: int, character: bool = false) -> Rect2:
	var ys: Array = [0, 400, 692, 963, 1254] if not character else [0, 330, 580, 918, 1254]
	var row_: int = index / 4
	var xs: Array = [0, 314, 627, 940, 1254]
	return Rect2(xs[index%4], ys[row_], xs[index%4+1]-xs[index%4], ys[row_+1]-ys[row_])

static func sprite(parent: Node3D, index: int, pos: Vector3, width: float, character: bool = false) -> Sprite3D:
	var node = Sprite3D.new()
	node.texture = CHARACTERS if character else FLORA
	node.region_enabled = true
	node.region_rect = region(index,character)
	node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	node.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	node.alpha_scissor_threshold = 0.4
	node.shaded = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.pixel_size = width / node.region_rect.size.x
	node.offset.y = node.region_rect.size.y * 0.5 - 18
	node.position = pos
	parent.add_child(node)
	return node

static func surface(tile: int, scale_: float = 1.0) -> ShaderMaterial:
	var m = ShaderMaterial.new()
	m.shader = TERRAIN_SHADER
	m.set_shader_parameter("atlas", SURFACES)
	m.set_shader_parameter("tile", Vector2(tile%4,tile/4))
	m.set_shader_parameter("tiling", scale_)
	m.set_shader_parameter("meadow", tile == 0)
	return m

const BAKERY = preload("res://assets/pixel/bakery.png")
static func bakery_region(index: int) -> Rect2:
	# The customer row starts above the atlas midpoint; preserve the full cap and feet.
	return [Rect2(80,40,500,520),Rect2(675,45,530,515),Rect2(90,570,490,640),Rect2(685,570,500,640)][index]

static func bakery_texture(index: int) -> AtlasTexture:
	var texture = AtlasTexture.new()
	texture.atlas = BAKERY
	texture.region = bakery_region(index)
	texture.filter_clip = true
	return texture

static func bakery_sprite(parent: Node3D, index: int, pos: Vector3, width: float) -> Sprite3D:
	var node = Sprite3D.new()
	node.texture = BAKERY
	node.region_enabled = true
	node.region_rect = bakery_region(index)
	node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	node.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	node.alpha_scissor_threshold = 0.4
	node.shaded = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.pixel_size = width/node.region_rect.size.x
	node.offset.y = node.region_rect.size.y*0.5-18
	node.position = pos
	parent.add_child(node)
	return node
