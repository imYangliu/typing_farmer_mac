shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec4 frame = vec4(0.0,0.0,0.25,0.25);
uniform vec4 tint : source_color = vec4(1.0);
void vertex() {
 // Keep feet on the ground while the sprite faces the fixed camera.
 MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
 vec3 c = texture(atlas, frame.xy + UV * frame.zw).rgb;
 // Generated sheet intentionally uses a magenta key; discard it without altering the source artwork.
 if (c.r > 0.45 && c.b > 0.35 && c.g < min(c.r,c.b)*0.5) { discard; }
 ALBEDO = c * tint.rgb;
}
