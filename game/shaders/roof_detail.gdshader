shader_type spatial;
render_mode cull_disabled;
varying vec3 position_world;
void vertex() { position_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
 vec3 cell = floor(position_world * 42.0);
 float grain = fract(sin(dot(cell,vec3(127.1,311.7,74.7)))*43758.5453);
 // Restrained, fixed-size pixel wear, rather than a repeating miniature roof texture.
 ALBEDO = COLOR.rgb * mix(0.90,1.06,grain);
 ROUGHNESS = 1.0;
}
