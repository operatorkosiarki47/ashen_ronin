shader_type canvas_item;
// CARVED LETTERS: bone above, tarnished silver below, worn and scratched, and a
// faint light that crosses them now and then.
// Draw the text WHITE; `top` / `height` = where the letters stand (local pixels).
uniform float top = 0.0;
uniform float height = 90.0;
uniform float glint = 1.0;
uniform vec4 light : source_color = vec4(0.93, 0.9, 0.84, 1.0);
uniform vec4 mid : source_color = vec4(0.76, 0.72, 0.65, 1.0);
uniform vec4 deep : source_color = vec4(0.44, 0.415, 0.385, 1.0);
varying vec2 p;

float hash(vec2 v) {
	vec3 a = fract(vec3(v.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}
float noise(vec2 v) {
	vec2 i = floor(v);
	vec2 f = fract(v);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	p = VERTEX;
}
void fragment() {
	float y = clamp((p.y - top) / height, 0.0, 1.0);
	vec3 g = mix(light.rgb, mid.rgb, smoothstep(0.0, 0.48, y));
	g = mix(g, deep.rgb, smoothstep(0.5, 1.0, y));
		float n = noise(p * 0.12) * 0.6 + noise(p * 0.5) * 0.4;
	g *= 0.74 + 0.42 * n;
	g *= 1.0 - 0.4 * smoothstep(0.62, 0.8, noise(p * vec2(0.03, 0.4) + 9.0));
	float s = fract(TIME * 0.07) * 3400.0 - 500.0;
	g += vec3(1.0, 0.9, 0.7) * exp(-pow((p.x + p.y * 0.5 - s) / 45.0, 2.0)) * 0.22 * glint;
	COLOR = vec4(g * COLOR.rgb, COLOR.a);
}
