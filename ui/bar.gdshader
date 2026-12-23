shader_type canvas_item;
render_mode unshaded;
// OLD BLOOD IN AN IRON RELIQUARY (ui/bar.gd): dark, thick, clotted, wet along
// the top. What was just lost turns pale as ash and crumbles from its edge.

uniform vec2 px = vec2(300.0, 20.0);         // size in pixels
uniform float ratio = 1.0;
uniform float trail = 1.0;                    // what you had a moment ago
uniform float flash = 0.0;                    // just changed
uniform float pulse = 0.0;                    // running low (or nearly broken)
uniform float centred = 0.0;                  // 1 = grows from the middle (stance)
uniform vec4 deep : source_color = vec4(0.165, 0.035, 0.04, 1.0);
uniform vec4 bright : source_color = vec4(0.55, 0.12, 0.11, 1.0);
uniform vec4 lost : source_color = vec4(0.78, 0.74, 0.67, 1.0);

float hash(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = UV * px;
	float len = centred > 0.5 ? px.x * 0.5 : px.x;
	float along = centred > 0.5 ? abs(p.x - px.x * 0.5) : p.x;
	float t = TIME;
	float grain = noise(p * vec2(0.9, 1.4));
	float n = noise(vec2(p.x / 21.0 - t * 0.16, p.y / 6.0 + t * 0.07)) * 0.6 + noise(vec2(p.x / 7.0 + t * 0.2, p.y / 3.5)) * 0.4;
	float ragged = (noise(vec2(p.y / 2.2, t * 0.6)) - 0.5) * 5.0;
	float end = ratio * len;
	float old = trail * len;
	// The empty reliquary: scratched black, stained where blood dried.
	vec3 c = mix(vec3(0.02, 0.019, 0.022), vec3(0.07, 0.066, 0.066), UV.y) * (0.75 + 0.5 * grain);
	c += deep.rgb * 0.35 * smoothstep(0.5, 0.8, noise(vec2(p.x / 17.0, p.y / 9.0) + 31.0));
	// Ash: what was lost, breaking up from its far edge.
	float crumble = smoothstep(-2.0, 14.0, old - along) + (grain - 0.5) * 0.9;
	float gone = smoothstep(0.35, 0.5, crumble) * step(along, old) * step(0.001, trail) * step(end, along);
	c = mix(c, lost.rgb * (0.5 + 0.35 * UV.y + 0.3 * grain), gone);
	// The blood.
	vec3 blood = mix(deep.rgb, bright.rgb, 0.3 + 0.75 * n * n + 0.2 * (along / len));
	blood *= mix(1.3, 0.5, smoothstep(0.1, 1.0, UV.y));
	blood = mix(blood, deep.rgb * 0.55, smoothstep(0.62, 0.78, noise(vec2(p.x / 12.0 - t * 0.05, p.y / 5.0) + 11.0)) * 0.6);   // clots
	blood += (bright.rgb * 0.7 + 0.12) * smoothstep(0.13, 0.0, abs(UV.y - 0.2)) * smoothstep(0.35, 0.75, n) * 0.6;   // a wet gleam, broken
	float back = max(end - along, 0.0);
	blood += bright.rgb * exp(-back / 6.0) * 0.8 + vec3(0.8, 0.72, 0.62) * exp(-back / 1.3) * 0.35;
	blood += bright.rgb * pulse * (0.35 + 0.65 * (0.5 + 0.5 * sin(t * 6.0))) * 0.9;
	blood = mix(blood, vec3(0.88, 0.84, 0.78), flash * 0.5);
	float edge = end + ragged * min(1.0, back + 1.0) * 0.4 * step(ratio, 0.995);
	c = mix(c, blood, smoothstep(edge + 0.7, edge - 0.7, along) * step(0.001, ratio));
	// The iron lip throws a shadow in.
	c *= 0.55 + 0.45 * smoothstep(0.0, 0.22, UV.y);
	COLOR = vec4(c, COLOR.a);
}
