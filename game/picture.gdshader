shader_type canvas_item;
// The see-through game picture above the photo. Its colours are already multiplied by alpha.
render_mode unshaded, blend_premul_alpha;

#include "res://game/picture.gdshaderinc"

void fragment() {
	COLOR = swap_colors(texture(TEXTURE, place_in_picture(UV, TEXTURE_PIXEL_SIZE)));
}
