shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 tile = vec2(0.0);
uniform float tiling = 1.0;
uniform bool meadow = false;
uniform vec4 tint : source_color = vec4(1.0);
varying vec3 position_world;
varying vec3 normal_world;
void vertex() {
 position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 normal_world = mat3(MODEL_MATRIX) * NORMAL;
}
void fragment() {
 vec3 n = abs(normalize(normal_world));
 vec2 uv = position_world.xz;
 if (n.z > n.y && n.z > n.x) { uv = vec2(position_world.x, -position_world.y); }
 else if (n.x > n.y) { uv = vec2(position_world.z, -position_world.y); }
 // Quantize world UVs as well as screen pixels to give materials consistent texels.
 uv = floor(uv * tiling * 64.0) / 64.0;
 vec2 sample_uv = (tile + vec2(0.006) + fract(uv) * 0.988) / 4.0;
 ALBEDO = texture(atlas, sample_uv).rgb * tint.rgb;
 if (meadow) {
  ALBEDO = mix(vec3(0.17,0.24,0.075), ALBEDO * vec3(0.72,1.04,0.78),0.45);
  float meadow_patch = smoothstep(-0.5,0.6,sin(position_world.x*0.31+cos(position_world.z*0.42))*sin(position_world.z*0.39));
  ALBEDO *= mix(vec3(0.90,0.96,0.85),vec3(1.04,1.02,0.90),meadow_patch);
  float outside_farm = smoothstep(10.0,24.0,length(position_world.xz));
  ALBEDO *= mix(1.0,0.68,outside_farm);
 }
 ROUGHNESS = 1.0;
}
