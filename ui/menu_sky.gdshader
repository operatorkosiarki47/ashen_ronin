shader_type canvas_item;
// THE DEAD SKY behind the menu: smoke and ash hanging in sheets, and the sun,
// burned out: a black disc inside a thin, uneven, dying ring that sheds its
// last light in threads. menu_backdrop.gd sets the numbers.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float aspect = 1.778;
uniform vec2 sun = vec2(0.7, 0.3);
uniform float sun_r = 0.135;
uniform vec2 par = vec2(0.0);

float tex(vec2 v) {
	return texture(noise_tex, v).r;
}
float hash(vec2 v) {
	vec3 a = fract(vec3(v.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}
void fragment() {
	float t = TIME;
	vec2 p = vec2(UV.x * aspect, UV.y) + par * 0.004;
	vec2 sp = vec2(sun.x * aspect, sun.y);
	vec2 m = (p - sp) / sun_r;
	float d = length(m);
	float ang = atan(m.y, m.x);

	// Sheets of smoke, folded into each other.
	vec2 q = p * vec2(0.32, 0.72) + vec2(t * 0.0022, 0.0);
	float w = tex(q * 0.7 + 0.2);
	float w2 = tex(q * 1.1 + vec2(w * 0.35, -w * 0.22) + 0.5);
	float n = tex(q * 1.3 + vec2(w2 * 0.42, w * 0.3)) * 0.6 + tex(q * 4.1 + w2 * 0.5 - t * 0.0016) * 0.28 + tex(q * 11.0 + w) * 0.12;
	float folds = smoothstep(0.32, 0.72, n);
	float low = smoothstep(0.05, 0.78, UV.y);
	vec3 c = mix(vec3(0.030, 0.030, 0.034), vec3(0.205, 0.2, 0.196), low);
	c *= 0.42 + 1.0 * folds;
	c = mix(c, vec3(0.022, 0.021, 0.025), smoothstep(0.55, 0.3, w2) * 0.55 * (1.0 - low * 0.6));

	// What light is left.
	float near = exp(-max(d - 1.0, 0.0) * 0.85);
	float wide = exp(-max(d - 1.0, 0.0) * 0.33);
	c += vec3(0.42, 0.385, 0.34) * near * 0.42 * (0.3 + folds);
	c += vec3(0.24, 0.225, 0.21) * wide * 0.3 * (0.35 + 0.9 * folds);
	// threads of light, long and thin, turning very slowly
	float th = tex(vec2(ang * 0.42 + t * 0.0012, 0.31 + d * 0.012)) * tex(vec2(ang * 1.7 - t * 0.0009, 0.77));
	c += vec3(0.62, 0.55, 0.46) * smoothstep(0.2, 0.52, th) * exp(-max(d - 1.0, 0.0) * 1.25) * 0.65 * step(1.0, d);
	// the sun weeps: what is left of it runs down
	float drip = tex(vec2(m.x * 0.55 + 0.2, 0.13 + m.y * 0.012));
	c += vec3(0.5, 0.36, 0.25) * smoothstep(0.55, 0.78, drip) * smoothstep(1.02, 0.6, abs(m.x)) * smoothstep(0.75, 1.0, d) * step(0.0, m.y) * exp(-max(m.y - 0.8, 0.0) * 0.62) * 0.36;

	// THE BLACK SUN.
	float rough = (tex(vec2(ang * 0.9, 0.5)) - 0.5) * 0.05 + (tex(vec2(ang * 3.3, 0.2)) - 0.5) * 0.02;
	float dd = d + rough;
	float disc = smoothstep(1.0, 0.985, dd);
	vec3 dead = vec3(0.017, 0.016, 0.018) + vec3(0.03, 0.026, 0.024) * tex(m * 0.2 + 0.3) * smoothstep(0.2, 1.0, d);
	c = mix(c, dead, disc);
	float uneven = tex(vec2(ang * 0.36 + 0.1, 0.9 + t * 0.002));
	float where = pow(0.5 + 0.5 * cos(ang - 0.62), 3.0);                 // strongest at the lower right
	float ring = exp(-abs(dd - 1.0) / (0.006 + 0.016 * where + 0.007 * uneven));
	float power = 0.24 + 0.7 * smoothstep(0.35, 0.7, uneven) + 1.1 * where;
	power *= 0.94 + 0.06 * sin(t * 0.7) * sin(t * 1.9);
	c += mix(vec3(0.86, 0.78, 0.66), vec3(1.0, 0.72, 0.44), where) * ring * power * 0.95;
	c += vec3(0.8, 0.36, 0.14) * exp(-abs(dd - 1.0) / 0.075) * where * 0.34;

	// Torn smoke crossing in front of it.
	float v = tex(p * vec2(0.42, 1.9) + vec2(t * 0.005, 0.6) + w * 0.12) * 0.7 + tex(p * vec2(1.3, 5.0) + vec2(t * 0.008, 0.1)) * 0.3;
	float veil = smoothstep(0.52, 0.74, v) * exp(-pow((UV.y - sun.y - 0.05) / 0.12, 2.0));
	c = mix(c, vec3(0.07, 0.066, 0.066) + vec3(0.2, 0.18, 0.155) * near * 0.6, veil * 0.8);

	c += (hash(UV * 917.0 + fract(t) * 71.0) - 0.5) * 0.014;
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}
