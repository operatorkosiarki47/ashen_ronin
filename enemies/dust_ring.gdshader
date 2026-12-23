shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// THE TOLL: a wall of dust and ash rolling outward (shock_ring.gd).
// UV.x runs around the ring, UV.y across it: 0 = inner edge, 1 = outer edge.
// The red line in it is where it hurts most.

uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform float strength = 1.0;
uniform float roll = 0.0;

void fragment() {
	float x = UV.x;
	float y = UV.y;
	float big = texture(grain_tex, vec2(x * 0.5, y * 0.22 - roll)).r;
	float fine = texture(grain_tex, vec2(x * 1.5, y * 0.5 - roll * 1.8)).r;
	float n = big * 0.65 + fine * 0.35;
	float body = smoothstep(0.0, 0.5, y) * smoothstep(1.0, 0.86, y);
	float dust = smoothstep(0.2, 0.5, n + body * 0.42 - 0.12) * body;
	float line = smoothstep(0.055, 0.02, abs(y - 0.72 + (fine - 0.5) * 0.05));
	float heat = smoothstep(0.24, 0.0, abs(y - 0.7));
	vec3 ash = mix(vec3(0.2, 0.19, 0.19), vec3(0.52, 0.5, 0.48), smoothstep(0.35, 0.75, n) * y);
	vec3 red = vec3(1.0, 0.16, 0.1);
	vec3 col = mix(ash, red * 0.8, heat * 0.62);
	float a = clamp(dust * 0.9 + heat * 0.42, 0.0, 0.9);
	vec3 lit = col * a;
	lit = mix(lit, vec3(1.0, 0.36, 0.26), line * 0.95);
	a = max(a, line * 0.9);
	COLOR = vec4(lit, a) * strength;
}
