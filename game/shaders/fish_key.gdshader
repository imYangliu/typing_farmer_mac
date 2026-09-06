shader_type canvas_item;
// Key the atlas at render time; the generated source image stays unchanged.
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.r > 0.55 && tex.b > 0.45 && tex.g < min(tex.r, tex.b) * 0.45) discard;
}
