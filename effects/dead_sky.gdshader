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
