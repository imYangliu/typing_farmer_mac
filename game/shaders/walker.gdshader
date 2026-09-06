shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec4 frame = vec4(0.0,0.0,1.0,1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float aspect = 1.0;
uniform float lean = 0.0;
uniform float height_scale = 1.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	float foot = VERTEX.y + 0.71;
	VERTEX.x += foot * lean;
	VERTEX.y = foot * height_scale;
}
void fragment() {
	vec2 uv = vec2((UV.x-0.5)/aspect+0.5,UV.y);
	if (uv.x < 0.0 || uv.x > 1.0) discard;
	vec4 color = texture(atlas,frame.xy+uv*frame.zw);
	if (color.r > 0.55 && color.b > 0.50 && color.g < 0.48) discard;
	ALBEDO = color.rgb*tint.rgb;
	ALPHA = color.a;
}
