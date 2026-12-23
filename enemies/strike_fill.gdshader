shader_type canvas_item;
render_mode unshaded;
// THE DANGER ON THE FLOOR filling up (lightning_strike.gd grows it to the ring):
// ash glowing red from below, brightest at its creeping front. COLOR = its tint.

uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform float radius = 70.0;
uniform float seed = 0.0;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec4 tint = COLOR;
	vec2 p = vec2(at.x, at.y * 2.0) / radius;
	float r = length(p);
	float n = texture(grain_tex, p * 0.16 + seed).r;
	float n2 = texture(grain_tex, p * 0.55 + seed * 2.0 + TIME * 0.02).r;
	float cracks = smoothstep(0.09, 0.0, abs(n - 0.5)) * 0.8;
	float front = smoothstep(0.62, 1.0, r);
	float a = 0.62 + cracks * 0.55 + front * front * 1.1 + (n2 - 0.5) * 0.7;
	COLOR = vec4(tint.rgb * (0.75 + 0.35 * front + cracks * 0.3), clamp(tint.a * a, 0.0, 0.92));
}
