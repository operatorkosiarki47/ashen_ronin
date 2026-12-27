shader_type canvas_item;
render_mode unshaded;
// A kept picture (ui/still.gd): its colours are already multiplied by its alpha.
void fragment() {
	COLOR.rgb /= max(COLOR.a, 0.004);
}
