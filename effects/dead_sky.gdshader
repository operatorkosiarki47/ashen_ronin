shader_type canvas_item;
render_mode unshaded, blend_disabled;
// THE SKY OF A DEAD WORLD: soot above, ash-grey haze along the horizon, slow
// torn clouds, and a sun that has gone out: a black disc with a thin pale rim.
// Below the horizon it sinks into the dark (or into a sea of fog).

uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 origin;
uniform vec2 area;
uniform float horizon = -440.0;
uniform vec4 haze : source_color = vec4(0.3, 0.3, 0.31, 1.0);
uniform vec4 zenith : source_color = vec4(0.05, 0.05, 0.06, 1.0);
uniform vec3 sun = vec3(0.0, -640.0, 90.0);   // place, radius
uniform float open = 0.0;                     // 1 = fog below, 0 = black
uniform float flash = 0.0;
uniform float wake = 0.0;                     // the sun opens its eye (levels/arena_turn.gd)
uniform vec3 wake_color : source_color = vec3(0.95, 0.15, 0.06);

void fragment() {
	vec2 w = origin + UV * area;
	float up = clamp((horizon - w.y) / 520.0, 0.0, 1.0);
	float t = TIME;
	float big = texture(grain_tex, vec2(w.x / 1500.0 + t * 0.0022, w.y / 520.0)).r;
	float torn = texture(grain_tex, vec2(w.x / 620.0 + t * 0.005 + big * 0.25, w.y / 210.0 + 0.3)).r;
	float cloud = big * 0.6 + torn * 0.4;
	vec3 c = mix(haze.rgb, zenith.rgb, pow(up, 0.62));
	c *= 0.55 + 0.9 * smoothstep(0.25, 0.75, cloud);
	vec2 away = w - sun.xy;
	float d = length(away) / sun.z;
	float ragged = texture(grain_tex, vec2(atan(away.y, away.x) * 0.6 + 0.02 * t, d * 0.12)).r;
	float corona = exp(-max(d - 1.0, 0.0) * (3.6 - ragged * 2.4)) * smoothstep(0.97, 1.03, d);
	c += vec3(0.62, 0.62, 0.62) * corona * (0.35 + 0.65 * ragged) * (0.55 + 0.6 * cloud);
	c += vec3(0.55, 0.53, 0.5) * smoothstep(0.05, 0.0, abs(d - 1.02)) * (0.35 + 0.65 * smoothstep(0.4, -0.9, away.x / sun.z * 0.7 + away.y / sun.z * 0.7));
	c = mix(c, vec3(0.012, 0.012, 0.016), smoothstep(1.02, 0.98, d) * (0.94 - 0.2 * smoothstep(0.55, 0.8, torn)));
	if (wake > 0.0) {
		vec2 e = away / sun.z;
		c = mix(c, c * mix(vec3(1.0), wake_color * 1.7 + 0.25, 0.55), min(wake, 1.0) * exp(-max(d - 1.0, 0.0) * 0.45));
		c += wake_color * corona * min(wake, 1.3) * (0.5 + ragged);
		float lid = (1.0 - e.x * e.x * 1.25) * 0.62 * wake + (torn - 0.5) * 0.06;   // the lids part
		float seen = smoothstep(0.0, 0.06, lid - abs(e.y)) * smoothstep(1.0, 0.94, d);
		float r = length(e - vec2(0.05 * sin(t * 0.5), 0.03 * sin(t * 0.37)));
		float fibre = texture(grain_tex, vec2(atan(e.y, e.x) * 1.9, r * 0.22 - t * 0.012)).r;
		vec3 eye = wake_color * (0.16 + 0.35 * fibre) * smoothstep(1.0, 0.5, r);
		eye += (wake_color * 1.3 + vec3(0.35, 0.16, 0.03)) * smoothstep(0.5, 0.42, r) * smoothstep(0.08, 0.34, r) * (0.45 + 1.1 * fibre);
		eye *= 1.0 - smoothstep(0.055, 0.02, abs(e.x) + e.y * e.y * 0.28);
		c = mix(c, eye, seen);
		c += wake_color * smoothstep(0.05, 0.0, abs(lid - abs(e.y))) * smoothstep(1.0, 0.9, d) * 0.7 * step(0.02, lid);
	}
	c += vec3(0.5, 0.53, 0.58) * flash * (0.3 + cloud);
	float below = clamp((w.y - horizon) / mix(130.0, 1100.0, open), 0.0, 1.0);
	vec3 deep = open > 0.5 ? mix(haze.rgb * (0.6 + 0.6 * big), vec3(0.03, 0.03, 0.036), below) : mix(c, vec3(0.008, 0.008, 0.01), smoothstep(0.0, 1.0, below));
	c = w.y > horizon ? deep : c;
	// (No steps in the dark gradients.)
	vec3 p3 = fract(vec3(FRAGCOORD.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	c += (fract((p3.x + p3.y) * p3.z) - 0.5) / 160.0;
	COLOR = vec4(c, 1.0);
}
