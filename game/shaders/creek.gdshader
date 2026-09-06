shader_type spatial;
render_mode cull_disabled;
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
 vec2 p = floor(world_pos.xz * 16.0)/16.0;
 float wave = sin(p.x*7.0 + p.y*2.6 - TIME*0.85);
 float glint = step(0.98,wave) * step(0.6,sin(p.y*5.1));
 ALBEDO = mix(vec3(0.065,0.14,0.12),vec3(0.19,0.28,0.23),glint*0.24);
 ROUGHNESS = 0.85;
}
