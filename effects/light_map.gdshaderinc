// THE ARENA'S LIGHTS, ready mixed (levels/light_map.gd): one small picture says
// how much light falls where. Reading it costs the same however many torches
// burn. The engine already multiplies by the darkness (CanvasModulate), so this
// gives what the lights ADD, as a share of it.

uniform sampler2D light_map : repeat_disable, filter_linear;
uniform vec4 light_area = vec4(0.0);          // where in the world it lies: corner, 1 / size (0 = there is none)
uniform vec3 light_dark = vec3(1.0);          // the darkness without lights
const float LIGHT_KEPT = 0.4;                 // (the picture holds 40%: light goes over 1)

varying vec2 lit_at;       // set these two in vertex():
varying vec4 lit_axes;     //   lit_at = place_in_light(MODEL_MATRIX, VERTEX); lit_axes = axes_in_light(MODEL_MATRIX);

vec2 place_in_light(mat4 model, vec2 vertex) {
	return ((model * vec4(vertex, 0.0, 1.0)).xy - light_area.xy) * light_area.zw;
}

vec4 axes_in_light(mat4 model) {
	return vec4(normalize(model[0].xy), normalize(model[1].xy));
}

vec3 light_here() {
	return max(texture(light_map, lit_at).rgb / LIGHT_KEPT - light_dark, vec3(0.0));
}

// Which way most of the light comes from, 0 (from all around) .. 1.
vec2 light_side(vec3 here) {
	vec2 px = 2.0 / vec2(textureSize(light_map, 0));
	float m = dot(here, vec3(0.333));
	float x = dot(texture(light_map, lit_at + vec2(px.x, 0.0)).rgb, vec3(0.333)) / LIGHT_KEPT - dot(light_dark, vec3(0.333)) - m;
	float y = dot(texture(light_map, lit_at + vec2(0.0, px.y)).rgb, vec3(0.333)) / LIGHT_KEPT - dot(light_dark, vec3(0.333)) - m;
	vec2 g = vec2(x, y);
	return g / (length(g) + 0.035 * m + 0.004);
}
